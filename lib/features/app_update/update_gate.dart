import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/savvo_mark.dart';
import 'app_update_source.dart';

/// Makes sure people run the newest version: at launch, and whenever the
/// app comes back to the front, it opens Google Play's full-screen update
/// window if there is one to install.
///
/// Closing that window doesn't get around it: Savvo stays behind an
/// "Update Savvo" screen until it's updated. When Play itself can't update
/// or be reached, the app opens as usual, so nobody is locked out of their
/// payments.
class UpdateGate extends StatefulWidget {
  /// Wraps [child]. Without a [source] nothing is checked.
  const UpdateGate({super.key, required this.source, required this.child});

  /// Where updates come from.
  final AppUpdateSource? source;

  /// The app.
  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  /// A check or Play's window is running. Closing the window also resumes
  /// the app, which must not open it a second time.
  bool _busy = false;
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    final source = widget.source;
    if (source == null || _busy) return;
    _busy = true;
    final available = await source.isAvailable();
    _busy = false;
    if (!mounted) return;
    if (!available) {
      if (_blocked) setState(() => _blocked = false);
    } else if (!_blocked) {
      await _update();
    }
  }

  Future<void> _update() async {
    if (_busy) return;
    setState(() => _busy = true);
    final outcome = await widget.source!.update();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _blocked = outcome == AppUpdateOutcome.canceled;
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(excluding: _blocked, child: widget.child),
      if (_blocked)
        Positioned.fill(
          child: _UpdateScreen(loading: _busy, onUpdate: _update),
        ),
    ],
  );
}

class _UpdateScreen extends StatelessWidget {
  const _UpdateScreen({required this.loading, required this.onUpdate});

  final bool loading;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(SavvoSpacing.lg),
        child: Column(
          children: [
            const Spacer(),
            const SavvoLogo(size: 96),
            const SizedBox(height: SavvoSpacing.xl),
            Text(
              'Update Savvo to continue',
              textAlign: TextAlign.center,
              style: SavvoText.largeTitle.resolve(context),
            ),
            const SizedBox(height: SavvoSpacing.xs),
            Text(
              'A new version is ready, with fixes that keep your tracking '
              'accurate. Your payments stay on this phone.',
              textAlign: TextAlign.center,
              style: SavvoText.secondary.resolve(context),
            ),
            const Spacer(),
            SavvoButton(
              label: 'Update now',
              loading: loading,
              onPressed: onUpdate,
            ),
          ],
        ),
      ),
    ),
  );
}
