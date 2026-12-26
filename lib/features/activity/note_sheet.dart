import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/savvo_sheet.dart';

/// Edits a payment's note, starting from [current]. Null when it's closed
/// without saving; saving an empty note removes it.
Future<String?> showNoteSheet(BuildContext context, String current) =>
    showCupertinoModalPopup<String>(
      context: context,
      builder: (_) => _NoteSheet(current: current),
    );

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.current});

  final String current;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _controller = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) => SavvoSheet(
    title: 'Note',
    actions: [SavvoButton(label: 'Save', onPressed: _save)],
    child: CupertinoTextField(
      controller: _controller,
      autofocus: true,
      decoration: savvoFieldDecoration,
      padding: const EdgeInsets.all(SavvoSpacing.md),
      placeholder: 'What was it for?',
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      minLines: 1,
      maxLines: 4,
      onSubmitted: (_) => _save(),
    ),
  );
}
