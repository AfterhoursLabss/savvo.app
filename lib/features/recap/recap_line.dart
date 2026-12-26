import 'package:flutter/cupertino.dart';

import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../home/widgets/home_block.dart';
import '../insights/report_period.dart';
import '../share/share_screen.dart';
import 'recap.dart';
import 'recap_card.dart';

/// Opens [recap] as a card to look at and share, and remembers that it was.
Future<void> openRecap(BuildContext context, Recap recap) {
  SettingsScope.read(context).markRecapSeen(recap.id);
  return ShareScreen.open(context, card: RecapCard(recap), title: recap.title);
}

/// "Your week 51 recap is ready" on Home, for the few days after one comes
/// out and until it's opened. Nothing otherwise.
class RecapLine extends StatelessWidget {
  /// Creates the line.
  const RecapLine({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = SettingsScope.of(context);
    final recap = RecapShelf.fresh(
      store.transactions,
      now: store.now,
      seen: settings.seenRecaps,
      cycle: settings.cycle,
    );
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: recap == null
          ? const SizedBox(width: double.infinity)
          : HomeLine(
              label:
                  'Your ${recap.period == ReportPeriod.week ? recap.title.toLowerCase() : recap.title} '
                  'recap is ready',
              onTap: () => openRecap(context, recap),
            ),
    );
  }
}
