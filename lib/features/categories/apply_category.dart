import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../data/app_scope.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../widgets/toast.dart';

/// Sets [t]'s category because the user chose it: Savvo learns it for this
/// payee and moves the payee's other uncategorised payments too, saying so
/// in a toast.
Future<void> applyCategory(
  BuildContext context,
  Transaction t,
  Category category,
) async {
  final store = AppScope.read(context);
  final toastContext = Navigator.of(context, rootNavigator: true).context;
  HapticFeedback.selectionClick();
  final moved = await store.setCategory(t.id, category);
  if (moved > 0 && toastContext.mounted) {
    showToast(
      toastContext,
      'Also moved $moved other ${t.payee} payment${moved == 1 ? '' : 's'} '
      'to ${category.label}',
      icon: CupertinoIcons.sparkles,
    );
  }
}
