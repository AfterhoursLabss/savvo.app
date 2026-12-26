import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../widgets/flat_pen.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';

/// A picture made to be posted: a recap, or something Savvo noticed.
///
/// What people see before sharing is exactly what gets shared, so everything
/// on it is drawn by [paint] and nothing is added later. It looks the same on
/// every phone, whatever its theme and text size.
abstract class ShareCard {
  /// Creates the card.
  const ShareCard();

  /// The picture's own size; it's exported three times as large, the shape
  /// of a story (1080 × 1920).
  static const size = Size(360, 640);

  /// Where the drawing ends and the footer with the Play Store link starts.
  static const floor = 544.0;

  /// File name without extension, e.g. "savvo-week-51-2026".
  String get fileName;

  /// "week", "month", "year" or "noticed": all that usage stats are told.
  String get kind;

  /// Whether there are amounts it could show. They're hidden until asked for.
  bool get hasAmounts;

  /// What to say with it. Never has amounts in it.
  String get message;

  /// What's on it, for screen readers.
  String describe({required bool amounts});

  /// Draws the card without its footer, [size] large.
  void paint(FlatPen pen, {required bool amounts});

  /// The text sent along with the picture: [message] and where to get Savvo.
  String get caption =>
      '$message\n\nMade with Savvo, the expense tracker that fills itself in.\n'
      'Download: ${AppStrings.playUrl}';

  /// Draws all of it, footer included.
  void paintAll(FlatPen pen, {required bool amounts}) {
    pen.canvas
      ..save()
      ..clipRect(Offset.zero & size);
    paint(pen, amounts: amounts);
    CardFooter.paint(pen, footer);
    pen.canvas.restore();
  }

  /// Colours of the footer.
  CardFooterColors get footer;

  /// The finished picture as a PNG, 1080 × 1920.
  Future<Uint8List> toPng({required bool amounts}) async {
    const scale = 3.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    paintAll(FlatPen(canvas), amounts: amounts);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * scale).round(),
      (size.height * scale).round(),
    );
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}

/// Shows a [ShareCard] as large as it's allowed to be.
class ShareCardView extends StatelessWidget {
  /// Creates the view of [card].
  const ShareCardView(this.card, {super.key, this.amounts = false});

  /// The card.
  final ShareCard card;

  /// Whether amounts are on it.
  final bool amounts;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: card.describe(amounts: amounts),
      child: AspectRatio(
        aspectRatio: ShareCard.size.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SavvoRadius.card),
          child: RepaintBoundary(
            child: CustomPaint(painter: _CardPainter(card, amounts)),
          ),
        ),
      ),
    );
  }
}

class _CardPainter extends CustomPainter {
  const _CardPainter(this.card, this.amounts);

  final ShareCard card;
  final bool amounts;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / ShareCard.size.width);
    card.paintAll(FlatPen(canvas), amounts: amounts);
  }

  @override
  bool shouldRepaint(_CardPainter old) =>
      old.card != card || old.amounts != amounts;
}

/// Colours of a [CardFooter].
typedef CardFooterColors = ({Color background, Color accent});

/// The strip at the bottom of every shared card: the logo, where to get
/// Savvo, and a code that opens it on Google Play.
abstract final class CardFooter {
  static const _text = Color(0xFFFFFFFF);

  /// Draws it from [ShareCard.floor] down.
  static void paint(FlatPen p, CardFooterColors c) {
    const y = ShareCard.floor + 12;
    p.rect(0, ShareCard.floor, 360, 96, c.background);
    p.canvas
      ..save()
      ..translate(22, y + 2);
    const SavvoMarkPainter(
      top: Color(0xFFA8E6CF),
      bottom: Color(0xFF4FB594),
    ).paint(p.canvas, const Size.square(30));
    p.canvas.restore();
    p.text('savvo', 58, y + 25, 25, _text, display: true);
    p.rect(128, y + 7, 1.2, 19, c.accent);
    const bold = FontWeight.w600;
    final words = SavvoWordmark.descriptor.split(' ');
    p.text('${words[0]} ${words[1]}', 135, y + 15, 8.4, c.accent, weight: bold);
    p.text(words[2], 135, y + 25, 8.4, c.accent, weight: bold);
    p.text(
      'Get it on Google Play',
      22,
      y + 50,
      11.5,
      _text,
      weight: FontWeight.w700,
    );
    p.text(
      AppStrings.playUrl.replaceFirst('https://', ''),
      22,
      y + 63,
      7.6,
      _text.withValues(alpha: 0.8),
      max: 240,
    );
    _paintCode(p, 270, y, 68);
  }

  static void _paintCode(FlatPen p, double x, double y, double size) {
    p.rrect(x, y, size, size, 5, _text);
    const margin = 4.0;
    final k = (size - 2 * margin) / _code.length;
    final path = Path();
    for (final (row, line) in _code.indexed) {
      for (var i = 0; i < line.length; i++) {
        if (line[i] == '0') continue;
        // A hair over, so neighbouring squares meet.
        path.addRect(
          Rect.fromLTWH(
            x + margin + i * k,
            y + margin + row * k,
            k + 0.03,
            k + 0.03,
          ),
        );
      }
    }
    p.canvas.drawPath(path, p.fill(const Color(0xFF10201A)));
  }

  /// The QR code of [AppStrings.playUrl], one digit per square. It never
  /// changes, so it's kept rather than worked out on the phone. If the link
  /// changes, this has to be made again.
  static const _code = [
    '1111111001111010001011101100101111111',
    '1000001000010111011100000111001000001',
    '1011101010011110100111101011101011101',
    '1011101011111111011110100110001011101',
    '1011101010001001001110110100101011101',
    '1000001010011110101000100011101000001',
    '1111111010101010101010101010101111111',
    '0000000010100010100000010000100000000',
    '1011111001111110001011111100001111100',
    '1001110011000001110001000000110100010',
    '0001111101101110010011111111101111011',
    '0011010000000010100001010011001111001',
    '1111111011111000110010111111011110111',
    '0100110110110110111111011100100100000',
    '1001111100111011010001000111100111011',
    '1111100111000111111001100000101110011',
    '0011111111110000100001011111011010100',
    '1010000000110011001010101110110100110',
    '1111011101110001100100100011010010011',
    '1110110111011001001111110001001110001',
    '1010101111110111010110111110011011100',
    '1111110111011110101110110000100001000',
    '0001011001110011101010100101011111011',
    '1101110101100001000000010010100110010',
    '0111111110000000001011111110011010110',
    '1101010010100101100001010000100001000',
    '1010111011100110000010001011101100111',
    '1011010110110000100001010010011110011',
    '1001001011111100010000101101111111101',
    '0000000010000100110111010001100011010',
    '1111111000000011110011000000101010101',
    '1000001010111001011111111011100011010',
    '1011101011110111100101000111111110101',
    '1011101011000101001011110110011010101',
    '1011101010011011100101101111110000111',
    '1000001000001011001111110000100010001',
    '1111111010100111010100001110011011111',
  ];
}
