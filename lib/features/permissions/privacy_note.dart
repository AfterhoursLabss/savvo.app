import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';

/// The promise shown wherever Savvo asks for access: everything stays on the
/// phone, and anything can be turned off.
class PrivacyNote extends StatelessWidget {
  /// Creates the note.
  const PrivacyNote({super.key});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        CupertinoIcons.lock_shield,
        size: 22,
        color: CupertinoDynamicColor.resolve(SavvoColors.deepMint, context),
      ),
      const SizedBox(width: SavvoSpacing.sm),
      Expanded(
        child: Text(
          'Privacy first: your messages and payments are read and kept on this '
          'phone, never uploaded. Turn any of these off whenever you like.',
          style: SavvoText.caption.resolve(context),
        ),
      ),
    ],
  );
}
