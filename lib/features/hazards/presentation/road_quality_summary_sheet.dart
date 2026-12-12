import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/road_quality_summary.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';

/// Opens a modal bottom sheet displaying the anonymous road-quality summary
/// for the currently loaded viewport hazards.
Future<void> showRoadQualitySummarySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      return const RoadQualitySummarySheet();
    },
  );
}

/// Bottom sheet displaying a `0–100` road-quality score, qualitative grade,
/// hazard breakdown tiles, and an empty-area state when no hazards are loaded.
class RoadQualitySummarySheet extends ConsumerWidget {
  /// Creates a [RoadQualitySummarySheet].
  const RoadQualitySummarySheet({super.key});

  /// Widget key for the score text display.
  static const Key scoreBadgeKey = Key('road_quality_score_badge');

  /// Widget key for the qualitative grade badge.
  static const Key gradeBadgeKey = Key('road_quality_grade_badge');

  /// Widget key for the empty-area state container.
  static const Key emptyStateKey = Key('road_quality_empty_state');

  /// Widget key for the pothole count tile.
  static const Key potholeTileKey = Key('road_quality_pothole_tile');

  /// Widget key for the speed bump count tile.
  static const Key bumpTileKey = Key('road_quality_bump_tile');

  /// Widget key for the confirmed hazard count tile.
  static const Key confirmedTileKey = Key('road_quality_confirmed_tile');

  /// Widget key for the unconfirmed hazard count tile.
  static const Key unconfirmedTileKey = Key('road_quality_unconfirmed_tile');

  /// Widget key for the severe hazard count tile.
  static const Key severeTileKey = Key('road_quality_severe_tile');

  /// Widget key for the total hazard count tile.
  static const Key totalTileKey = Key('road_quality_total_tile');

  /// Widget key for the anonymous-only privacy notice.
  static const Key anonymousNoteKey = Key('road_quality_anonymous_note');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final List<Hazard> hazards = ref.watch(
      hazardsControllerProvider.select(
        (HazardsViewState state) => state.hazards,
      ),
    );
    final AreaRoadQualitySummary summary = AreaRoadQualitySummary.fromHazards(
      hazards,
    );

    final (
      String gradeLabel,
      IconData gradeIcon,
      Color gradeBg,
      Color gradeFg,
    ) = switch (summary.grade) {
      RoadQualityGrade.good => (
        l10n.roadQualityGradeGood,
        Icons.check_circle_outline,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      RoadQualityGrade.fair => (
        l10n.roadQualityGradeFair,
        Icons.info_outline,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      RoadQualityGrade.poor => (
        l10n.roadQualityGradePoor,
        Icons.warning_amber_rounded,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    };

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.roadQualitySheetTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.roadQualitySheetSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: gradeBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.roadQualityScoreLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: gradeFg.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.roadQualityScoreOutOf(summary.score),
                              key: scoreBadgeKey,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: gradeFg,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        key: gradeBadgeKey,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: gradeFg.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(gradeIcon, size: 18, color: gradeFg),
                            const SizedBox(width: 6),
                            Text(
                              gradeLabel,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: gradeFg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: summary.score / 100.0,
                      minHeight: 8,
                      color: gradeFg,
                      backgroundColor: gradeFg.withValues(alpha: 0.18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (summary.isEmpty)
              Container(
                key: emptyStateKey,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.map_outlined, color: colors.primary, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.roadQualityEmptyTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.roadQualityEmptyMessage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SummaryMetricTile(
                      key: potholeTileKey,
                      icon: Icons.warning_amber_rounded,
                      label: l10n.roadQualityMetricPotholes,
                      value: summary.potholeCount,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryMetricTile(
                      key: bumpTileKey,
                      icon: Icons.speed_rounded,
                      label: l10n.roadQualityMetricBumps,
                      value: summary.bumpCount,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SummaryMetricTile(
                      key: confirmedTileKey,
                      icon: Icons.verified_outlined,
                      label: l10n.roadQualityMetricConfirmed,
                      value: summary.confirmedCount,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryMetricTile(
                      key: unconfirmedTileKey,
                      icon: Icons.hourglass_empty_rounded,
                      label: l10n.roadQualityMetricUnconfirmed,
                      value: summary.unconfirmedCount,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SummaryMetricTile(
                      key: severeTileKey,
                      icon: Icons.priority_high_rounded,
                      label: l10n.roadQualityMetricSevere,
                      value: summary.severeCount,
                      emphasizeError: summary.severeCount > 0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryMetricTile(
                      key: totalTileKey,
                      icon: Icons.layers_outlined,
                      label: l10n.roadQualityMetricTotal,
                      value: summary.totalCount,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              key: anonymousNoteKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.roadQualityAnonymousNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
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

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasizeError = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final int value;
  final bool emphasizeError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color backgroundColor = emphasizeError
        ? colors.errorContainer
        : colors.surfaceContainerHigh;
    final Color foregroundColor = emphasizeError
        ? colors.onErrorContainer
        : colors.onSurface;
    final Color labelColor = emphasizeError
        ? colors.onErrorContainer.withValues(alpha: 0.85)
        : colors.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: labelColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: labelColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: theme.textTheme.titleLarge?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
