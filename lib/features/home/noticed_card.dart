import 'package:flutter/cupertino.dart';

import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../widgets/flat_pen.dart';
import '../share/share_card.dart';
import 'nudges.dart';
import 'widgets/nudge_scene.dart';

/// Colours of each kind of message, on Home and on a shared card.
extension NudgeKindPalette on NudgeKind {
  /// Light and dark.
  (SavvoScene, SavvoScene) get palette => switch (this) {
    NudgeKind.headsUp => SavvoScene.peach,
    NudgeKind.win => SavvoScene.mint,
    NudgeKind.tip => SavvoScene.butter,
    NudgeKind.fun => SavvoScene.lavender,
  };
}

/// Something Savvo noticed as a picture to post: the user's own words for it
/// over the same drawing. Never has amounts, so there's nothing to turn on.
class NoticedCard extends ShareCard {
  /// Creates the card of [nudge], noticed in [month].
  const NoticedCard(this.nudge, {required this.month});

  /// The message.
  final Nudge nudge;

  /// Any moment in the month it's about.
  final DateTime month;

  // The same for everyone, whatever theme the phone is in.
  SavvoScene get _colors => nudge.kind.palette.$1;

  @override
  String get fileName => 'savvo-noticed-${nudge.id}';

  @override
  String get kind => 'noticed';

  @override
  bool get hasAmounts => false;

  @override
  String get message => '${nudge.share}.';

  @override
  String describe({required bool amounts}) => message;

  @override
  CardFooterColors get footer =>
      (background: _colors.deep, accent: const Color(0xFFFFE9A0));

  @override
  void paint(FlatPen pen, {required bool amounts}) {
    final c = _colors;
    pen
      ..rect(0, 0, 360, 640, c.background)
      ..text(
        'Savvo noticed, ${formatMonth(month)} ${month.year}',
        28,
        58,
        13,
        c.inkSecondary,
        weight: FontWeight.w600,
      )
      ..paragraph(
        nudge.share,
        28,
        78,
        304,
        50,
        c.ink,
        display: true,
        leading: 1.12,
        lines: 4,
      );
    // The drawing as wide as the card, its street running into the footer.
    const height = 360 / NudgeScenePainter.aspectRatio;
    pen.canvas
      ..save()
      ..translate(0, ShareCard.floor - height);
    NudgeScenePainter(
      picture: nudge.picture.forSharing(),
      colors: c,
      t: 1,
      label: const TextStyle(
        fontFamily: savvoFontFamily,
        fontWeight: FontWeight.w600,
        height: 1,
      ),
      display: const TextStyle(fontFamily: savvoDisplayFamily, height: 1),
    ).paint(pen.canvas, const Size(360, height));
    pen.canvas.restore();
  }

  @override
  bool operator ==(Object other) =>
      other is NoticedCard && identical(other.nudge, nudge);

  @override
  int get hashCode => identityHashCode(nudge);
}
