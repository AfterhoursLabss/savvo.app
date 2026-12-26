import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../widgets/section_note.dart';
import '../../widgets/ruled_section.dart';

/// Opens the list of banks payments were logged from.
void openBanksScreen(BuildContext context) {
  Navigator.of(
    context,
  ).push(CupertinoPageRoute<void>(builder: (_) => const BanksScreen()));
}

/// Banks detected from SMS, with how many payments came from each.
class BanksScreen extends StatelessWidget {
  /// Creates the screen.
  const BanksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final banks = AppScope.of(context).smsBanks;
    return CupertinoPageScaffold(
      backgroundColor: SavvoColors.background,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Banks detected'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: banks.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(SavvoSpacing.xxl),
                  child: Text(
                    'No bank payments yet. They appear here as bank SMS are '
                    'logged.',
                    textAlign: TextAlign.center,
                    style: SavvoText.secondary.resolve(context),
                  ),
                ),
              )
            : ListView(
                children: [
                  RuledSection(
                    footer: const SectionNote(
                      'Banks are recognised from their SMS sender ID.',
                    ),
                    children: [
                      for (final (bank, count) in banks)
                        CupertinoListTile(
                          leading: _BankBadge(name: bank),
                          title: Text(bank),
                          additionalInfo: Text(
                            '$count payment${count == 1 ? '' : 's'}',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

/// Mint circle with the bank's initial.
class _BankBadge extends StatelessWidget {
  const _BankBadge({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: SavvoColors.mint,
        shape: BoxShape.circle,
      ),
      child: Text(
        name.characters.first,
        style: SavvoText.caption.copyWith(
          color: SavvoColors.onTile,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
