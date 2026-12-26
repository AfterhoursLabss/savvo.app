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
    final card = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: ShareCardView(
        widget.card,
        key: ValueKey(_amounts),
        amounts: _amounts,
      ),
    );
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(widget.title)),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final options = _options(context);
                  // On its side a phone is too low to show it all at once.
                  if (box.maxHeight < 380) {
                    return ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(SavvoSpacing.md),
                          child: Center(
                            child: SizedBox(height: 280, child: card),
                          ),
                        ),
                        ...options,
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SavvoSpacing.lg,
                            vertical: SavvoSpacing.md,
                          ),
                          child: Center(child: card),
                        ),
                      ),
                      ...options,
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.sm,
                SavvoSpacing.lg,
                SavvoSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SavvoButton(
                      key: _button,
                      label: 'Share',
                      icon: CupertinoIcons.share,
                      loading: _busy,
                      onPressed: () => _withPicture(_sheet),
                    ),
                  ),
                  if (_canSave) ...[
                    const SizedBox(width: SavvoSpacing.sm),
                    _SaveButton(onTap: _save),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What can be chosen under the card: amounts, and the apps on this phone.
  List<Widget> _options(BuildContext context) {
    final copied = [
      for (final t in _targets)
        if (t.dropsText) t.label,
    ];
    return [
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
      if (_targets.isNotEmpty) ...[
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
                _Destination(target: t, onTap: () => _send(t)),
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
            'For ${copied.join(' and ')}, paste the copied text.',
            textAlign: TextAlign.center,
            style: SavvoText.caption.resolve(context),
          ),
        ),
    ];
  }
}

/// An app to send the card to.
class _Destination extends StatelessWidget {
  const _Destination({required this.target, required this.onTap});

  final ShareTarget target;
  final VoidCallback onTap;

  static const double _icon = 48;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      onTap: onTap,
      child: SizedBox(
        width: math.max(76, MediaQuery.textScalerOf(context).scale(76)),
        child: Column(
          children: [
            Image.memory(
              target.icon,
              width: _icon,
              height: _icon,
              gaplessPlayback: true,
            ),
            const SizedBox(height: SavvoSpacing.xxs + 2),
            Text(
              target.label,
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

/// Saves the card to the phone's pictures; as tall as the Share button it
/// sits next to.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Save image',
    child: Pressable(
      onTap: onTap,
      child: Container(
        width: SavvoButton.height,
        height: SavvoButton.height,
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
          shape: BoxShape.circle,
        ),
        child: Icon(
          CupertinoIcons.arrow_down_to_line,
          size: 22,
          color: CupertinoDynamicColor.resolve(SavvoColors.deepMint, context),
        ),
      ),
    ),
  );
}
