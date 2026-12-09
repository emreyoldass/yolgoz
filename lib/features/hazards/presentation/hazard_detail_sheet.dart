import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Opens a compact modal bottom sheet showing details for a tapped [hazard].
Future<void> showHazardDetailSheet(BuildContext context, Hazard hazard) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      return HazardDetailSheet(hazard: hazard);
    },
  );
}

/// Bottom sheet displaying a hazard's type, confidence percentage, and status.
class HazardDetailSheet extends StatelessWidget {
  /// Creates a [HazardDetailSheet].
  const HazardDetailSheet({required this.hazard, super.key});

  /// Hazard selected by tapping a map marker.
  final Hazard hazard;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final bool isPothole = hazard.type == HazardType.pothole;
    final bool isPossiblyFixed = hazard.status == HazardStatus.possiblyFixed;
    final double clampedConfidence = hazard.confidence.clamp(0.0, 1.0);
    final int confidencePercent = (clampedConfidence * 100).round();

    final String title = isPothole
        ? l10n.hazardTypePothole
        : l10n.hazardTypeBump;
    final String statusLabel = isPossiblyFixed
        ? l10n.hazardStatusPossiblyFixed
        : l10n.hazardStatusActive;
    final String assetPath = isPothole
        ? 'assets/icons/hazard_pothole.png'
        : 'assets/icons/hazard_bump.png';

    final Color badgeBg = isPossiblyFixed
        ? colors.surfaceContainerHighest
        : colors.errorContainer;
    final Color badgeFg = isPossiblyFixed
        ? colors.onSurfaceVariant
        : colors.onErrorContainer;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Opacity(
                  opacity: isPossiblyFixed ? 0.55 : 1.0,
                  child: Image.asset(
                    assetPath,
                    width: 40,
                    height: 40,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) {
                      return Icon(
                        Icons.warning_amber_rounded,
                        size: 36,
                        color: colors.primary,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              l10n.hazardConfidenceLabel(confidencePercent),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: clampedConfidence,
                minHeight: 8,
              ),
            ),
            if (isPossiblyFixed) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.hazardPossiblyFixedHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.hazardSheetCloseAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
