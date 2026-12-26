import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/analytics.dart';
import '../../core/theme/theme.dart';
import '../../widgets/pressable.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/toast.dart';
import 'share_bridge.dart';
import 'share_card.dart';

/// Shows a [ShareCard] exactly as others will see it, and sends it: straight
/// to WhatsApp, Instagram, X or Facebook when they're on the phone, to any
/// other app through the system's share sheet, or to the phone's pictures.
///
/// Amounts are off every time it opens.
class ShareScreen extends StatefulWidget {
  /// Creates the screen for [card].
  const ShareScreen({
    super.key,
    required this.card,
    required this.title,
    this.bridge = const ShareBridge(),
  });

  /// What to share.
  final ShareCard card;

  /// Title of the page.
  final String title;

  /// The phone's side; replaced in tests.
  final ShareBridge bridge;

  /// Opens the screen on top of [context]'s page.
  static Future<void> open(
    BuildContext context, {
    required ShareCard card,
    required String title,
  }) => Navigator.of(context).push(
    CupertinoPageRoute<void>(
      builder: (_) => ShareScreen(card: card, title: title),
    ),
  );

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _button = GlobalKey();
  List<ShareTarget> _targets = const [];
  bool _canSave = false;
  bool _amounts = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final options = await widget.bridge.options();
    if (!mounted) return;
    setState(() {
      _targets = options.targets;
      _canSave = options.canSave;
    });
  }

  /// Makes the picture and hands it to [use], one at a time.
  Future<void> _withPicture(Future<void> Function(Uint8List png) use) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await use(await widget.card.toPng(amounts: _amounts));
      Analytics.log(AnalyticsEvent.cardShared, label: widget.card.kind);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send(ShareTarget target) => _withPicture((png) async {
    if (target.dropsText) {
      await Clipboard.setData(ClipboardData(text: widget.card.caption));
    }
    final sent = await widget.bridge.send(
      target,
      png: png,
      name: widget.card.fileName,
      text: widget.card.caption,
    );
    if (!sent) await _sheet(png);
  });

  Future<void> _save() => _withPicture((png) async {
    final saved = await widget.bridge.save(
      png: png,
      name: widget.card.fileName,
    );
    if (!mounted) return;
    showToast(
      context,
      saved ? 'Saved to your pictures' : 'Couldn’t save it. Try Share instead.',
      icon: saved
          ? CupertinoIcons.checkmark_circle_fill
          : CupertinoIcons.exclamationmark_circle_fill,
    );
  });

  Future<void> _sheet(Uint8List png) async {
    final box = _button.currentContext?.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${widget.card.fileName}.png');
    await file.writeAsBytes(png, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: widget.card.caption,
        sharePositionOrigin: origin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copied = [
      for (final t in _targets)
        if (t.dropsText) t.label,
    ];
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(widget.title)),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => ListView(
                  padding: const EdgeInsets.symmetric(
                    vertical: SavvoSpacing.md,
                  ),
                  children: [
                    Center(
                      child: SizedBox(
                        height: (box.maxHeight * 0.66).clamp(280, 640),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: ShareCardView(
                            widget.card,
                            key: ValueKey(_amounts),
                            amounts: _amounts,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SavvoSpacing.md),
                    if (widget.card.hasAmounts) ...[
                      const Rule(indent: SavvoSpacing.lg),
                      MergeSemantics(
                        child: CupertinoListTile(
                          title: const Text('Show amounts'),
                          trailing: CupertinoSwitch(
                            value: _amounts,
                            activeTrackColor: SavvoColors.deepMint,
                            onChanged: (on) => setState(() => _amounts = on),
                          ),
                          onTap: () => setState(() => _amounts = !_amounts),
                        ),
                      ),
                    ],
                    if (_targets.isNotEmpty || _canSave) ...[
                      const Rule(indent: SavvoSpacing.lg),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(
                          SavvoSpacing.sm,
                          SavvoSpacing.sm,
                          SavvoSpacing.sm,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final t in _targets)
                              _Destination(
                                label: t.label,
                                onTap: () => _send(t),
                                child: Image.memory(
                                  t.icon,
                                  width: _Destination.icon,
                                  height: _Destination.icon,
                                  gaplessPlayback: true,
                                ),
                              ),
                            if (_canSave)
                              _Destination(
                                label: 'Save image',
                                onTap: _save,
                                child: const _SaveIcon(),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (copied.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          SavvoSpacing.lg,
                          SavvoSpacing.xs,
                          SavvoSpacing.lg,
                          0,
                        ),
                        child: Text(
                          '${copied.join(' and ')} '
                          '${copied.length == 1 ? 'leaves' : 'leave'} the text '
                          'out, so it’s copied for you to paste.',
                          style: SavvoText.caption.resolve(context),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.lg,
                SavvoSpacing.sm,
              ),
              child: SavvoButton(
                key: _button,
                label: 'Share',
                icon: CupertinoIcons.share,
                loading: _busy,
                onPressed: () => _withPicture(_sheet),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An app, or the phone's pictures, to send the card to.
class _Destination extends StatelessWidget {
  const _Destination({
    required this.label,
    required this.onTap,
    required this.child,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;

  static const double icon = 48;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      onTap: onTap,
      child: SizedBox(
        width: math.max(76, MediaQuery.textScalerOf(context).scale(76)),
        child: Column(
          children: [
            child,
            const SizedBox(height: SavvoSpacing.xxs + 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: SavvoText.caption
                  .copyWith(color: SavvoColors.ink)
                  .resolve(context),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SaveIcon extends StatelessWidget {
  const _SaveIcon();

  @override
  Widget build(BuildContext context) => Container(
    width: _Destination.icon,
    height: _Destination.icon,
    decoration: BoxDecoration(
      color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
      shape: BoxShape.circle,
    ),
    child: Icon(
      CupertinoIcons.arrow_down_to_line,
      size: 22,
      color: CupertinoDynamicColor.resolve(SavvoColors.deepMint, context),
    ),
  );
}
