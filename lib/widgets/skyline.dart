import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../data/transaction_store.dart';

/// A row of days as buildings: how tall each is and how many windows it has.
class SkylineData {
  /// Creates the data; the lists have one entry per day.
  const SkylineData({
    required this.heights,
    required this.payments,
    required this.today,
    required this.lit,
  });

  /// The skyline of [days], with [now]'s building lit.
  factory SkylineData.of(List<DaySpend> days, DateTime now) {
    final i = days.indexWhere(
      (d) => d.day == DateTime(now.year, now.month, now.day),
    );
    final today = i == -1 ? days.length - 1 : i;
    return SkylineData(
      heights: heightsOf(days),
      payments: [for (final d in days) d.payments],
      today: today,
      lit: {today},
    );
  }

  /// The skyline of [days] once enough of them have spending to look like a
  /// city; until then a plain one that stands for no figures.
  factory SkylineData.forBrand(List<DaySpend> days, DateTime now) =>
      days.where((d) => d.payments > 0).length < 6
      ? plain
      : SkylineData.of(days, now);

  /// Each day's height, 0 to 1. Softened, so one rent payment doesn't
  /// flatten every other day; the exact amount is a tap away.
  static List<double> heightsOf(List<DaySpend> days) {
    final most = days.fold(1, (m, d) => math.max(m, d.paise));
    return [for (final d in days) soften(d.paise / most)];
  }

  /// How heights grow with spending: slower than the amount itself.
  static double soften(double amount) => math.pow(amount, 0.62).toDouble();

  /// A city with nobody's figures in it, for before there are any.
  static const plain = SkylineData(
    heights: [
      0.32, 0.5, 0.2, 0.68, 0.43, 0.92, 0.62, 0.25, 0.38, 0.77, //
      0.48, 0.17, 0.57, 1, 0.73, 0.33, 0.45, 0.23, 0.63, 0.83, //
      0.52, 0.28, 0.4, 0.7, 0.37, 0.58, 0.8, 0.3, 0.47, 0.22,
    ],
    payments: [
      99, 99, 99, 99, 99, 99, 99, 99, 99, 99, //
      99, 99, 99, 99, 99, 99, 99, 99, 99, 99, //
      99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    ],
    today: 29,
    lit: {5, 13, 19, 26},
  );

  /// Height of each building, 0 (an empty lot) to 1.
  final List<double> heights;

  /// Payments of each day, one window each.
  final List<int> payments;

  /// Index of today; later days are lots still to be built on.
  final int today;

  /// Buildings that stand out.
  final Set<int> lit;
}

/// Draws a [SkylineData] across the whole canvas, standing on its bottom
/// edge. Draw what's behind it (sky, sun) first.
class SkylinePainter extends CustomPainter {
  /// Creates the painter with colours already resolved.
  const SkylinePainter({
    required this.heights,
    required this.payments,
    required this.today,
    required this.lit,
    required this.building,
    required this.buildingLit,
    required this.window,
    required this.windowLit,
    this.headroom = 40,
  });

  /// Draws [data] in [context]'s colours, [t] (0 to 1) of the way up, days
  /// one after the other.
  factory SkylinePainter.of(
    BuildContext context,
    SkylineData data, {
    double t = 1,
    double headroom = 40,
  }) {
    Color c(Color color) => CupertinoDynamicColor.resolve(color, context);
    return SkylinePainter(
      heights: [
        for (final (i, h) in data.heights.indexed)
          h * risen(i, data.heights.length, t),
      ],
      payments: data.payments,
      today: data.today,
      lit: data.lit,
      building: c(SavvoColors.building),
      buildingLit: c(SavvoColors.buildingLit),
      window: c(SavvoColors.sky),
      windowLit: c(SavvoColors.windowLit),
      headroom: headroom,
    );
  }

  /// How far building [i] of [count] has risen at [t]; later days start a
  /// little later.
  static double risen(int i, int count, double t) {
    final start = i / count * 0.45;
    return Curves.easeOutCubic.transform(((t - start) / 0.55).clamp(0.0, 1.0));
  }

  /// Height of each building, 0 (an empty lot) to 1.
  final List<double> heights;

  /// Payments of each day, one window each.
  final List<int> payments;

  /// Index of today.
  final int today;

  /// Buildings that stand out.
  final Set<int> lit;

  /// Colour of a building, and of one that stands out.
  final Color building, buildingLit;

  /// Colour of a window, and of one in a lit building.
  final Color window, windowLit;

  /// Room left above the tallest building.
  final double headroom;

  /// An empty lot: a day with no spending, or one still to come.
  static const _lot = 5.0;

  /// The smallest building, tall enough for a window.
  static const _smallest = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / heights.length;
    final paint = Paint()..isAntiAlias = true;
    final tallest = size.height - headroom - _smallest;
    final k = (slot / 12.6).clamp(0.8, 2.0);
    for (final (i, h) in heights.indexed) {
      final x = i * slot;
      final height = h == 0
          ? _lot
          : _smallest * math.min(1, h * 8) + h * tallest;
      final isLit = lit.contains(i);
      paint.color = isLit
          ? buildingLit
          : i > today
          ? building.withValues(alpha: 0.55)
          : building;
      final top = size.height - math.max(_lot, height);
      canvas.drawRect(
        Rect.fromLTRB(x, top, x + slot - (i > today ? 0 : 1.2), size.height),
        paint,
      );
      if (h == 0) continue;
      paint.color = isLit ? windowLit : window.withValues(alpha: 0.75);
      _paintWindows(canvas, x, top, size.height, slot, k, payments[i], paint);
    }
  }

  /// A window per payment, two to a floor, as many as fit.
  void _paintWindows(
    Canvas canvas,
    double x,
    double top,
    double bottom,
    double slot,
    double k,
    int count,
    Paint paint,
  ) {
    final w = 2.8 * k, h = 5.0 * k, gap = 1.4 * k, floor = 9.0 * k;
    final left = x + (slot - 1.2 - 2 * w - gap) / 2;
    for (var n = 0; n < count; n++) {
      final y = top + 7 * k + (n ~/ 2) * floor;
      if (y + h > bottom - 3) return;
      canvas.drawRect(
        Rect.fromLTWH(left + (n % 2) * (w + gap), y, w, h),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SkylinePainter old) => true;
}
