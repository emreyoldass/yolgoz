import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/presentation/driver_safety_warning_dialog.dart';
import 'package:yolgoz/features/report/presentation/manual_report_providers.dart';

/// Bottom map overlay with two large, thumb-reachable manual report buttons.
class ManualReportBar extends ConsumerWidget {
  /// Creates a [ManualReportBar].
  const ManualReportBar({super.key});

  /// Widget key for the rounded bottom driving dock.
  static const Key dockKey = Key('manual_report_dock');

  /// Widget key for the manual pothole report button.
  static const Key potholeButtonKey = Key('manual_report_pothole_button');

  /// Widget key for the manual speed bump report button.
  static const Key bumpButtonKey = Key('manual_report_bump_button');

  /// Widget key for the disabled-state location hint.
  static const Key locationHintKey = Key('manual_report_location_hint');

  static const Color _potholeButtonColor = Color(0xFFC62828);
  static const Color _bumpButtonColor = Color(0xFFE65100);
  static const String _potholeAssetPath = 'assets/icons/hazard_pothole.png';
  static const String _bumpAssetPath = 'assets/icons/hazard_bump.png';

  Future<void> _handleDisabledTap(WidgetRef ref, bool hasPermission) async {
    final MapController mapController = ref.read(
      mapControllerProvider.notifier,
    );
    if (!hasPermission) {
      mapController.openPermissionRationale();
      return;
    }
    await mapController.recenterOnUser();
  }

  Future<void> _handleReportTap(
    BuildContext context,
    WidgetRef ref,
    HazardType type,
  ) async {
    final ManualReportController controller = ref.read(
      manualReportControllerProvider.notifier,
    );
    if (ref.read(manualReportControllerProvider).isSubmitting) {
      return;
    }

    final bool hasSeenWarning = await controller.hasSeenSafetyWarning();
    if (!context.mounted) {
      return;
    }

    if (!hasSeenWarning) {
      final bool acknowledged = await showDriverSafetyWarningDialog(context);
      if (!context.mounted || !acknowledged) {
        return;
      }
      await controller.markSafetyWarningSeen();
      if (!context.mounted) {
        return;
      }
    }

    final ManualReportOutcome outcome = await controller.submitManualReport(
      type,
    );
    if (!context.mounted) {
      return;
    }

    _showOutcomeFeedback(context, ref, outcome);
  }

  void _showOutcomeFeedback(
    BuildContext context,
    WidgetRef ref,
    ManualReportOutcome outcome,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    switch (outcome) {
      case ManualReportQueued(:final Report report):
        final String localHazardId = 'local_${report.localId}';
        ref
            .read(hazardsControllerProvider.notifier)
            .recordLocalHazard(
              Hazard(
                id: localHazardId,
                type: report.type,
                position: LatLngPoint(
                  latitude: report.latitude,
                  longitude: report.longitude,
                ),
                confidence: 0.2,
                status: HazardStatus.unconfirmed,
                uniqueDevices: 1,
              ),
            );
        final String message = report.type == HazardType.pothole
            ? l10n.manualReportPotholeSuccess
            : l10n.manualReportBumpSuccess;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              duration: const Duration(seconds: 5),
              persist: false,
              content: Text(message),
              action: SnackBarAction(
                label: l10n.manualReportUndoAction,
                onPressed: () {
                  ref
                      .read(hazardsControllerProvider.notifier)
                      .removeLocalHazard(localHazardId);
                  unawaited(
                    ref
                        .read(manualReportControllerProvider.notifier)
                        .undoReport(report),
                  );
                },
              ),
            ),
          );
      case ManualReportThrottled():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              content: Text(l10n.manualReportThrottledMessage),
            ),
          );
      case ManualReportLocationFailed(:final LocationFailureReason reason):
        if (reason == LocationFailureReason.permissionDenied) {
          ref.read(mapControllerProvider.notifier).openPermissionRationale();
        }
        final String message = switch (reason) {
          LocationFailureReason.serviceDisabled =>
            l10n.locationServiceDisabledMessage,
          LocationFailureReason.permissionDenied =>
            l10n.locationDeniedBannerMessage,
          LocationFailureReason.unavailable => l10n.locationUnavailableMessage,
        };
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              content: Text(message),
            ),
          );
      case ManualReportFailed():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              content: Text(l10n.manualReportFailedMessage),
            ),
          );
      case ManualReportBusy():
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final MapViewState mapState = ref.watch(mapControllerProvider);
    final ManualReportState reportState = ref.watch(
      manualReportControllerProvider,
    );

    final bool hasPermission =
        mapState.permissionStatus == LocationPermissionStatus.granted;
    final bool isEnabled = hasPermission && mapState.errorReason == null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!isEnabled) ...<Widget>[
          Material(
            key: locationHintKey,
            color: colors.surfaceContainerHighest,
            elevation: 1,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => unawaited(_handleDisabledTap(ref, hasPermission)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.location_off_outlined,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.manualReportLocationRequiredHint,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Material(
          key: dockKey,
          elevation: 6,
          color: colors.surface.withValues(alpha: 0.94),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _ManualReportButton(
                    key: potholeButtonKey,
                    assetPath: _potholeAssetPath,
                    fallbackIcon: Icons.warning_rounded,
                    label: l10n.reportPotholeButton,
                    backgroundColor: _potholeButtonColor,
                    foregroundColor: Colors.white,
                    isEnabled: isEnabled,
                    isBusy:
                        reportState.isSubmitting &&
                        reportState.submittingType == HazardType.pothole,
                    onTap: () => isEnabled
                        ? unawaited(
                            _handleReportTap(context, ref, HazardType.pothole),
                          )
                        : unawaited(_handleDisabledTap(ref, hasPermission)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ManualReportButton(
                    key: bumpButtonKey,
                    assetPath: _bumpAssetPath,
                    fallbackIcon: Icons.terrain_rounded,
                    label: l10n.reportBumpButton,
                    backgroundColor: _bumpButtonColor,
                    foregroundColor: Colors.white,
                    isEnabled: isEnabled,
                    isBusy:
                        reportState.isSubmitting &&
                        reportState.submittingType == HazardType.bump,
                    onTap: () => isEnabled
                        ? unawaited(
                            _handleReportTap(context, ref, HazardType.bump),
                          )
                        : unawaited(_handleDisabledTap(ref, hasPermission)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ManualReportButton extends StatelessWidget {
  const _ManualReportButton({
    required this.assetPath,
    required this.fallbackIcon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.isEnabled,
    required this.isBusy,
    required this.onTap,
    super.key,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool isEnabled;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color effectiveBg = isEnabled
        ? backgroundColor
        : colors.surfaceContainerHighest;
    final Color effectiveFg = isEnabled
        ? foregroundColor
        : colors.onSurfaceVariant;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: Material(
        color: effectiveBg,
        elevation: isEnabled ? 2 : 0,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (isBusy)
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: effectiveFg,
                      ),
                    )
                  else
                    Opacity(
                      opacity: isEnabled ? 1.0 : 0.45,
                      child: Image.asset(
                        assetPath,
                        width: 32,
                        height: 32,
                        errorBuilder:
                            (BuildContext _, Object _, StackTrace? _) {
                              return Icon(
                                fallbackIcon,
                                size: 28,
                                color: effectiveFg,
                              );
                            },
                      ),
                    ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: effectiveFg,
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
