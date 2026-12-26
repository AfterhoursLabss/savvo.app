import 'package:flutter/cupertino.dart';

import '../../../core/strings.dart';
import '../../../core/theme/theme.dart';
import '../../../data/app_scope.dart';
import '../../../data/settings_store.dart';
import '../../../widgets/savvo_mark.dart';
import '../../../widgets/savvo_wordmark.dart';
import '../../../widgets/skyline.dart';

/// The end of Settings: the loading screen's sunrise again, standing on the
/// tab bar, with the name and the tagline. Tap the logo and its tick dips
/// and rises.
class BrandFooter extends StatelessWidget {
  /// Creates the footer.
  const BrandFooter({super.key});

  @override
  Widget build(BuildContext context) {
    Color c(Color color) => CupertinoDynamicColor.resolve(color, context);
    final store = AppScope.of(context);
    final cycle = SettingsScope.of(context).cycle;
    final city = SkylineData.forBrand(
      store.spendByDay(cycle.startOf(store.now), cycle.endOf(store.now)),
      store.now,
    );
    return Padding(
      padding: const EdgeInsets.only(top: SavvoSpacing.xxl),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: c(SavvoColors.sky),
            padding: const EdgeInsets.only(top: SavvoSpacing.xl),
            child: Column(
              children: [
                SavvoWordmark(
                  size: 40,
                  color: c(SavvoColors.onSky),
                  accent: c(SavvoColors.onSkySecondary),
                ),
                const SizedBox(height: SavvoSpacing.lg),
                SizedBox(
                  height: 214,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      const SavvoLogo(size: 120, onSky: true),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 140,
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: SkylinePainter.of(
                              context,
                              city,
                              headroom: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: c(SavvoColors.street),
            padding: const EdgeInsets.only(top: SavvoSpacing.md),
            child: Text(
              AppStrings.appTagline,
              textAlign: TextAlign.center,
              style: SavvoText.secondary.copyWith(
                color: SavvoColors.onStreet,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
