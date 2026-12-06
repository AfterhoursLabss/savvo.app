import 'package:drift/drift.dart';

import '../db/database.dart';
import '../models/category.dart';

/// Storage for custom categories and learned payee rules.
abstract interface class CategoryRepository {
  /// Custom categories, oldest first.
  Future<List<Category>> loadCustom();

  /// Inserts or updates a custom category.
  Future<void> saveCustom(Category category);

  /// Deletes a custom category (its payments then read as Other).
  Future<void> deleteCustom(String id);

  /// Learned rules: payee key → category id.
  Future<Map<String, String>> loadRules();

  /// Saves (or replaces) a rule.
  Future<void> saveRule(String payeeKey, String categoryId);
}

/// On-device SQLite implementation.
class DriftCategoryRepository implements CategoryRepository {
  /// Creates a repository over [_db].
  DriftCategoryRepository(this._db);

  final SavvoDatabase _db;

  @override
  Future<List<Category>> loadCustom() async {
    final rows = await (_db.select(
      _db.customCategories,
    )..orderBy([(c) => OrderingTerm.asc(c.createdAt)])).get();
    return [for (final r in rows) r.toCategory()];
  }

  @override
  Future<void> saveCustom(Category c) => _db
      .into(_db.customCategories)
      .insertOnConflictUpdate(
        CustomCategoriesCompanion.insert(
          id: c.id,
          label: c.label,
          iconKey: c.iconKey,
          color: c.tileColor.toARGB32(),
          description: c.description,
          createdAt: DateTime.now(),
        ),
      );

  @override
  Future<void> deleteCustom(String id) =>
      (_db.delete(_db.customCategories)..where((c) => c.id.equals(id))).go();

  @override
  Future<Map<String, String>> loadRules() async {
    final rows = await _db.select(_db.payeeRules).get();
    return {for (final r in rows) r.payeeKey: r.categoryId};
  }

  @override
  Future<void> saveRule(String payeeKey, String categoryId) => _db
      .into(_db.payeeRules)
      .insertOnConflictUpdate(
        PayeeRulesCompanion.insert(
          payeeKey: payeeKey,
          categoryId: categoryId,
          updatedAt: DateTime.now(),
        ),
      );
}

/// In-memory implementation for tests.
class InMemoryCategoryRepository implements CategoryRepository {
  final _custom = <String, Category>{};
  final _rules = <String, String>{};

  @override
  Future<List<Category>> loadCustom() async => _custom.values.toList();

  @override
  Future<void> saveCustom(Category category) async =>
      _custom[category.id] = category;

  @override
  Future<void> deleteCustom(String id) async => _custom.remove(id);

  @override
  Future<Map<String, String>> loadRules() async => {..._rules};

  @override
  Future<void> saveRule(String payeeKey, String categoryId) async =>
      _rules[payeeKey] = categoryId;
}
