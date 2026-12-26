import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/theme/theme.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/features/home/nudge_picture.dart';
import 'package:savvo/features/home/widgets/nudge_scene.dart';

void main() {
  const huge = 99999999900;
  final pictures = <NudgePicture>[
    for (final (a, b) in const [(0, 0), (0, 5), (5, 0), (1, huge), (huge, 1)])
      ShopsPicture(
        category: Category.food,
        before: a,
        after: b,
        beforeLabel: 'By 30 Nov ₹99,99,99,999',
        afterLabel: 'Now ₹99,99,99,999',
      ),
    for (final v in const [0, 1, huge]) ...[
      TowersPicture(
        values: [v, 0, huge, 0, 0, 0, v],
        labels: const ['M', 'T', 'W', 'T', 'F', 'S', '₹99,99,99,999'],
        lit: const {0, 1, 6},
      ),
      TowersPicture(
        values: List.filled(7, 0),
        labels: List.filled(7, ''),
        lit: const {6},
      ),
      LimitPicture(
        value: v,
        limit: 1,
        limitLabel: 'Budget ₹1',
        valueLabel: 'Spent',
      ),
      LimitPicture(
        value: v,
        limit: huge,
        projected: v * 2,
        limitLabel: 'Budget ₹99,99,99,999',
        valueLabel: 'Spent',
      ),
    ],
    for (final s in const [-1.0, 0.0, 0.01, 1.0, 3.0])
      TankPicture(share: s, label: '$s'),
    for (final s in const [0, 1, 100, 140])
      WindowsPicture(share: s, label: '$s%', category: Category.fuel),
    for (final scene in CountScene.values)
      for (final n in const [1, 2, 7, 16, 45, 400])
        CountPicture(scene, count: n, label: '$n'),
    const HoardingsPicture(['Netflix', '  @ 12 Fit', '', 'जियो', 'Jio', 'Z']),
    const HoardingsPicture(['Netflix', 'Spotify']),
  ];

  testWidgets('every picture draws, from nothing to far too much', (
    tester,
  ) async {
    for (final picture in pictures) {
      for (final t in const [0.0, 0.3, 0.7, 1.0]) {
        await tester.pumpWidget(
          CustomPaint(
            size: const Size(318, 176),
            painter: NudgeScenePainter(
              picture: picture,
              colors: SavvoScene.mint.$1,
              t: t,
              label: const TextStyle(),
              display: const TextStyle(),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: '$picture at $t');
      }
    }
  });
}
