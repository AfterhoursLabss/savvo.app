import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:savvo/features/share/share_card.dart';
import 'package:savvo/widgets/flat_pen.dart';

/// A pen that remembers the words it wrote.
class RecordingPen extends FlatPen {
  /// Creates the pen, drawing on nothing.
  RecordingPen() : super(Canvas(ui.PictureRecorder()));

  /// Every text, in the order it was drawn.
  final words = <String>[];

  /// Everything written on [card].
  static List<String> read(ShareCard card, {bool amounts = false}) {
    final pen = RecordingPen();
    card.paintAll(pen, amounts: amounts);
    return pen.words;
  }

  @override
  double text(
    String text,
    double x,
    double y,
    double size,
    Color color, {
    double align = 0,
    bool display = false,
    FontWeight weight = FontWeight.w500,
    double spacing = 0,
    double max = double.infinity,
  }) {
    words.add(text);
    return super.text(
      text,
      x,
      y,
      size,
      color,
      align: align,
      display: display,
      weight: weight,
      spacing: spacing,
      max: max,
    );
  }

  @override
  double paragraph(
    String text,
    double x,
    double y,
    double width,
    double size,
    Color color, {
    bool display = false,
    FontWeight weight = FontWeight.w500,
    double leading = 1.3,
    int lines = 3,
    TextAlign align = TextAlign.left,
  }) {
    words.add(text);
    return super.paragraph(
      text,
      x,
      y,
      width,
      size,
      color,
      display: display,
      weight: weight,
      leading: leading,
      lines: lines,
      align: align,
    );
  }
}
