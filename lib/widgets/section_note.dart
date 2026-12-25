import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// Small grey line under a list section, for its `footer`. Cupertino's own
/// footer text is as big and dark as the rows; this one stays quiet.
class SectionNote extends StatelessWidget {
  /// Creates the note.
  const SectionNote(this.text, {super.key});

  /// What to say; one or two short sentences.
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: SavvoText.caption.resolve(context));
}
