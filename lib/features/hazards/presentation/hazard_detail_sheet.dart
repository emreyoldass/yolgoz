import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';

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

/// Bottom sheet displaying a hazard's type, confidence percentage, status,
/// and community voting actions ("Hâlâ orada" / "Onarıldı").
class HazardDetailSheet extends ConsumerStatefulWidget {
  /// Creates a [HazardDetailSheet].
  const HazardDetailSheet({required this.hazard, super.key});

  /// Hazard selected by tapping a map marker.
  final Hazard hazard;

  @override
  ConsumerState<HazardDetailSheet> createState() => _HazardDetailSheetState();
}

class _HazardDetailSheetState extends ConsumerState<HazardDetailSheet> {
  late HazardStatus _status;
  HazardVerdict? _submittingVerdict;
  String? _feedbackMessage;
  bool _feedbackIsError = false;

  bool get _isSubmitting => _submittingVerdict != null;

  @override
  void initState() {
    super.initState();
    _status = widget.hazard.status;
  }

  @override
  void didUpdateWidget(HazardDetailSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hazard.id != widget.hazard.id ||
        oldWidget.hazard.status != widget.hazard.status) {
      _status = widget.hazard.status;
      _feedbackMessage = null;
      _feedbackIsError = false;
    }
  }

  Future<void> _submitVote(HazardVerdict verdict) async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _submittingVerdict = verdict;
      _feedbackMessage = null;
      _feedbackIsError = false;
    });

    final HazardVoteResult result = await ref
        .read(hazardsControllerProvider.notifier)
        .voteHazard(widget.hazard.id, verdict);

    if (!mounted) {
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _submittingVerdict = null;
      switch (result) {
        case HazardVoteSuccess(:final HazardStatus? resultingStatus):
          if (resultingStatus != null) {
            _status = resultingStatus;
          }
          _feedbackIsError = false;
          _feedbackMessage = switch (verdict) {
            HazardVerdict.stillThere => l10n.hazardVoteStillThereSuccess,
            HazardVerdict.fixed =>
              result.isFixed
                  ? l10n.hazardVoteMarkedFixedSuccess
                  : l10n.hazardVoteFixedSuccess,
          };
        case HazardVoteFailure(:final Failure failure):
          _feedbackIsError = true;
          _feedbackMessage = switch (failure) {
            BackendUnavailableFailure() => l10n.hazardVoteOfflineHint,
            AuthFailure() => l10n.hazardVoteAuthError,
            _ => l10n.hazardVoteFailedMessage,
          };
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isBackendAvailable = ref.watch(
      hazardsControllerProvider.select(
        (HazardsViewState state) => state.isBackendAvailable,
      ),
    );
    final bool canVote = isBackendAvailable && !_isSubmitting;

    final Hazard hazard = widget.hazard;
    final HazardSeverity severity = hazard.severity;
    final bool isPothole = hazard.type == HazardType.pothole;
    final bool isUnconfirmed = _status == HazardStatus.unconfirmed;
    final bool isPossiblyFixed = _status == HazardStatus.possiblyFixed;
    final bool isDimmed = isUnconfirmed || isPossiblyFixed;
    final double clampedConfidence = hazard.confidence.clamp(0.0, 1.0);
    final int confidencePercent = (clampedConfidence * 100).round();
    final double confirmationProgress =
        (hazard.uniqueDevices / Hazard.confirmationTarget).clamp(0.0, 1.0);

    final String title = isPothole
        ? l10n.hazardTypePothole
        : l10n.hazardTypeBump;
    final String statusLabel = switch (_status) {
      HazardStatus.unconfirmed => l10n.hazardStatusUnconfirmed(
        hazard.uniqueDevices,
      ),
      HazardStatus.active => l10n.hazardStatusActive,
      HazardStatus.possiblyFixed => l10n.hazardStatusPossiblyFixed,
    };
    final String assetPath = isPothole
        ? 'assets/icons/hazard_pothole.png'
        : 'assets/icons/hazard_bump.png';

    final (Color badgeBg, Color badgeFg) = switch (_status) {
      HazardStatus.active => (colors.errorContainer, colors.onErrorContainer),
      HazardStatus.unconfirmed => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      HazardStatus.possiblyFixed => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };
    final String severityLabel = switch (severity) {
      HazardSeverity.mild => l10n.hazardSeverityMild,
      HazardSeverity.moderate => l10n.hazardSeverityModerate,
      HazardSeverity.severe => l10n.hazardSeveritySevere,
    };
    final (Color severityBg, Color severityFg) = switch (severity) {
      HazardSeverity.mild => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      HazardSeverity.moderate => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      HazardSeverity.severe => (colors.errorContainer, colors.onErrorContainer),
    };

    final String progressLabel = isUnconfirmed
        ? l10n.hazardConfirmationProgressLabel(hazard.uniqueDevices)
        : l10n.hazardConfidenceLabel(confidencePercent);
    final double progressValue = isUnconfirmed
        ? confirmationProgress
        : clampedConfidence;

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
                  opacity: isDimmed ? 0.55 : 1.0,
                  child: Image.asset(
                    assetPath,
                    width: 52,
                    height: 52,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) {
                      return Icon(
                        Icons.warning_amber_rounded,
                        size: 48,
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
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
                          Container(
                            key: const Key('hazard_severity_chip'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: severityBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (severity ==
                                    HazardSeverity.severe) ...<Widget>[
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 14,
                                    color: severityFg,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  severityLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: severityFg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              progressLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isUnconfirmed) ...<Widget>[
              const SizedBox(height: 10),
              _ConfirmationDots(
                filledCount: hazard.uniqueDevices.clamp(
                  0,
                  Hazard.confirmationTarget,
                ),
                totalCount: Hazard.confirmationTarget,
              ),
            ],
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 8,
              ),
            ),
            if (isUnconfirmed) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.hazardUnconfirmedHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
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
            Text(
              l10n.hazardVoteSectionLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.tonalIcon(
                    key: const Key('hazard_vote_still_there_button'),
                    onPressed: canVote
                        ? () => _submitVote(HazardVerdict.stillThere)
                        : null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: _submittingVerdict == HazardVerdict.stillThere
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(l10n.hazardVoteStillThereButton),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('hazard_vote_fixed_button'),
                    onPressed: canVote
                        ? () => _submitVote(HazardVerdict.fixed)
                        : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: _submittingVerdict == HazardVerdict.fixed
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.task_alt, size: 18),
                    label: Text(l10n.hazardVoteFixedButton),
                  ),
                ),
              ],
            ),
            if (!isBackendAvailable) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                l10n.hazardVoteOfflineHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (_feedbackMessage != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                key: const Key('hazard_vote_feedback_banner'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _feedbackIsError
                      ? colors.errorContainer
                      : colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      _feedbackIsError
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      size: 18,
                      color: _feedbackIsError
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _feedbackMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _feedbackIsError
                              ? colors.onErrorContainer
                              : colors.onPrimaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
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

class _ConfirmationDots extends StatelessWidget {
  const _ConfirmationDots({
    required this.filledCount,
    required this.totalCount,
  });

  final int filledCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      key: const Key('hazard_confirmation_dots'),
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(totalCount, (int index) {
        final bool isFilled = index < filledCount;
        return Padding(
          padding: EdgeInsets.only(right: index < totalCount - 1 ? 8 : 0),
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? colors.primary : colors.surfaceContainerHighest,
              border: Border.all(
                color: isFilled ? colors.primary : colors.outlineVariant,
                width: 1.5,
              ),
            ),
          ),
        );
      }),
    );
  }
}
