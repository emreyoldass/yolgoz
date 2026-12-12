import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/detection_rationale_sheet.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';

/// Compact, high-contrast map overlay chip controlling automatic detection.
///
/// Always starts off by default. Tapping while off presents
/// [DetectionRationaleSheet] before requesting permissions or starting sensing.
class DetectionToggleChip extends ConsumerWidget {
  /// Creates a [DetectionToggleChip].
  const DetectionToggleChip({super.key = chipKey});

  /// Default widget key for locating this toggle chip in tests.
  static const Key chipKey = Key('detection_toggle_chip');

  Future<void> _handleTap(
    BuildContext context,
    WidgetRef ref,
    DetectionUiState state,
  ) async {
    if (state.isBusy || state.isUnsupported) {
      return;
    }

    final DetectionUiController controller = ref.read(
      detectionUiControllerProvider.notifier,
    );

    if (state.isActive) {
      final DetectionToggleOutcome outcome = await controller
          .disableDetection();
      if (!context.mounted) {
        return;
      }
      _showOutcomeFeedback(context, ref, outcome);
      return;
    }

    final bool accepted = await showDetectionRationaleSheet(context);
    if (!context.mounted || !accepted) {
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final DetectionNotificationConfig notification =
        DetectionNotificationConfig(
          title: l10n.detectionNotificationTitle,
          text: l10n.detectionNotificationText,
          channelName: l10n.detectionNotificationChannelName,
        );

    final DetectionToggleOutcome outcome = await controller.enableDetection(
      notification,
    );
    if (!context.mounted) {
      return;
    }
    _showOutcomeFeedback(context, ref, outcome);
  }

  void _showOutcomeFeedback(
    BuildContext context,
    WidgetRef ref,
    DetectionToggleOutcome outcome,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    switch (outcome) {
      case DetectionToggleLocationDenied(
        permissionStatus: final LocationPermissionStatus permissionStatus,
      ):
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              content: Text(l10n.detectionPermissionDeniedMessage),
              action: permissionStatus == LocationPermissionStatus.deniedForever
                  ? SnackBarAction(
                      label: l10n.locationOpenSettingsAction,
                      onPressed: () {
                        unawaited(
                          ref
                              .read(mapControllerProvider.notifier)
                              .openAppSettings(),
                        );
                      },
                    )
                  : null,
            ),
          );
      case DetectionToggleNotificationDenied():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              content: Text(l10n.detectionNotificationDeniedMessage),
            ),
          );
      case DetectionToggleFailed():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              content: Text(l10n.detectionStartFailedMessage),
            ),
          );
      case DetectionToggleStarted() ||
          DetectionToggleStopped() ||
          DetectionToggleUnsupported() ||
          DetectionToggleBusy():
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final DetectionUiState state = ref.watch(detectionUiControllerProvider);

    final (
      String label,
      IconData icon,
      Color backgroundColor,
      Color foregroundColor,
    ) = switch (state.status) {
      DetectionStatus.stopped => (
        l10n.detectionChipOff,
        Icons.sensors_off_outlined,
        colors.surfaceContainerHigh,
        colors.onSurface,
      ),
      DetectionStatus.running => (
        l10n.detectionChipActive,
        Icons.sensors_rounded,
        colors.primary,
        colors.onPrimary,
      ),
      DetectionStatus.pausedStationary => (
        l10n.detectionChipPaused,
        Icons.pause_circle_outline,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      DetectionStatus.unsupported => (
        l10n.detectionChipUnsupported,
        Icons.sensors_off_outlined,
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };

    final bool isInteractive = !state.isUnsupported && !state.isBusy;

    return Semantics(
      button: true,
      toggled: state.isActive,
      enabled: isInteractive,
      label: label,
      child: Tooltip(
        message: l10n.detectionChipTooltip,
        child: Material(
          elevation: state.isUnsupported ? 0 : 2,
          borderRadius: BorderRadius.circular(20),
          color: backgroundColor,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: isInteractive
                ? () => unawaited(_handleTap(context, ref, state))
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (state.isBusy)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foregroundColor,
                      ),
                    )
                  else
                    Icon(icon, size: 18, color: foregroundColor),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w700,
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
