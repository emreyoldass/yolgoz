import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/alerts/presentation/alerts_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// High-contrast, glanceable, non-blocking driver warning banner.
///
/// Renders [SizedBox.shrink] when no [ProximityAlert] is active, and requires
/// zero user taps (auto-dismissed by [ProximityAlertsController]).
class ProximityAlertBanner extends ConsumerWidget {
  /// Creates a [ProximityAlertBanner].
  const ProximityAlertBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ProximityAlert? alert = ref.watch(
      proximityAlertsControllerProvider.select(
        (ProximityAlertsState state) => state.activeAlert,
      ),
    );
    if (alert == null) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isPothole = alert.hazard.type == HazardType.pothole;
    final int distanceMeters = alert.distanceMeters.round().clamp(0, 99999);
    final String message = isPothole
        ? l10n.proximityAlertPotholeAhead(distanceMeters)
        : l10n.proximityAlertBumpAhead(distanceMeters);
    final String assetPath = isPothole
        ? 'assets/icons/hazard_pothole.png'
        : 'assets/icons/hazard_bump.png';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IgnorePointer(
        child: Semantics(
          liveRegion: true,
          label: message,
          child: Material(
            key: const Key('proximity_alert_banner'),
            elevation: 6,
            color: colors.errorContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.error, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  Image.asset(
                    assetPath,
                    width: 36,
                    height: 36,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) {
                      return Icon(
                        Icons.warning_amber_rounded,
                        size: 32,
                        color: colors.onErrorContainer,
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
