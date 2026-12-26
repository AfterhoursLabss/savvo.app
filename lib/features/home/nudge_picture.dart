import '../../data/models/category.dart';

/// The figures behind a nudge's drawing. The picture is the number: each
/// kind is drawn to scale from what's here, never from made-up values.
sealed class NudgePicture {
  const NudgePicture();

  /// The same picture without the amounts, and without a hint of who was paid.
  NudgePicture forSharing() => this;

  static final _amount = RegExp(r'\s*₹[\d,.]+');

  static String _bare(String label) => label.replaceAll(_amount, '').trim();
}

/// Two shops for one category, then and now; their areas match the amounts.
/// Nothing [before] is an empty plot.
class ShopsPicture extends NudgePicture {
  /// Creates the picture.
  const ShopsPicture({
    required this.category,
    required this.before,
    required this.after,
    required this.beforeLabel,
    required this.afterLabel,
  });

  /// Shown on the shops' signs.
  final Category category;

  /// Spent by the same point last month, in paise.
  final int before;

  /// Spent so far this month, in paise.
  final int after;

  /// Written on the street under each shop.
  final String beforeLabel, afterLabel;

  @override
  NudgePicture forSharing() => ShopsPicture(
    category: category,
    before: before,
    after: after,
    beforeLabel: NudgePicture._bare(beforeLabel),
    afterLabel: NudgePicture._bare(afterLabel),
  );
}

/// A row of buildings, one per value, as tall as it is. A lit one with no
/// value is a plot with a tree: a day without spending.
class TowersPicture extends NudgePicture {
  /// Creates the picture.
  const TowersPicture({
    required this.values,
    required this.labels,
    required this.lit,
  });

  /// Amounts in paise, left to right.
  final List<int> values;

  /// Written on the street under each building.
  final List<String> labels;

  /// Indexes of the buildings the message is about.
  final Set<int> lit;

  @override
  NudgePicture forSharing() => TowersPicture(
    values: values,
    labels: [for (final l in labels) NudgePicture._bare(l)],
    lit: lit,
  );
}

/// A rooftop water tank, filled to [share] (0 to 1).
class TankPicture extends NudgePicture {
  /// Creates the picture.
  const TankPicture({required this.share, required this.label});

  /// How full it is, 0 to 1.
  final double share;

  /// Written next to the water line.
  final String label;
}

/// A building growing toward, or past, a line it was meant to stay under.
class LimitPicture extends NudgePicture {
  /// Creates the picture.
  const LimitPicture({
    required this.value,
    required this.limit,
    this.projected,
    required this.limitLabel,
    required this.valueLabel,
  });

  /// Spent so far, in paise.
  final int value;

  /// Budget or income, in paise.
  final int limit;

  /// Where it's heading, in paise; drawn as scaffolding.
  final int? projected;

  /// Written on the line.
  final String limitLabel;

  /// Written on the street.
  final String valueLabel;

  @override
  NudgePicture forSharing() => LimitPicture(
    value: value,
    limit: limit,
    projected: projected,
    limitLabel: NudgePicture._bare(limitLabel),
    valueLabel: NudgePicture._bare(valueLabel),
  );
}

/// A building with 50 windows, [share] percent of them lit.
class WindowsPicture extends NudgePicture {
  /// Creates the picture.
  const WindowsPicture({
    required this.share,
    required this.label,
    this.category,
  });

  /// Percent of the windows that are lit.
  final int share;

  /// Says what the lit ones are.
  final String label;

  /// Shown on the roof.
  final Category? category;
}

/// What a [CountPicture] is a pile, row or street of.
enum CountScene {
  /// Small payments, stacked as bricks.
  bricks(45),

  /// Orders, as parcels beside a scooter.
  parcels(15),

  /// Late orders, as lit windows at night.
  lateWindows(24),

  /// Cash withdrawals, as notes from a machine.
  notes(8),

  /// Bank charges, as coins on the bank's steps.
  coins(12),

  /// Investments, as trees.
  trees(6);

  const CountScene(this.most);

  /// Most it draws; the label always has the real count.
  final int most;
}

/// One thing drawn per payment.
class CountPicture extends NudgePicture {
  /// Creates the picture.
  const CountPicture(this.scene, {required this.count, required this.label});

  /// What is drawn.
  final CountScene scene;

  /// How many.
  final int count;

  /// Written on the street.
  final String label;
}

/// A hoarding on the roof for each repeat payment, with its initial.
class HoardingsPicture extends NudgePicture {
  /// Creates the picture.
  const HoardingsPicture(this.names);

  /// Who is paid, first letters shown.
  final List<String> names;

  @override
  NudgePicture forSharing() =>
      HoardingsPicture([for (var i = 1; i <= names.length; i++) '$i']);
}
