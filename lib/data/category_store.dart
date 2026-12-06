import 'package:flutter/widgets.dart';

import 'categorize.dart';
import 'models/category.dart';
import 'repositories/category_repository.dart';

/// The user's own categories and what Savvo learned from their corrections.
///
/// Keeps [Category.custom] in sync (so payments can look their category up
/// by id) and builds the [categorizer] used for new and re-checked payments.
class CategoryStore extends ChangeNotifier {
  /// Creates a store backed by [_repository].
  CategoryStore(this._repository);

  final CategoryRepository _repository;
  Map<String, String> _rules = const {};
  int _seq = 0;

  /// Every category (built-ins with custom ones before Other).
  List<Category> get all => Category.all;

  /// Only the user's categories.
  List<Category> get custom => Category.custom;

  /// Categorizer with the user's categories and learned rules.
  Categorizer get categorizer =>
      Categorizer(custom: Category.custom, rules: _rules);

  /// Loads custom categories and rules. Call before loading payments.
  Future<void> load() async {
    Category.setCustom(await _repository.loadCustom());
    _rules = await _repository.loadRules();
    notifyListeners();
  }

  /// Creates a custom category. [label] and [description] must not be
  /// empty; the description is what lets Savvo recognise its payments.
  Future<Category> add({
    required String label,
    required String description,
    required String iconKey,
    required Color color,
  }) async {
    assert(label.trim().isNotEmpty && description.trim().isNotEmpty);
    final c = Category(
      id: 'c-${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
      label: label.trim(),
      iconKey: iconKey,
      tileColor: color,
      description: description.trim(),
      isCustom: true,
    );
    await _repository.saveCustom(c);
    Category.setCustom([...Category.custom, c]);
    notifyListeners();
    return c;
  }

  /// Saves changes to a custom category.
  Future<void> update(Category category) async {
    await _repository.saveCustom(category);
    Category.setCustom([
      for (final c in Category.custom) c.id == category.id ? category : c,
    ]);
    notifyListeners();
  }

  /// Deletes a custom category; its payments show as Other.
  Future<void> delete(String id) async {
    await _repository.deleteCustom(id);
    Category.setCustom(Category.custom.where((c) => c.id != id).toList());
    notifyListeners();
  }

  /// Remembers that payments to [payee] belong in [category].
  Future<void> learn(String payee, Category category) async {
    final key = payeeKey(payee);
    if (key.isEmpty || _rules[key] == category.id) return;
    await _repository.saveRule(key, category.id);
    _rules = {..._rules, key: category.id};
  }
}

/// Exposes the [CategoryStore] to widgets and rebuilds them on changes.
class CategoryScope extends InheritedNotifier<CategoryStore> {
  /// Wraps [child].
  const CategoryScope({
    super.key,
    required CategoryStore store,
    required super.child,
  }) : super(notifier: store);

  /// The nearest store, subscribing to changes.
  static CategoryStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CategoryScope>()!.notifier!;

  /// The nearest store without subscribing (for callbacks).
  static CategoryStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CategoryScope>()!.notifier!;
}
