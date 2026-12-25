import 'package:drift/drift.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:drift_flutter/drift_flutter.dart';

import '../models/category.dart';
import '../models/transaction.dart';

part 'database.g.dart';

/// The `payments` table: one row per [Transaction].
///
/// Enums are stored by name (text), so never rename an enum value; add new
/// ones instead. Dates are stored as Unix time (local time on read).
@DataClassName('PaymentRow')
class Payments extends Table {
  /// Stable unique id (primary key).
  TextColumn get id => text()();

  /// Amount in paise, always positive.
  IntColumn get amountPaise => integer()();

  /// Who was paid / who paid.
  TextColumn get payee => text()();

  /// [Category.id] ("food", or "c-…" for custom categories).
  TextColumn get category => text()();

  /// When the payment happened.
  DateTimeColumn get date => dateTime()();

  /// [Direction] name (debit/credit).
  TextColumn get direction => textEnum<Direction>()();

  /// [TransactionSource] name (sms/manual).
  TextColumn get source => textEnum<TransactionSource>()();

  /// Optional user note.
  TextColumn get note => text().nullable()();

  /// Original SMS text (never leaves the phone).
  TextColumn get rawSms => text().nullable()();

  /// Bank/UPI reference, for spotting duplicates.
  TextColumn get reference => text().nullable()();

  /// Bank that sent the SMS (added in schema 2).
  TextColumn get bank => text().nullable()();

  /// Whether the app wants the user to confirm this payment.
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();

  /// Left out of totals (own-account transfer, reversal…). Added in
  /// schema 4.
  BoolColumn get excluded => boolean().withDefault(const Constant(false))();

  /// Last digits of the account or card (added in schema 5).
  TextColumn get account => text().nullable()();

  /// Balance after the payment, in paise, from the SMS (schema 5).
  IntColumn get balancePaise => integer().nullable()();

  /// Payment app notification text (schema 5; never leaves the phone).
  TextColumn get rawNotification => text().nullable()();

  /// Payment app that notified, e.g. "Google Pay" (schema 5).
  TextColumn get app => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Categories the user created (added in schema 3). Built-in categories
/// live in code, not here.
@DataClassName('CustomCategoryRow')
class CustomCategories extends Table {
  /// "c-…" id stored with payments.
  TextColumn get id => text()();

  /// Display name.
  TextColumn get label => text()();

  /// Key into `categoryIcons`.
  TextColumn get iconKey => text()();

  /// Tile colour as ARGB.
  IntColumn get color => integer()();

  /// What belongs in it; used to recognise payments. Required.
  TextColumn get description => text()();

  /// When it was created (for ordering).
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// What the user taught by re-categorising a payee (added in schema 3):
/// future payments to the same payee get the same category.
@DataClassName('PayeeRuleRow')
class PayeeRules extends Table {
  /// Normalised payee (see `payeeKey`).
  TextColumn get payeeKey => text()();

  /// Category id to use.
  TextColumn get categoryId => text()();

  /// When the rule was last set.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {payeeKey};
}

/// Savvo's on-device SQLite database (file `savvo.sqlite` in the app's
/// documents folder). Nothing here is ever sent anywhere.
///
/// When the schema changes: bump [schemaVersion] and add a step to
/// [migration]; never edit an old step.
@DriftDatabase(tables: [Payments, CustomCategories, PayeeRules])
class SavvoDatabase extends _$SavvoDatabase {
  /// Opens the database file on the device.
  ///
  /// The background task opens the same file while the app may be running, so
  /// each connection waits up to 5 seconds for the other to finish writing.
  SavvoDatabase()
    : super(
        driftDatabase(
          name: 'savvo',
          native: DriftNativeOptions(
            setup: (db) => db.execute('PRAGMA busy_timeout = 5000'),
          ),
        ),
      );

  /// Opens a database over [executor] (e.g. in-memory for tests).
  SavvoDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS payments_date ON payments (date)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS payments_reference ON payments (reference)',
      );
    },
    onUpgrade: (m, from, to) async {
      // v2: remember which bank an SMS payment came from.
      if (from < 2) await m.addColumn(payments, payments.bank);
      // v3: categories the user creates, and learned payee rules.
      if (from < 3) {
        await m.createTable(customCategories);
        await m.createTable(payeeRules);
      }
      // v4: payments the user (or the self-transfer check) left out of totals.
      if (from < 4) await m.addColumn(payments, payments.excluded);
      // v5: account and balance (missing-money checks), and payments read
      // from payment app notifications.
      if (from < 5) {
        await m.addColumn(payments, payments.account);
        await m.addColumn(payments, payments.balancePaise);
        await m.addColumn(payments, payments.rawNotification);
        await m.addColumn(payments, payments.app);
      }
    },
  );
}

/// Converts between database rows and app [Transaction]s.
extension PaymentRowMapping on PaymentRow {
  /// This row as a [Transaction].
  Transaction toTransaction() => Transaction(
    id: id,
    amountPaise: amountPaise,
    payee: payee,
    category: Category.byId(category),
    date: date,
    direction: direction,
    source: source,
    note: note,
    rawSms: rawSms,
    reference: reference,
    bank: bank,
    needsReview: needsReview,
    excluded: excluded,
    account: account,
    balancePaise: balancePaise,
    rawNotification: rawNotification,
    app: app,
  );
}

/// Converts an app [Transaction] into an insertable row.
PaymentsCompanion paymentFrom(Transaction t) => PaymentsCompanion.insert(
  id: t.id,
  amountPaise: t.amountPaise,
  payee: t.payee,
  category: t.categoryId,
  date: t.date,
  direction: t.direction,
  source: t.source,
  note: Value(t.note),
  rawSms: Value(t.rawSms),
  reference: Value(t.reference),
  bank: Value(t.bank),
  needsReview: Value(t.needsReview),
  excluded: Value(t.excluded),
  account: Value(t.account),
  balancePaise: Value(t.balancePaise),
  rawNotification: Value(t.rawNotification),
  app: Value(t.app),
);

/// Converts between custom category rows and [Category].
extension CustomCategoryRowMapping on CustomCategoryRow {
  /// This row as a [Category].
  Category toCategory() => Category(
    id: id,
    label: label,
    iconKey: iconKey,
    tileColor: Color(color),
    description: description,
    isCustom: true,
  );
}
