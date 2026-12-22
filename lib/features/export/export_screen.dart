import '../../core/analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../widgets/animated_rupees.dart';
import '../../widgets/pressable.dart';
import '../../widgets/toast.dart';
import 'export_report.dart';
import 'export_service.dart';
import '../../widgets/savvo_button.dart';

/// Opens the export screen on the current tab's stack.
void openExportScreen(BuildContext context) {
  Navigator.of(context).push(
    CupertinoPageRoute<void>(
      title: 'Export',
      builder: (_) => const ExportScreen(),
    ),
  );
}

/// Pick a period (24 hours to 1 year) and a format (Excel or PDF), see what
/// will be included, then export and share. The file is built on the device
/// from the payments stored there.
class ExportScreen extends StatefulWidget {
  /// Creates the screen.
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  ExportRange _range = ExportRange.month;

  /// Dates for [ExportRange.custom]; picked the first time it is chosen.
  (DateTime, DateTime)? _custom;

  Future<void> _pickCustom() async {
    final now = AppScope.read(context).now;
    final cycle = SettingsScope.read(context).cycle;
    final picked = await showDateRangeSheet(
      context,
      initial: _custom ?? (cycle.startOf(now), now),
      max: now,
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _custom = picked;
      _range = ExportRange.custom;
    });
  }

  ExportFormat _format = ExportFormat.excel;
  bool _busy = false;
  final _buttonKey = GlobalKey();

  Future<void> _export(ExportReport report) async {
    if (_busy || report.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final box = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      final file = await writeExport(report, _format);
      if (!mounted) return;
      await shareExport(file, _format, origin: origin);
      Analytics.log(AnalyticsEvent.exportDone, label: _format.name);
    } on Object catch (e) {
      if (mounted) {
        showToast(
          context,
          "Couldn't create the report. Please try again.",
          icon: CupertinoIcons.exclamationmark_circle_fill,
        );
      }
      debugPrint('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final cycle = SettingsScope.of(context).cycle;
    ExportReport reportFor(ExportRange r) => ExportReport.build(
      all: store.transactions,
      range: r,
      now: store.now,
      cycle: cycle,
      custom: _custom,
    );
    final report = reportFor(_range);

    return CupertinoPageScaffold(
      backgroundColor: SavvoColors.groupedBackground,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Export'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: SavvoSpacing.md),
                children: [
                  CupertinoListSection.insetGrouped(
                    header: const Text('Period'),
                    children: [
                      for (final r in ExportRange.values)
                        if (r != ExportRange.custom)
                          _RangeTile(
                            title: r.labelFor(cycle),
                            selected: r == _range,
                            report: reportFor(r),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _range = r);
                            },
                          ),
                      _RangeTile(
                        title: _custom == null
                            ? 'Custom dates'
                            : 'Custom · ${_rangeText(_custom!)}',
                        selected: _range == ExportRange.custom,
                        report: _custom == null
                            ? null
                            : reportFor(ExportRange.custom),
                        hint: 'Pick any two dates, like salary to salary',
                        onTap: _pickCustom,
                      ),
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('Format'),
                    hasLeading: false,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(SavvoSpacing.md),
                        child: Row(
                          children: [
                            for (final (i, f)
                                in ExportFormat.values.indexed) ...[
                              if (i > 0) const SizedBox(width: SavvoSpacing.sm),
                              Expanded(
                                child: _FormatCard(
                                  format: f,
                                  selected: f == _format,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _format = f);
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SavvoSpacing.lg,
                      SavvoSpacing.md,
                      SavvoSpacing.lg,
                      0,
                    ),
                    child: _Preview(report: report, format: _format),
                  ),
                ],
              ),
            ),
            // Pinned above the tab bar so the main action is always visible.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.lg,
                SavvoSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SavvoButton(
                    key: _buttonKey,
                    icon: report.isEmpty
                        ? null
                        : CupertinoIcons.square_arrow_up,
                    label: report.isEmpty
                        ? 'Nothing to export'
                        : 'Export ${_format.label} & share',
                    loading: _busy,
                    onPressed: report.isEmpty ? null : () => _export(report),
                  ),
                  const SizedBox(height: SavvoSpacing.xs),
                  Text(
                    'Made on this phone. Nothing is uploaded; you choose '
                    'where to save or send it.',
                    textAlign: TextAlign.center,
                    style: SavvoText.caption.resolve(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A period row with a live count of what it would include.
class _RangeTile extends StatelessWidget {
  const _RangeTile({
    required this.title,
    required this.selected,
    required this.report,
    required this.onTap,
    this.hint,
  });

  final String title;
  final bool selected;
  final ExportReport? report;
  final VoidCallback onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final r = report;
    final n = r?.paymentCount ?? 0;
    return CupertinoListTile(
      onTap: onTap,
      title: Text(title),
      subtitle: Text(
        r == null
            ? hint ?? ''
            : n == 0
            ? 'No payments'
            : '$n payment${n == 1 ? '' : 's'} · ${formatRupees(r.spentPaise)}',
      ),
      trailing: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: Icon(CupertinoIcons.checkmark_alt, color: accent),
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.format,
    required this.selected,
    required this.onTap,
  });

  final ExportFormat format;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final track = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    final (icon, blurb, tile) = switch (format) {
      ExportFormat.excel => (
        CupertinoIcons.table,
        'Sheets you can sort, filter and sum',
        SavvoColors.mint,
      ),
      ExportFormat.pdf => (
        CupertinoIcons.doc_richtext,
        'A tidy report to read, print or send',
        SavvoColors.peach,
      ),
    };

    return Pressable(
      haptic: false,
      onTap: onTap,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${format.label}: $blurb',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(SavvoSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SavvoRadius.card),
            border: Border.all(
              color: selected ? accent : track,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tile,
                      borderRadius: BorderRadius.circular(SavvoRadius.sm),
                    ),
                    child: Icon(icon, size: 20, color: SavvoColors.onTile),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: accent,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SavvoSpacing.xs),
              Text(
                format.label,
                style: SavvoText.body
                    .copyWith(fontWeight: FontWeight.w700)
                    .resolve(context),
              ),
              const SizedBox(height: 2),
              Text(blurb, style: SavvoText.caption.resolve(context)),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the file will contain, updating as the choices change.
class _Preview extends StatelessWidget {
  const _Preview({required this.report, required this.format});

  final ExportReport report;
  final ExportFormat format;

  @override
  Widget build(BuildContext context) {
    final sheets = format == ExportFormat.excel
        ? 'Summary · Transactions · ${report.groupsByMonth ? 'By month' : 'By day'}'
        : 'Summary · Categories · ${report.groupsByMonth ? 'Months' : 'Days'} · All payments';
    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total spent', style: SavvoText.caption.resolve(context)),
          AnimatedRupees(
            paise: report.spentPaise,
            duration: const Duration(milliseconds: 450),
            style: SavvoText.amountHero.copyWith(fontSize: 34).resolve(context),
          ),
          const SizedBox(height: SavvoSpacing.xs),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Column(
              key: ValueKey('${report.range}-$format'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${report.paymentCount} payments · ${report.categories.length} categories',
                  style: SavvoText.secondary.resolve(context),
                ),
                const SizedBox(height: SavvoSpacing.xxs),
                Text(sheets, style: SavvoText.caption.resolve(context)),
                Text(
                  '${report.fileStem}${format.extension}',
                  style: SavvoText.caption
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      )
                      .resolve(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _rangeText((DateTime, DateTime) r) {
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String d(DateTime x) => '${x.day} ${m[x.month - 1]}';
  return '${d(r.$1)} – ${d(r.$2)}';
}

/// Bottom sheet with From and To date wheels; returns the picked pair, or
/// null if cancelled. Dates after [max] can't be picked.
Future<(DateTime, DateTime)?> showDateRangeSheet(
  BuildContext context, {
  required (DateTime, DateTime) initial,
  required DateTime max,
}) {
  var from = initial.$1;
  var to = initial.$2.isAfter(max) ? max : initial.$2;
  return showCupertinoModalPopup<(DateTime, DateTime)>(
    context: context,
    builder: (context) {
      Widget wheel(DateTime value, ValueChanged<DateTime> onChanged) =>
          SizedBox(
            height: 150,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              initialDateTime: value,
              maximumDate: max,
              minimumDate: DateTime(max.year - 5),
              onDateTimeChanged: onChanged,
            ),
          );
      return Container(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context, (from, to)),
                    child: const Text('Done'),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SavvoSpacing.lg,
                ),
                child: Text(
                  'From',
                  style: SavvoText.sectionHeader.resolve(context),
                ),
              ),
              wheel(from, (d) => from = d),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SavvoSpacing.lg,
                ),
                child: Text(
                  'To',
                  style: SavvoText.sectionHeader.resolve(context),
                ),
              ),
              wheel(to, (d) => to = d),
            ],
          ),
        ),
      );
    },
  );
}
