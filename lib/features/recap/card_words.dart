import '../../core/format/currency.dart';
import '../../data/models/category.dart';
import 'recap.dart';

/// "1 payment", "23 payments".
String count(int n, String one, [String? many]) =>
    '${groupedCount(n)} ${n == 1 ? one : many ?? '${one}s'}';

/// [n] with Indian grouping: "1,204".
String groupedCount(int n) => formatRupees(n * 100).replaceFirst('₹', '');

/// [paise] to the nearest rupee.
String wholeRupees(int paise) => formatRupees((paise / 100).round() * 100);

/// A category's name inside a sentence: "food", but "EMI" stays as it is.
String inSentence(Category category) => category.label
    .split(' ')
    .map((w) => w == w.toUpperCase() ? w : w.toLowerCase())
    .join(' ');

/// "Food", "Food & Travel", "Food, Groceries & Travel".
String listed(Iterable<Category> categories) {
  final names = [for (final c in categories) c.label];
  if (names.length < 2) return names.join();
  return '${names.take(names.length - 1).join(', ')} & ${names.last}';
}

/// "mostly food" when it really is most of it, else "food on top".
String leading(Recap r) {
  final name = inSentence(r.top.category);
  return r.top.share >= 0.5 ? 'mostly $name' : '$name on top';
}

/// "12% less", "8% more" or "About the same", or null when [Recap.change]
/// is.
String? comparison(Recap r) => switch (r.change) {
  null => null,
  final c when c.abs() < 2 => 'About the same',
  // Three times as much reads better than "200% more".
  final c when c >= 100 => '${(1 + c / 100).toStringAsFixed(1)} times',
  final c => '${c.abs()}% ${c < 0 ? 'less' : 'more'}',
};
