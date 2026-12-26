import '../../core/analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../widgets/category_choice_tile.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/pressable.dart';
import '../../widgets/toast.dart';
import 'quick_add_parser.dart';
import '../../widgets/savvo_button.dart';

/// Opens the Quick add bottom sheet over the current screen, optionally
/// filled in from [prefill] (a "Missing amount" or "Did you pay?" card) or
/// with [category] already picked (the home screen widget). It takes the place
/// of one that is still open, so widget taps don't pile up.
Future<void> showQuickAddSheet(
  BuildContext context, {
  QuickAddPrefill? prefill,
  Category? category,
}) {
  const route = RouteSettings(name: 'quick-add');
  Navigator.of(
    context,
    rootNavigator: true,
  ).popUntil((r) => r.settings.name != route.name);
  return showCupertinoModalPopup<void>(
    context: context,
    routeSettings: route,
    builder: (_) => QuickAddSheet(prefill: prefill, category: category),
  );
}

/// What Quick add starts with when opened for money that left a bank
/// account without a message, or for a payment app visit with nothing
/// logged.
class QuickAddPrefill {
  /// Creates a prefill.
  const QuickAddPrefill({
    this.amountPaise,
    required this.date,
    required this.hint,
    this.bank,
    this.account,
    this.app,
  });

  /// Amount to start with, or null to type it.
  final int? amountPaise;

  /// When it happened.
  final DateTime date;

  /// Line shown under the title ("Left HDFC Bank XX1234 since yesterday").
  final String hint;

  /// Bank the money left, saved on the payment.
  final String? bank;

  /// Account digits, saved on the payment (closes the card).
  final String? account;

  /// Payment app it was paid with ("Google Pay"), saved on the payment.
  final String? app;
}

/// Bottom sheet with one field: type "200 petrol" and the app fills in the
/// amount, payee and category. Suggestion chips fill the field in one tap,
/// and the category row lets you override the guess.
///
/// Saving adds a manual debit dated now, closes the sheet with a haptic and
/// shows an "Added" toast with Undo.
class QuickAddSheet extends StatefulWidget {
  /// Creates the sheet.
  const QuickAddSheet({super.key, this.prefill, this.category});

  /// Starting amount, date and account, or null for a blank sheet.
  final QuickAddPrefill? prefill;

  /// Category picked up front (from the home screen widget), or null to
  /// guess from the words typed.
  final Category? category;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _controller = TextEditingController();
  QuickAddDraft _draft = parseQuickAdd('');

  /// Category the user picked by hand; overrides the guess while set.
  Category? _pickedCategory;

  /// Paid (default) or Received.
  Direction _direction = Direction.debit;

  /// When it happened; null means now.
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    _pickedCategory = widget.category;
    final p = widget.prefill;
    if (p == null) return;
    _date = p.date;
    final paise = p.amountPaise;
    if (paise == null) return;
    final text =
        '${paise % 100 == 0 ? paise ~/ 100 : (paise / 100).toStringAsFixed(2)} ';
    _controller
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    _draft = parseQuickAdd(text);
  }

  Future<void> _pickDate() async {
    final now = AppScope.read(context).now;
    var picked = _date ?? now;
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => Container(
        height: 320,
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Done'),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  initialDateTime: picked.isAfter(now) ? now : picked,
                  maximumDate: now,
                  minimumDate: DateTime(now.year - 5),
                  onDateTimeChanged: (d) => picked = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      HapticFeedback.selectionClick();
      setState(() => _date = picked);
    }
  }

  void _setDay(int daysAgo) {
    HapticFeedback.selectionClick();
    final now = AppScope.read(context).now;
    setState(() {
      _date = daysAgo == 0
          ? null
          : DateTime(
              now.year,
              now.month,
              now.day - daysAgo,
              now.hour,
              now.minute,
            );
    });
  }

  Category get _category =>
      _pickedCategory ??
      (_direction == Direction.credit && _draft.category == Category.other
          ? Category.income
          : _draft.category);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _suggestions = [
    '20 chai',
    '50 auto',
    '200 petrol',
    '600 milk',
    '150 lunch',
  ];

  void _onChanged(String value) {
    setState(() => _draft = parseQuickAdd(value));
  }

  void _useSuggestion(String text) {
    HapticFeedback.selectionClick();
    _controller
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    setState(() {
      _pickedCategory = null;
      _draft = parseQuickAdd(text);
    });
  }

  Future<void> _save() async {
    if (!_draft.isValid) return;
    final store = AppScope.read(context);
    final navigator = Navigator.of(context);
    final toastContext = navigator.context;
    final saved = await store.addManual(
      amountPaise: _draft.amountPaise!,
      payee: _draft.payee,
      category: _category,
      direction: _direction,
      date: _date,
      bank: widget.prefill?.bank,
      account: widget.prefill?.account,
      app: widget.prefill?.app,
    );
    navigator.pop();
    Analytics.log(AnalyticsEvent.quickAdd);
    HapticFeedback.mediumImpact();
    if (toastContext.mounted) {
      showToast(
        toastContext,
        saved.isDebit
            ? 'Added ${formatRupees(saved.amountPaise)} · ${saved.payee}'
            : 'Added +${formatRupees(saved.amountPaise)} received · '
                  '${saved.payee}',
        actionLabel: 'Undo',
        onAction: () => store.delete(saved.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final background = CupertinoDynamicColor.resolve(
      SavvoColors.background,
      context,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        SavvoSpacing.lg,
        SavvoSpacing.xs,
        SavvoSpacing.lg,
        SavvoSpacing.lg + bottomInset,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Grabber(),
            const SizedBox(height: SavvoSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Quick add',
                    style: SavvoText.title.resolve(context),
                  ),
                ),
                CupertinoSlidingSegmentedControl<Direction>(
                  backgroundColor: SavvoColors.card,
                  thumbColor: SavvoColors.thumb,
                  groupValue: _direction,
                  onValueChanged: (d) {
                    if (d == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _direction = d);
                  },
                  children: const {
                    Direction.debit: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: SavvoSpacing.xs,
                      ),
                      child: Text('Paid'),
                    ),
                    Direction.credit: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: SavvoSpacing.xs,
                      ),
                      child: Text('Received'),
                    ),
                  },
                ),
              ],
            ),
            if (widget.prefill != null) ...[
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                widget.prefill!.hint,
                style: SavvoText.caption.resolve(context),
              ),
            ],
            const SizedBox(height: SavvoSpacing.md),
            CupertinoTextField(
              controller: _controller,
              autofocus: true,
              placeholder: _direction == Direction.debit
                  ? 'e.g. 200 petrol'
                  : 'e.g. 30000 salary',
              style: SavvoText.title.resolve(context),
              padding: const EdgeInsets.all(SavvoSpacing.md),
              decoration: savvoFieldDecoration,
              textInputAction: TextInputAction.done,
              onChanged: _onChanged,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: SavvoSpacing.md),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _controller.text.isEmpty
                  ? _Suggestions(
                      key: const ValueKey('suggest'),
                      items: _suggestions,
                      onTap: _useSuggestion,
                    )
                  : _Preview(
                      key: const ValueKey('preview'),
                      draft: _draft,
                      category: _category,
                      incoming: _direction == Direction.credit,
                      when: _date,
                    ),
            ),
            const SizedBox(height: SavvoSpacing.md),
            _CategoryRow(
              selected: _category,
              onTap: (c) {
                HapticFeedback.selectionClick();
                setState(() => _pickedCategory = c);
              },
            ),
            const SizedBox(height: SavvoSpacing.sm),
            _DateRow(
              date: _date,
              now: AppScope.of(context).now,
              onDay: _setDay,
              onPick: _pickDate,
            ),
            const SizedBox(height: SavvoSpacing.lg),
            SavvoButton(
              label: _draft.isValid ? 'Save' : 'Add an amount to save',
              onPressed: _draft.isValid ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Live preview of what will be saved. The amount pops slightly each time
/// it changes.
class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    required this.draft,
    required this.category,
    required this.incoming,
    this.when,
  });

  /// True when the money was received: the amount shows as "+₹…".
  final bool incoming;

  /// Chosen date, or null for now.
  final DateTime? when;

  final QuickAddDraft draft;
  final Category category;

  @override
  Widget build(BuildContext context) {
    if (!draft.isValid) {
      return SizedBox(
        height: 48,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Add an amount, like "250 swiggy".',
            style: SavvoText.secondary.resolve(context),
          ),
        ),
      );
    }
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: CategoryTile(key: ValueKey(category), category: category),
          ),
          const SizedBox(width: SavvoSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(draft.payee, style: SavvoText.body.resolve(context)),
                Text(
                  when == null
                      ? '${category.label} · today'
                      : '${category.label} · ${formatDayLabel(when!, AppScope.of(context).now).toLowerCase()}',
                  style: SavvoText.caption.resolve(context),
                ),
              ],
            ),
          ),
          TweenAnimationBuilder<double>(
            key: ValueKey(draft.amountPaise),
            tween: Tween(begin: 1.15, end: 1),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (context, s, child) =>
                Transform.scale(scale: s, child: child),
            child: Text(
              '${incoming ? '+' : ''}${formatRupees(draft.amountPaise!)}',
              style: SavvoText.title.resolve(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// One-tap starters shown while the field is empty.
class _Suggestions extends StatelessWidget {
  const _Suggestions({super.key, required this.items, required this.onTap});

  final List<String> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final fill = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(right: SavvoSpacing.xs),
              child: Center(
                child: Pressable(
                  haptic: false,
                  onTap: () => onTap(item),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(
                      horizontal: SavvoSpacing.sm,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(SavvoRadius.pill),
                    ),
                    child: Text(
                      item,
                      style: SavvoText.secondary
                          .copyWith(color: SavvoColors.ink)
                          .resolve(context),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontal row of category tiles (see [CategoryChoiceTile]).
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.selected, required this.onTap});

  final Category selected;
  final ValueChanged<Category> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView(
        scrollDirection: Axis.horizontal,
        // Room above the selected tile, which lifts 2pt with a 2pt ring;
        // without it the ring was clipped at the top.
        padding: const EdgeInsets.only(top: 6),
        clipBehavior: Clip.none,
        children: [
          for (final c in Category.all)
            CategoryChoiceTile(
              category: c,
              selected: c == selected,
              onTap: () => onTap(c),
            ),
          NewCategoryChoiceTile(onCreated: onTap),
        ],
      ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 5,
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(SavvoColors.track, context),
          borderRadius: BorderRadius.circular(SavvoRadius.pill),
        ),
      ),
    );
  }
}

/// Today / Yesterday / pick-a-date chips for when the payment happened.
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.date,
    required this.now,
    required this.onDay,
    required this.onPick,
  });

  final DateTime? date;
  final DateTime now;
  final ValueChanged<int> onDay;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final today = DateTime(now.year, now.month, now.day);
    final daysAgo = date == null
        ? 0
        : today.difference(DateTime(date!.year, date!.month, date!.day)).inDays;
    final custom = daysAgo > 1;
    return Row(
      children: [
        _DateChip(
          label: 'Today',
          selected: daysAgo == 0,
          onTap: () => onDay(0),
        ),
        const SizedBox(width: SavvoSpacing.xs),
        _DateChip(
          label: 'Yesterday',
          selected: daysAgo == 1,
          onTap: () => onDay(1),
        ),
        const SizedBox(width: SavvoSpacing.xs),
        _DateChip(
          label: custom
              ? '${formatDayLabel(date!, now)}, ${formatTime(date!)}'
              : 'Pick a date',
          icon: CupertinoIcons.calendar,
          selected: custom,
          onTap: onPick,
        ),
      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? SavvoColors.onTile
        : CupertinoDynamicColor.resolve(SavvoColors.ink, context);
    return Flexible(
      child: Pressable(
        haptic: false,
        onTap: onTap,
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.sm),
            decoration: BoxDecoration(
              color: selected
                  ? SavvoColors.mint
                  : CupertinoDynamicColor.resolve(SavvoColors.track, context),
              borderRadius: BorderRadius.circular(SavvoRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: fg),
                  const SizedBox(width: SavvoSpacing.xxs),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: SavvoText.caption.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
