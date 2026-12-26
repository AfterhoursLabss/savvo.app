import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../widgets/toast.dart';
import 'home_widget_source.dart';

/// Settings row that puts Savvo's widget on the home screen. The phone shows
/// the widget and asks; where it can't, the row explains how to do it by
/// hand.
class HomeWidgetTile extends StatefulWidget {
  /// Creates the row.
  const HomeWidgetTile({super.key, this.source = const PlatformHomeWidget()});

  /// How the widget is added.
  final HomeWidgetSource source;

  /// How long the phone gets to ask. Some take the request and show nothing.
  static const patience = Duration(seconds: 2);

  @override
  State<HomeWidgetTile> createState() => _HomeWidgetTileState();
}

class _HomeWidgetTileState extends State<HomeWidgetTile>
    with WidgetsBindingObserver {
  HomeWidgetState _state = (canAdd: false, added: 0);

  /// Runs while waiting for the phone's question to appear.
  Timer? _silence;

  /// Set from asking until the answer was looked at.
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void dispose() {
    _silence?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      // The phone's question came up over Savvo.
      _silence?.cancel();
      return;
    }
    unawaited(_check());
  }

  /// Looks again, and says so when a widget the user asked for is there.
  Future<void> _check() async {
    final before = _state.added;
    final now = await widget.source.state();
    if (!mounted) return;
    setState(() => _state = now);
    if (_asked && now.added > before) {
      showToast(context, 'Added to your home screen');
    }
    _asked = false;
  }

  Future<void> _add() async {
    HapticFeedback.lightImpact();
    if (_state.canAdd) {
      _asked = true;
      // Started first: the question can come up before the call returns.
      _silence?.cancel();
      _silence = Timer(HomeWidgetTile.patience, _explain);
      if (await widget.source.add()) return;
      _silence?.cancel();
      _asked = false;
      if (!mounted) return;
    }
    await _explain();
  }

  Future<void> _explain() => showCupertinoDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Add it from your home screen'),
      content: const Text(
        'Press and hold an empty spot on your home screen, tap Widgets, then '
        'find Savvo.',
      ),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => CupertinoListTile(
    leading: const Icon(CupertinoIcons.plus_app),
    title: const Text('Home screen widget'),
    additionalInfo: Text(_state.added > 0 ? 'Added' : 'Add'),
    trailing: const CupertinoListTileChevron(),
    onTap: _add,
  );
}
