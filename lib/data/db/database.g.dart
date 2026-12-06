// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $PaymentsTable extends Payments
    with TableInfo<$PaymentsTable, PaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payeeMeta = const VerificationMeta('payee');
  @override
  late final GeneratedColumn<String> payee = GeneratedColumn<String>(
    'payee',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Direction, String> direction =
      GeneratedColumn<String>(
        'direction',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Direction>($PaymentsTable.$converterdirection);
  @override
  late final GeneratedColumnWithTypeConverter<TransactionSource, String>
  source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<TransactionSource>($PaymentsTable.$convertersource);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawSmsMeta = const VerificationMeta('rawSms');
  @override
  late final GeneratedColumn<String> rawSms = GeneratedColumn<String>(
    'raw_sms',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bankMeta = const VerificationMeta('bank');
  @override
  late final GeneratedColumn<String> bank = GeneratedColumn<String>(
    'bank',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _needsReviewMeta = const VerificationMeta(
    'needsReview',
  );
  @override
  late final GeneratedColumn<bool> needsReview = GeneratedColumn<bool>(
    'needs_review',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_review" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _excludedMeta = const VerificationMeta(
    'excluded',
  );
  @override
  late final GeneratedColumn<bool> excluded = GeneratedColumn<bool>(
    'excluded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("excluded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _accountMeta = const VerificationMeta(
    'account',
  );
  @override
  late final GeneratedColumn<String> account = GeneratedColumn<String>(
    'account',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balancePaiseMeta = const VerificationMeta(
    'balancePaise',
  );
  @override
  late final GeneratedColumn<int> balancePaise = GeneratedColumn<int>(
    'balance_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawNotificationMeta = const VerificationMeta(
    'rawNotification',
  );
  @override
  late final GeneratedColumn<String> rawNotification = GeneratedColumn<String>(
    'raw_notification',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  @override
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    amountPaise,
    payee,
    category,
    date,
    direction,
    source,
    note,
    rawSms,
    reference,
    bank,
    needsReview,
    excluded,
    account,
    balancePaise,
    rawNotification,
    app,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('payee')) {
      context.handle(
        _payeeMeta,
        payee.isAcceptableOrUnknown(data['payee']!, _payeeMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('raw_sms')) {
      context.handle(
        _rawSmsMeta,
        rawSms.isAcceptableOrUnknown(data['raw_sms']!, _rawSmsMeta),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('bank')) {
      context.handle(
        _bankMeta,
        bank.isAcceptableOrUnknown(data['bank']!, _bankMeta),
      );
    }
    if (data.containsKey('needs_review')) {
      context.handle(
        _needsReviewMeta,
        needsReview.isAcceptableOrUnknown(
          data['needs_review']!,
          _needsReviewMeta,
        ),
      );
    }
    if (data.containsKey('excluded')) {
      context.handle(
        _excludedMeta,
        excluded.isAcceptableOrUnknown(data['excluded']!, _excludedMeta),
      );
    }
    if (data.containsKey('account')) {
      context.handle(
        _accountMeta,
        account.isAcceptableOrUnknown(data['account']!, _accountMeta),
      );
    }
    if (data.containsKey('balance_paise')) {
      context.handle(
        _balancePaiseMeta,
        balancePaise.isAcceptableOrUnknown(
          data['balance_paise']!,
          _balancePaiseMeta,
        ),
      );
    }
    if (data.containsKey('raw_notification')) {
      context.handle(
        _rawNotificationMeta,
        rawNotification.isAcceptableOrUnknown(
          data['raw_notification']!,
          _rawNotificationMeta,
        ),
      );
    }
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      payee: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      direction: $PaymentsTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      source: $PaymentsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      rawSms: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_sms'],
      ),
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
      bank: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank'],
      ),
      needsReview: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_review'],
      )!,
      excluded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}excluded'],
      )!,
      account: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account'],
      ),
      balancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_paise'],
      ),
      rawNotification: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_notification'],
      ),
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      ),
    );
  }

  @override
  $PaymentsTable createAlias(String alias) {
    return $PaymentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Direction, String, String> $converterdirection =
      const EnumNameConverter<Direction>(Direction.values);
  static JsonTypeConverter2<TransactionSource, String, String>
  $convertersource = const EnumNameConverter<TransactionSource>(
    TransactionSource.values,
  );
}

class PaymentRow extends DataClass implements Insertable<PaymentRow> {
  /// Stable unique id (primary key).
  final String id;

  /// Amount in paise, always positive.
  final int amountPaise;

  /// Who was paid / who paid.
  final String payee;

  /// [Category.id] ("food", or "c-…" for custom categories).
  final String category;

  /// When the payment happened.
  final DateTime date;

  /// [Direction] name (debit/credit).
  final Direction direction;

  /// [TransactionSource] name (sms/manual).
  final TransactionSource source;

  /// Optional user note.
  final String? note;

  /// Original SMS text (never leaves the phone).
  final String? rawSms;

  /// Bank/UPI reference, for spotting duplicates.
  final String? reference;

  /// Bank that sent the SMS (added in schema 2).
  final String? bank;

  /// Whether the app wants the user to confirm this payment.
  final bool needsReview;

  /// Left out of totals (own-account transfer, reversal…). Added in
  /// schema 4.
  final bool excluded;

  /// Last digits of the account or card (added in schema 5).
  final String? account;

  /// Balance after the payment, in paise, from the SMS (schema 5).
  final int? balancePaise;

  /// Payment app notification text (schema 5; never leaves the phone).
  final String? rawNotification;

  /// Payment app that notified, e.g. "Google Pay" (schema 5).
  final String? app;
  const PaymentRow({
    required this.id,
    required this.amountPaise,
    required this.payee,
    required this.category,
    required this.date,
    required this.direction,
    required this.source,
    this.note,
    this.rawSms,
    this.reference,
    this.bank,
    required this.needsReview,
    required this.excluded,
    this.account,
    this.balancePaise,
    this.rawNotification,
    this.app,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['payee'] = Variable<String>(payee);
    map['category'] = Variable<String>(category);
    map['date'] = Variable<DateTime>(date);
    {
      map['direction'] = Variable<String>(
        $PaymentsTable.$converterdirection.toSql(direction),
      );
    }
    {
      map['source'] = Variable<String>(
        $PaymentsTable.$convertersource.toSql(source),
      );
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || rawSms != null) {
      map['raw_sms'] = Variable<String>(rawSms);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || bank != null) {
      map['bank'] = Variable<String>(bank);
    }
    map['needs_review'] = Variable<bool>(needsReview);
    map['excluded'] = Variable<bool>(excluded);
    if (!nullToAbsent || account != null) {
      map['account'] = Variable<String>(account);
    }
    if (!nullToAbsent || balancePaise != null) {
      map['balance_paise'] = Variable<int>(balancePaise);
    }
    if (!nullToAbsent || rawNotification != null) {
      map['raw_notification'] = Variable<String>(rawNotification);
    }
    if (!nullToAbsent || app != null) {
      map['app'] = Variable<String>(app);
    }
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      amountPaise: Value(amountPaise),
      payee: Value(payee),
      category: Value(category),
      date: Value(date),
      direction: Value(direction),
      source: Value(source),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      rawSms: rawSms == null && nullToAbsent
          ? const Value.absent()
          : Value(rawSms),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
      bank: bank == null && nullToAbsent ? const Value.absent() : Value(bank),
      needsReview: Value(needsReview),
      excluded: Value(excluded),
      account: account == null && nullToAbsent
          ? const Value.absent()
          : Value(account),
      balancePaise: balancePaise == null && nullToAbsent
          ? const Value.absent()
          : Value(balancePaise),
      rawNotification: rawNotification == null && nullToAbsent
          ? const Value.absent()
          : Value(rawNotification),
      app: app == null && nullToAbsent ? const Value.absent() : Value(app),
    );
  }

  factory PaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentRow(
      id: serializer.fromJson<String>(json['id']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      payee: serializer.fromJson<String>(json['payee']),
      category: serializer.fromJson<String>(json['category']),
      date: serializer.fromJson<DateTime>(json['date']),
      direction: $PaymentsTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      source: $PaymentsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      note: serializer.fromJson<String?>(json['note']),
      rawSms: serializer.fromJson<String?>(json['rawSms']),
      reference: serializer.fromJson<String?>(json['reference']),
      bank: serializer.fromJson<String?>(json['bank']),
      needsReview: serializer.fromJson<bool>(json['needsReview']),
      excluded: serializer.fromJson<bool>(json['excluded']),
      account: serializer.fromJson<String?>(json['account']),
      balancePaise: serializer.fromJson<int?>(json['balancePaise']),
      rawNotification: serializer.fromJson<String?>(json['rawNotification']),
      app: serializer.fromJson<String?>(json['app']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'payee': serializer.toJson<String>(payee),
      'category': serializer.toJson<String>(category),
      'date': serializer.toJson<DateTime>(date),
      'direction': serializer.toJson<String>(
        $PaymentsTable.$converterdirection.toJson(direction),
      ),
      'source': serializer.toJson<String>(
        $PaymentsTable.$convertersource.toJson(source),
      ),
      'note': serializer.toJson<String?>(note),
      'rawSms': serializer.toJson<String?>(rawSms),
      'reference': serializer.toJson<String?>(reference),
      'bank': serializer.toJson<String?>(bank),
      'needsReview': serializer.toJson<bool>(needsReview),
      'excluded': serializer.toJson<bool>(excluded),
      'account': serializer.toJson<String?>(account),
      'balancePaise': serializer.toJson<int?>(balancePaise),
      'rawNotification': serializer.toJson<String?>(rawNotification),
      'app': serializer.toJson<String?>(app),
    };
  }

  PaymentRow copyWith({
    String? id,
    int? amountPaise,
    String? payee,
    String? category,
    DateTime? date,
    Direction? direction,
    TransactionSource? source,
    Value<String?> note = const Value.absent(),
    Value<String?> rawSms = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    Value<String?> bank = const Value.absent(),
    bool? needsReview,
    bool? excluded,
    Value<String?> account = const Value.absent(),
    Value<int?> balancePaise = const Value.absent(),
    Value<String?> rawNotification = const Value.absent(),
    Value<String?> app = const Value.absent(),
  }) => PaymentRow(
    id: id ?? this.id,
    amountPaise: amountPaise ?? this.amountPaise,
    payee: payee ?? this.payee,
    category: category ?? this.category,
    date: date ?? this.date,
    direction: direction ?? this.direction,
    source: source ?? this.source,
    note: note.present ? note.value : this.note,
    rawSms: rawSms.present ? rawSms.value : this.rawSms,
    reference: reference.present ? reference.value : this.reference,
    bank: bank.present ? bank.value : this.bank,
    needsReview: needsReview ?? this.needsReview,
    excluded: excluded ?? this.excluded,
    account: account.present ? account.value : this.account,
    balancePaise: balancePaise.present ? balancePaise.value : this.balancePaise,
    rawNotification: rawNotification.present
        ? rawNotification.value
        : this.rawNotification,
    app: app.present ? app.value : this.app,
  );
  PaymentRow copyWithCompanion(PaymentsCompanion data) {
    return PaymentRow(
      id: data.id.present ? data.id.value : this.id,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      payee: data.payee.present ? data.payee.value : this.payee,
      category: data.category.present ? data.category.value : this.category,
      date: data.date.present ? data.date.value : this.date,
      direction: data.direction.present ? data.direction.value : this.direction,
      source: data.source.present ? data.source.value : this.source,
      note: data.note.present ? data.note.value : this.note,
      rawSms: data.rawSms.present ? data.rawSms.value : this.rawSms,
      reference: data.reference.present ? data.reference.value : this.reference,
      bank: data.bank.present ? data.bank.value : this.bank,
      needsReview: data.needsReview.present
          ? data.needsReview.value
          : this.needsReview,
      excluded: data.excluded.present ? data.excluded.value : this.excluded,
      account: data.account.present ? data.account.value : this.account,
      balancePaise: data.balancePaise.present
          ? data.balancePaise.value
          : this.balancePaise,
      rawNotification: data.rawNotification.present
          ? data.rawNotification.value
          : this.rawNotification,
      app: data.app.present ? data.app.value : this.app,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentRow(')
          ..write('id: $id, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('payee: $payee, ')
          ..write('category: $category, ')
          ..write('date: $date, ')
          ..write('direction: $direction, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('rawSms: $rawSms, ')
          ..write('reference: $reference, ')
          ..write('bank: $bank, ')
          ..write('needsReview: $needsReview, ')
          ..write('excluded: $excluded, ')
          ..write('account: $account, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('rawNotification: $rawNotification, ')
          ..write('app: $app')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    amountPaise,
    payee,
    category,
    date,
    direction,
    source,
    note,
    rawSms,
    reference,
    bank,
    needsReview,
    excluded,
    account,
    balancePaise,
    rawNotification,
    app,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentRow &&
          other.id == this.id &&
          other.amountPaise == this.amountPaise &&
          other.payee == this.payee &&
          other.category == this.category &&
          other.date == this.date &&
          other.direction == this.direction &&
          other.source == this.source &&
          other.note == this.note &&
          other.rawSms == this.rawSms &&
          other.reference == this.reference &&
          other.bank == this.bank &&
          other.needsReview == this.needsReview &&
          other.excluded == this.excluded &&
          other.account == this.account &&
          other.balancePaise == this.balancePaise &&
          other.rawNotification == this.rawNotification &&
          other.app == this.app);
}

class PaymentsCompanion extends UpdateCompanion<PaymentRow> {
  final Value<String> id;
  final Value<int> amountPaise;
  final Value<String> payee;
  final Value<String> category;
  final Value<DateTime> date;
  final Value<Direction> direction;
  final Value<TransactionSource> source;
  final Value<String?> note;
  final Value<String?> rawSms;
  final Value<String?> reference;
  final Value<String?> bank;
  final Value<bool> needsReview;
  final Value<bool> excluded;
  final Value<String?> account;
  final Value<int?> balancePaise;
  final Value<String?> rawNotification;
  final Value<String?> app;
  final Value<int> rowid;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.payee = const Value.absent(),
    this.category = const Value.absent(),
    this.date = const Value.absent(),
    this.direction = const Value.absent(),
    this.source = const Value.absent(),
    this.note = const Value.absent(),
    this.rawSms = const Value.absent(),
    this.reference = const Value.absent(),
    this.bank = const Value.absent(),
    this.needsReview = const Value.absent(),
    this.excluded = const Value.absent(),
    this.account = const Value.absent(),
    this.balancePaise = const Value.absent(),
    this.rawNotification = const Value.absent(),
    this.app = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentsCompanion.insert({
    required String id,
    required int amountPaise,
    required String payee,
    required String category,
    required DateTime date,
    required Direction direction,
    required TransactionSource source,
    this.note = const Value.absent(),
    this.rawSms = const Value.absent(),
    this.reference = const Value.absent(),
    this.bank = const Value.absent(),
    this.needsReview = const Value.absent(),
    this.excluded = const Value.absent(),
    this.account = const Value.absent(),
    this.balancePaise = const Value.absent(),
    this.rawNotification = const Value.absent(),
    this.app = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       amountPaise = Value(amountPaise),
       payee = Value(payee),
       category = Value(category),
       date = Value(date),
       direction = Value(direction),
       source = Value(source);
  static Insertable<PaymentRow> custom({
    Expression<String>? id,
    Expression<int>? amountPaise,
    Expression<String>? payee,
    Expression<String>? category,
    Expression<DateTime>? date,
    Expression<String>? direction,
    Expression<String>? source,
    Expression<String>? note,
    Expression<String>? rawSms,
    Expression<String>? reference,
    Expression<String>? bank,
    Expression<bool>? needsReview,
    Expression<bool>? excluded,
    Expression<String>? account,
    Expression<int>? balancePaise,
    Expression<String>? rawNotification,
    Expression<String>? app,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (payee != null) 'payee': payee,
      if (category != null) 'category': category,
      if (date != null) 'date': date,
      if (direction != null) 'direction': direction,
      if (source != null) 'source': source,
      if (note != null) 'note': note,
      if (rawSms != null) 'raw_sms': rawSms,
      if (reference != null) 'reference': reference,
      if (bank != null) 'bank': bank,
      if (needsReview != null) 'needs_review': needsReview,
      if (excluded != null) 'excluded': excluded,
      if (account != null) 'account': account,
      if (balancePaise != null) 'balance_paise': balancePaise,
      if (rawNotification != null) 'raw_notification': rawNotification,
      if (app != null) 'app': app,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentsCompanion copyWith({
    Value<String>? id,
    Value<int>? amountPaise,
    Value<String>? payee,
    Value<String>? category,
    Value<DateTime>? date,
    Value<Direction>? direction,
    Value<TransactionSource>? source,
    Value<String?>? note,
    Value<String?>? rawSms,
    Value<String?>? reference,
    Value<String?>? bank,
    Value<bool>? needsReview,
    Value<bool>? excluded,
    Value<String?>? account,
    Value<int?>? balancePaise,
    Value<String?>? rawNotification,
    Value<String?>? app,
    Value<int>? rowid,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      amountPaise: amountPaise ?? this.amountPaise,
      payee: payee ?? this.payee,
      category: category ?? this.category,
      date: date ?? this.date,
      direction: direction ?? this.direction,
      source: source ?? this.source,
      note: note ?? this.note,
      rawSms: rawSms ?? this.rawSms,
      reference: reference ?? this.reference,
      bank: bank ?? this.bank,
      needsReview: needsReview ?? this.needsReview,
      excluded: excluded ?? this.excluded,
      account: account ?? this.account,
      balancePaise: balancePaise ?? this.balancePaise,
      rawNotification: rawNotification ?? this.rawNotification,
      app: app ?? this.app,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (payee.present) {
      map['payee'] = Variable<String>(payee.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $PaymentsTable.$converterdirection.toSql(direction.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $PaymentsTable.$convertersource.toSql(source.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rawSms.present) {
      map['raw_sms'] = Variable<String>(rawSms.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (bank.present) {
      map['bank'] = Variable<String>(bank.value);
    }
    if (needsReview.present) {
      map['needs_review'] = Variable<bool>(needsReview.value);
    }
    if (excluded.present) {
      map['excluded'] = Variable<bool>(excluded.value);
    }
    if (account.present) {
      map['account'] = Variable<String>(account.value);
    }
    if (balancePaise.present) {
      map['balance_paise'] = Variable<int>(balancePaise.value);
    }
    if (rawNotification.present) {
      map['raw_notification'] = Variable<String>(rawNotification.value);
    }
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('payee: $payee, ')
          ..write('category: $category, ')
          ..write('date: $date, ')
          ..write('direction: $direction, ')
          ..write('source: $source, ')
          ..write('note: $note, ')
          ..write('rawSms: $rawSms, ')
          ..write('reference: $reference, ')
          ..write('bank: $bank, ')
          ..write('needsReview: $needsReview, ')
          ..write('excluded: $excluded, ')
          ..write('account: $account, ')
          ..write('balancePaise: $balancePaise, ')
          ..write('rawNotification: $rawNotification, ')
          ..write('app: $app, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomCategoriesTable extends CustomCategories
    with TableInfo<$CustomCategoriesTable, CustomCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    label,
    iconKey,
    color,
    description,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomCategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomCategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CustomCategoriesTable createAlias(String alias) {
    return $CustomCategoriesTable(attachedDatabase, alias);
  }
}

class CustomCategoryRow extends DataClass
    implements Insertable<CustomCategoryRow> {
  /// "c-…" id stored with payments.
  final String id;

  /// Display name.
  final String label;

  /// Key into `categoryIcons`.
  final String iconKey;

  /// Tile colour as ARGB.
  final int color;

  /// What belongs in it; used to recognise payments. Required.
  final String description;

  /// When it was created (for ordering).
  final DateTime createdAt;
  const CustomCategoryRow({
    required this.id,
    required this.label,
    required this.iconKey,
    required this.color,
    required this.description,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['label'] = Variable<String>(label);
    map['icon_key'] = Variable<String>(iconKey);
    map['color'] = Variable<int>(color);
    map['description'] = Variable<String>(description);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CustomCategoriesCompanion toCompanion(bool nullToAbsent) {
    return CustomCategoriesCompanion(
      id: Value(id),
      label: Value(label),
      iconKey: Value(iconKey),
      color: Value(color),
      description: Value(description),
      createdAt: Value(createdAt),
    );
  }

  factory CustomCategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomCategoryRow(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      color: serializer.fromJson<int>(json['color']),
      description: serializer.fromJson<String>(json['description']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String>(label),
      'iconKey': serializer.toJson<String>(iconKey),
      'color': serializer.toJson<int>(color),
      'description': serializer.toJson<String>(description),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CustomCategoryRow copyWith({
    String? id,
    String? label,
    String? iconKey,
    int? color,
    String? description,
    DateTime? createdAt,
  }) => CustomCategoryRow(
    id: id ?? this.id,
    label: label ?? this.label,
    iconKey: iconKey ?? this.iconKey,
    color: color ?? this.color,
    description: description ?? this.description,
    createdAt: createdAt ?? this.createdAt,
  );
  CustomCategoryRow copyWithCompanion(CustomCategoriesCompanion data) {
    return CustomCategoryRow(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      color: data.color.present ? data.color.value : this.color,
      description: data.description.present
          ? data.description.value
          : this.description,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomCategoryRow(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('iconKey: $iconKey, ')
          ..write('color: $color, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, label, iconKey, color, description, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomCategoryRow &&
          other.id == this.id &&
          other.label == this.label &&
          other.iconKey == this.iconKey &&
          other.color == this.color &&
          other.description == this.description &&
          other.createdAt == this.createdAt);
}

class CustomCategoriesCompanion extends UpdateCompanion<CustomCategoryRow> {
  final Value<String> id;
  final Value<String> label;
  final Value<String> iconKey;
  final Value<int> color;
  final Value<String> description;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CustomCategoriesCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.color = const Value.absent(),
    this.description = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomCategoriesCompanion.insert({
    required String id,
    required String label,
    required String iconKey,
    required int color,
    required String description,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       label = Value(label),
       iconKey = Value(iconKey),
       color = Value(color),
       description = Value(description),
       createdAt = Value(createdAt);
  static Insertable<CustomCategoryRow> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<String>? iconKey,
    Expression<int>? color,
    Expression<String>? description,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (iconKey != null) 'icon_key': iconKey,
      if (color != null) 'color': color,
      if (description != null) 'description': description,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? label,
    Value<String>? iconKey,
    Value<int>? color,
    Value<String>? description,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CustomCategoriesCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('iconKey: $iconKey, ')
          ..write('color: $color, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeeRulesTable extends PayeeRules
    with TableInfo<$PayeeRulesTable, PayeeRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeeRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _payeeKeyMeta = const VerificationMeta(
    'payeeKey',
  );
  @override
  late final GeneratedColumn<String> payeeKey = GeneratedColumn<String>(
    'payee_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [payeeKey, categoryId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payee_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('payee_key')) {
      context.handle(
        _payeeKeyMeta,
        payeeKey.isAcceptableOrUnknown(data['payee_key']!, _payeeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeKeyMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {payeeKey};
  @override
  PayeeRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeRuleRow(
      payeeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_key'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PayeeRulesTable createAlias(String alias) {
    return $PayeeRulesTable(attachedDatabase, alias);
  }
}

class PayeeRuleRow extends DataClass implements Insertable<PayeeRuleRow> {
  /// Normalised payee (see `payeeKey`).
  final String payeeKey;

  /// Category id to use.
  final String categoryId;

  /// When the rule was last set.
  final DateTime updatedAt;
  const PayeeRuleRow({
    required this.payeeKey,
    required this.categoryId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['payee_key'] = Variable<String>(payeeKey);
    map['category_id'] = Variable<String>(categoryId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PayeeRulesCompanion toCompanion(bool nullToAbsent) {
    return PayeeRulesCompanion(
      payeeKey: Value(payeeKey),
      categoryId: Value(categoryId),
      updatedAt: Value(updatedAt),
    );
  }

  factory PayeeRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeRuleRow(
      payeeKey: serializer.fromJson<String>(json['payeeKey']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'payeeKey': serializer.toJson<String>(payeeKey),
      'categoryId': serializer.toJson<String>(categoryId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PayeeRuleRow copyWith({
    String? payeeKey,
    String? categoryId,
    DateTime? updatedAt,
  }) => PayeeRuleRow(
    payeeKey: payeeKey ?? this.payeeKey,
    categoryId: categoryId ?? this.categoryId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PayeeRuleRow copyWithCompanion(PayeeRulesCompanion data) {
    return PayeeRuleRow(
      payeeKey: data.payeeKey.present ? data.payeeKey.value : this.payeeKey,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRuleRow(')
          ..write('payeeKey: $payeeKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(payeeKey, categoryId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeRuleRow &&
          other.payeeKey == this.payeeKey &&
          other.categoryId == this.categoryId &&
          other.updatedAt == this.updatedAt);
}

class PayeeRulesCompanion extends UpdateCompanion<PayeeRuleRow> {
  final Value<String> payeeKey;
  final Value<String> categoryId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PayeeRulesCompanion({
    this.payeeKey = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeeRulesCompanion.insert({
    required String payeeKey,
    required String categoryId,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : payeeKey = Value(payeeKey),
       categoryId = Value(categoryId),
       updatedAt = Value(updatedAt);
  static Insertable<PayeeRuleRow> custom({
    Expression<String>? payeeKey,
    Expression<String>? categoryId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (payeeKey != null) 'payee_key': payeeKey,
      if (categoryId != null) 'category_id': categoryId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeeRulesCompanion copyWith({
    Value<String>? payeeKey,
    Value<String>? categoryId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PayeeRulesCompanion(
      payeeKey: payeeKey ?? this.payeeKey,
      categoryId: categoryId ?? this.categoryId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (payeeKey.present) {
      map['payee_key'] = Variable<String>(payeeKey.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRulesCompanion(')
          ..write('payeeKey: $payeeKey, ')
          ..write('categoryId: $categoryId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$SavvoDatabase extends GeneratedDatabase {
  _$SavvoDatabase(QueryExecutor e) : super(e);
  $SavvoDatabaseManager get managers => $SavvoDatabaseManager(this);
  late final $PaymentsTable payments = $PaymentsTable(this);
  late final $CustomCategoriesTable customCategories = $CustomCategoriesTable(
    this,
  );
  late final $PayeeRulesTable payeeRules = $PayeeRulesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    payments,
    customCategories,
    payeeRules,
  ];
}

typedef $$PaymentsTableCreateCompanionBuilder =
    PaymentsCompanion Function({
      required String id,
      required int amountPaise,
      required String payee,
      required String category,
      required DateTime date,
      required Direction direction,
      required TransactionSource source,
      Value<String?> note,
      Value<String?> rawSms,
      Value<String?> reference,
      Value<String?> bank,
      Value<bool> needsReview,
      Value<bool> excluded,
      Value<String?> account,
      Value<int?> balancePaise,
      Value<String?> rawNotification,
      Value<String?> app,
      Value<int> rowid,
    });
typedef $$PaymentsTableUpdateCompanionBuilder =
    PaymentsCompanion Function({
      Value<String> id,
      Value<int> amountPaise,
      Value<String> payee,
      Value<String> category,
      Value<DateTime> date,
      Value<Direction> direction,
      Value<TransactionSource> source,
      Value<String?> note,
      Value<String?> rawSms,
      Value<String?> reference,
      Value<String?> bank,
      Value<bool> needsReview,
      Value<bool> excluded,
      Value<String?> account,
      Value<int?> balancePaise,
      Value<String?> rawNotification,
      Value<String?> app,
      Value<int> rowid,
    });

class $$PaymentsTableFilterComposer
    extends Composer<_$SavvoDatabase, $PaymentsTable> {
  $$PaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Direction, Direction, String> get direction =>
      $composableBuilder(
        column: $table.direction,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TransactionSource, TransactionSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawSms => $composableBuilder(
    column: $table.rawSms,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get excluded => $composableBuilder(
    column: $table.excluded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get account => $composableBuilder(
    column: $table.account,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawNotification => $composableBuilder(
    column: $table.rawNotification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PaymentsTableOrderingComposer
    extends Composer<_$SavvoDatabase, $PaymentsTable> {
  $$PaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawSms => $composableBuilder(
    column: $table.rawSms,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get excluded => $composableBuilder(
    column: $table.excluded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get account => $composableBuilder(
    column: $table.account,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawNotification => $composableBuilder(
    column: $table.rawNotification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PaymentsTableAnnotationComposer
    extends Composer<_$SavvoDatabase, $PaymentsTable> {
  $$PaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Direction, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TransactionSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get rawSms =>
      $composableBuilder(column: $table.rawSms, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get bank =>
      $composableBuilder(column: $table.bank, builder: (column) => column);

  GeneratedColumn<bool> get needsReview => $composableBuilder(
    column: $table.needsReview,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get excluded =>
      $composableBuilder(column: $table.excluded, builder: (column) => column);

  GeneratedColumn<String> get account =>
      $composableBuilder(column: $table.account, builder: (column) => column);

  GeneratedColumn<int> get balancePaise => $composableBuilder(
    column: $table.balancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawNotification => $composableBuilder(
    column: $table.rawNotification,
    builder: (column) => column,
  );

  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);
}

class $$PaymentsTableTableManager
    extends
        RootTableManager<
          _$SavvoDatabase,
          $PaymentsTable,
          PaymentRow,
          $$PaymentsTableFilterComposer,
          $$PaymentsTableOrderingComposer,
          $$PaymentsTableAnnotationComposer,
          $$PaymentsTableCreateCompanionBuilder,
          $$PaymentsTableUpdateCompanionBuilder,
          (
            PaymentRow,
            BaseReferences<_$SavvoDatabase, $PaymentsTable, PaymentRow>,
          ),
          PaymentRow,
          PrefetchHooks Function()
        > {
  $$PaymentsTableTableManager(_$SavvoDatabase db, $PaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<Direction> direction = const Value.absent(),
                Value<TransactionSource> source = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> rawSms = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> bank = const Value.absent(),
                Value<bool> needsReview = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                Value<String?> account = const Value.absent(),
                Value<int?> balancePaise = const Value.absent(),
                Value<String?> rawNotification = const Value.absent(),
                Value<String?> app = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                amountPaise: amountPaise,
                payee: payee,
                category: category,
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
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int amountPaise,
                required String payee,
                required String category,
                required DateTime date,
                required Direction direction,
                required TransactionSource source,
                Value<String?> note = const Value.absent(),
                Value<String?> rawSms = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> bank = const Value.absent(),
                Value<bool> needsReview = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                Value<String?> account = const Value.absent(),
                Value<int?> balancePaise = const Value.absent(),
                Value<String?> rawNotification = const Value.absent(),
                Value<String?> app = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion.insert(
                id: id,
                amountPaise: amountPaise,
                payee: payee,
                category: category,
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
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentsTable, PaymentRow>(table),
                  BaseReferences<_$SavvoDatabase, $PaymentsTable, PaymentRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$SavvoDatabase,
      $PaymentsTable,
      PaymentRow,
      $$PaymentsTableFilterComposer,
      $$PaymentsTableOrderingComposer,
      $$PaymentsTableAnnotationComposer,
      $$PaymentsTableCreateCompanionBuilder,
      $$PaymentsTableUpdateCompanionBuilder,
      (PaymentRow, BaseReferences<_$SavvoDatabase, $PaymentsTable, PaymentRow>),
      PaymentRow,
      PrefetchHooks Function()
    >;
typedef $$CustomCategoriesTableCreateCompanionBuilder =
    CustomCategoriesCompanion Function({
      required String id,
      required String label,
      required String iconKey,
      required int color,
      required String description,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CustomCategoriesTableUpdateCompanionBuilder =
    CustomCategoriesCompanion Function({
      Value<String> id,
      Value<String> label,
      Value<String> iconKey,
      Value<int> color,
      Value<String> description,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CustomCategoriesTableFilterComposer
    extends Composer<_$SavvoDatabase, $CustomCategoriesTable> {
  $$CustomCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomCategoriesTableOrderingComposer
    extends Composer<_$SavvoDatabase, $CustomCategoriesTable> {
  $$CustomCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomCategoriesTableAnnotationComposer
    extends Composer<_$SavvoDatabase, $CustomCategoriesTable> {
  $$CustomCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CustomCategoriesTableTableManager
    extends
        RootTableManager<
          _$SavvoDatabase,
          $CustomCategoriesTable,
          CustomCategoryRow,
          $$CustomCategoriesTableFilterComposer,
          $$CustomCategoriesTableOrderingComposer,
          $$CustomCategoriesTableAnnotationComposer,
          $$CustomCategoriesTableCreateCompanionBuilder,
          $$CustomCategoriesTableUpdateCompanionBuilder,
          (
            CustomCategoryRow,
            BaseReferences<
              _$SavvoDatabase,
              $CustomCategoriesTable,
              CustomCategoryRow
            >,
          ),
          CustomCategoryRow,
          PrefetchHooks Function()
        > {
  $$CustomCategoriesTableTableManager(
    _$SavvoDatabase db,
    $CustomCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomCategoriesCompanion(
                id: id,
                label: label,
                iconKey: iconKey,
                color: color,
                description: description,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String label,
                required String iconKey,
                required int color,
                required String description,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomCategoriesCompanion.insert(
                id: id,
                label: label,
                iconKey: iconKey,
                color: color,
                description: description,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomCategoriesTable, CustomCategoryRow>(table),
                  BaseReferences<
                    _$SavvoDatabase,
                    $CustomCategoriesTable,
                    CustomCategoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$SavvoDatabase,
      $CustomCategoriesTable,
      CustomCategoryRow,
      $$CustomCategoriesTableFilterComposer,
      $$CustomCategoriesTableOrderingComposer,
      $$CustomCategoriesTableAnnotationComposer,
      $$CustomCategoriesTableCreateCompanionBuilder,
      $$CustomCategoriesTableUpdateCompanionBuilder,
      (
        CustomCategoryRow,
        BaseReferences<
          _$SavvoDatabase,
          $CustomCategoriesTable,
          CustomCategoryRow
        >,
      ),
      CustomCategoryRow,
      PrefetchHooks Function()
    >;
typedef $$PayeeRulesTableCreateCompanionBuilder =
    PayeeRulesCompanion Function({
      required String payeeKey,
      required String categoryId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$PayeeRulesTableUpdateCompanionBuilder =
    PayeeRulesCompanion Function({
      Value<String> payeeKey,
      Value<String> categoryId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PayeeRulesTableFilterComposer
    extends Composer<_$SavvoDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PayeeRulesTableOrderingComposer
    extends Composer<_$SavvoDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PayeeRulesTableAnnotationComposer
    extends Composer<_$SavvoDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get payeeKey =>
      $composableBuilder(column: $table.payeeKey, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PayeeRulesTableTableManager
    extends
        RootTableManager<
          _$SavvoDatabase,
          $PayeeRulesTable,
          PayeeRuleRow,
          $$PayeeRulesTableFilterComposer,
          $$PayeeRulesTableOrderingComposer,
          $$PayeeRulesTableAnnotationComposer,
          $$PayeeRulesTableCreateCompanionBuilder,
          $$PayeeRulesTableUpdateCompanionBuilder,
          (
            PayeeRuleRow,
            BaseReferences<_$SavvoDatabase, $PayeeRulesTable, PayeeRuleRow>,
          ),
          PayeeRuleRow,
          PrefetchHooks Function()
        > {
  $$PayeeRulesTableTableManager(_$SavvoDatabase db, $PayeeRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PayeeRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PayeeRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PayeeRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> payeeKey = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion(
                payeeKey: payeeKey,
                categoryId: categoryId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String payeeKey,
                required String categoryId,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion.insert(
                payeeKey: payeeKey,
                categoryId: categoryId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PayeeRulesTable, PayeeRuleRow>(table),
                  BaseReferences<
                    _$SavvoDatabase,
                    $PayeeRulesTable,
                    PayeeRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PayeeRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$SavvoDatabase,
      $PayeeRulesTable,
      PayeeRuleRow,
      $$PayeeRulesTableFilterComposer,
      $$PayeeRulesTableOrderingComposer,
      $$PayeeRulesTableAnnotationComposer,
      $$PayeeRulesTableCreateCompanionBuilder,
      $$PayeeRulesTableUpdateCompanionBuilder,
      (
        PayeeRuleRow,
        BaseReferences<_$SavvoDatabase, $PayeeRulesTable, PayeeRuleRow>,
      ),
      PayeeRuleRow,
      PrefetchHooks Function()
    >;

class $SavvoDatabaseManager {
  final _$SavvoDatabase _db;
  $SavvoDatabaseManager(this._db);
  $$PaymentsTableTableManager get payments =>
      $$PaymentsTableTableManager(_db, _db.payments);
  $$CustomCategoriesTableTableManager get customCategories =>
      $$CustomCategoriesTableTableManager(_db, _db.customCategories);
  $$PayeeRulesTableTableManager get payeeRules =>
      $$PayeeRulesTableTableManager(_db, _db.payeeRules);
}
