import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Compact, high-contrast, non-blocking banner shown briefly when automatic
/// hazard detection records a pothole or speed bump.
///
/// Renders [SizedBox.shrink] when no recent detection is active and requires
/// zero driver interaction (auto-dismissed by [DetectionUiController]).
class AutoDetectedBanner extends ConsumerWidget {
  /// Creates an [AutoDetectedBanner].
  const AutoDetectedBanner({super.key});

  /// Widget key for locating this banner in tests.
  static const Key bannerKey = Key('auto_detected_banner');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HazardType? detectedType = ref.watch(
      detectionUiControllerProvider.select(
        (DetectionUiState state) => state.lastDetectedType,
      ),
    );
    if (detectedType == null) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isPothole = detectedType == HazardType.pothole;
    final String message = isPothole
        ? l10n.autoDetectedPotholeBanner
        : l10n.autoDetectedBumpBanner;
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
            key: bannerKey,
            elevation: 4,
            color: colors.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.primary, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Image.asset(
                    assetPath,
                    width: 30,
                    height: 30,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) {
                      return Icon(
                        Icons.warning_amber_rounded,
                        size: 28,
                        color: colors.onPrimaryContainer,
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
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
