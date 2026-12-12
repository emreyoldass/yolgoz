import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_hazard_summary.dart';
import 'package:yolgoz/features/route/presentation/route_providers.dart';

/// RAM-only route hazard summary screen answering
/// *"Bu rotada kaç çukur/tümsek var?"* for an A→B trip.
class RouteSummaryScreen extends ConsumerStatefulWidget {
  /// Creates a [RouteSummaryScreen].
  const RouteSummaryScreen({super.key});

  /// Widget key for the destination search [TextField].
  static const Key destinationFieldKey = Key('route_destination_field');

  /// Widget key for the destination search submit button.
  static const Key searchButtonKey = Key('route_search_button');

  /// Widget key for the "My location" origin refresh button.
  static const Key myLocationButtonKey = Key('route_my_location_button');

  /// Widget key for the unconfigured `ORS_API_KEY` notice card.
  static const Key apiKeyMissingCardKey = Key('route_api_key_missing_card');

  /// Widget key for the computed route hazard summary card.
  static const Key summaryCardKey = Key('route_summary_card');

  @override
  ConsumerState<RouteSummaryScreen> createState() => _RouteSummaryScreenState();
}

class _RouteSummaryScreenState extends ConsumerState<RouteSummaryScreen> {
  final TextEditingController _destinationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final RouteSummaryState state = ref.read(routeSummaryControllerProvider);
      if (state.isConfigured && !state.isUsingCurrentLocation) {
        unawaited(
          ref
              .read(routeSummaryControllerProvider.notifier)
              .refreshOriginFromGps(),
        );
      }
    });
  }

  @override
  void dispose() {
    _destinationController.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    FocusScope.of(context).unfocus();
    unawaited(
      ref
          .read(routeSummaryControllerProvider.notifier)
          .searchPlaces(_destinationController.text),
    );
  }

  void _selectSuggestion(PlaceSuggestion suggestion) {
    FocusScope.of(context).unfocus();
    _destinationController.text = suggestion.label;
    unawaited(
      ref
          .read(routeSummaryControllerProvider.notifier)
          .selectDestinationAndAnalyze(suggestion),
    );
  }

  void _clearSearch() {
    _destinationController.clear();
    ref.read(routeSummaryControllerProvider.notifier).clear();
  }

  String _localizedFailureMessage(AppLocalizations l10n, Failure failure) {
    return switch (failure) {
      BackendUnavailableFailure() => l10n.routeSummaryApiKeyMissingBody,
      ServerRejectionFailure() => l10n.routeSummaryErrorRateLimit,
      NetworkFailure() => l10n.routeSummaryErrorNetwork,
      _ => l10n.routeSummaryErrorGeneric,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final RouteSummaryState state = ref.watch(routeSummaryControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.routeSummaryTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!state.isConfigured)
              _ApiKeyMissingCard(l10n: l10n, theme: theme, colors: colors)
            else ...<Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            state.isUsingCurrentLocation
                                ? Icons.my_location_rounded
                                : Icons.map_outlined,
                            color: colors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.isUsingCurrentLocation
                                  ? l10n.routeSummaryOriginCurrent
                                  : l10n.routeSummaryOriginMapCenter,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            key: RouteSummaryScreen.myLocationButtonKey,
                            onPressed: state.isLocatingOrigin
                                ? null
                                : () => unawaited(
                                    ref
                                        .read(
                                          routeSummaryControllerProvider
                                              .notifier,
                                        )
                                        .refreshOriginFromGps(),
                                  ),
                            icon: state.isLocatingOrigin
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.gps_fixed, size: 16),
                            label: Text(l10n.routeSummaryUseMyLocationAction),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              key: RouteSummaryScreen.destinationFieldKey,
                              controller: _destinationController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _triggerSearch(),
                              decoration: InputDecoration(
                                labelText: l10n.routeSummaryDestinationLabel,
                                hintText: l10n.routeSummaryDestinationHint,
                                prefixIcon: const Icon(Icons.flag_outlined),
                                suffixIcon:
                                    _destinationController.text.isNotEmpty ||
                                        state.query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: _clearSearch,
                                      )
                                    : null,
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            key: RouteSummaryScreen.searchButtonKey,
                            onPressed: state.isSearching || state.isAnalyzing
                                ? null
                                : _triggerSearch,
                            child: Text(l10n.routeSummarySearchAction),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (state.isSearching || state.isAnalyzing) ...<Widget>[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (state.error != null) ...<Widget>[
                const SizedBox(height: 12),
                Card(
                  color: colors.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.error_outline,
                          color: colors.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _localizedFailureMessage(l10n, state.error!),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (state.suggestions.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: <Widget>[
                      for (
                        int i = 0;
                        i < state.suggestions.length;
                        i++
                      ) ...<Widget>[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.place_outlined),
                          title: Text(state.suggestions[i].label),
                          onTap: () => _selectSuggestion(state.suggestions[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else if (state.hasSearched &&
                  !state.isSearching &&
                  state.error == null &&
                  state.summary == null) ...<Widget>[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.routeSummaryNoSuggestions,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
              if (state.summary != null) ...<Widget>[
                const SizedBox(height: 12),
                _RouteHazardSummaryCard(
                  summary: state.summary!,
                  destinationLabel: state.selectedDestination?.label,
                  hazardsUnavailable: state.hazardsUnavailable,
                ),
              ],
            ],
            const SizedBox(height: 16),
            _SafetyAndPrivacyCard(l10n: l10n, theme: theme, colors: colors),
          ],
        ),
      ),
    );
  }
}

class _ApiKeyMissingCard extends StatelessWidget {
  const _ApiKeyMissingCard({
    required this.l10n,
    required this.theme,
    required this.colors,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: RouteSummaryScreen.apiKeyMissingCardKey,
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.key_off_outlined,
                  color: colors.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.routeSummaryApiKeyMissingTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.routeSummaryApiKeyMissingBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteHazardSummaryCard extends StatelessWidget {
  const _RouteHazardSummaryCard({
    required this.summary,
    required this.destinationLabel,
    required this.hazardsUnavailable,
  });

  final RouteHazardSummary summary;
  final String? destinationLabel;
  final bool hazardsUnavailable;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final String distanceText = summary.route.distanceKm.toStringAsFixed(1);
    final int durationMinutes = summary.route.durationMinutes.round().clamp(
      1,
      9999,
    );

    return Card(
      key: RouteSummaryScreen.summaryCardKey,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (destinationLabel != null) ...<Widget>[
              Text(
                destinationLabel!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              l10n.routeSummaryHeadline(
                summary.potholeCount,
                summary.bumpCount,
              ),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                Chip(
                  avatar: const Icon(Icons.straighten, size: 18),
                  label: Text(l10n.routeSummaryDistanceLabel(distanceText)),
                ),
                Chip(
                  avatar: const Icon(Icons.schedule, size: 18),
                  label: Text(l10n.routeSummaryDurationLabel(durationMinutes)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _MetricBadge(
                  icon: Icons.warning_amber_rounded,
                  label: l10n.routeSummaryPotholesLabel,
                  value: summary.potholeCount,
                  containerColor: colors.errorContainer,
                  foregroundColor: colors.onErrorContainer,
                ),
                _MetricBadge(
                  icon: Icons.speed_rounded,
                  label: l10n.routeSummaryBumpsLabel,
                  value: summary.bumpCount,
                  containerColor: colors.tertiaryContainer,
                  foregroundColor: colors.onTertiaryContainer,
                ),
                _MetricBadge(
                  icon: Icons.verified_outlined,
                  label: l10n.routeSummaryConfirmedLabel,
                  value: summary.confirmedCount,
                  containerColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                ),
                _MetricBadge(
                  icon: Icons.hourglass_bottom_rounded,
                  label: l10n.routeSummaryUnconfirmedLabel,
                  value: summary.unconfirmedCount,
                  containerColor: colors.surfaceContainerHighest,
                  foregroundColor: colors.onSurfaceVariant,
                ),
                _MetricBadge(
                  icon: Icons.priority_high_rounded,
                  label: l10n.routeSummarySevereLabel,
                  value: summary.severeCount,
                  containerColor: colors.errorContainer,
                  foregroundColor: colors.onErrorContainer,
                ),
              ],
            ),
            if (summary.totalCount == 0) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.routeSummaryZeroHazardsNote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (hazardsUnavailable) ...<Widget>[
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.cloud_off_outlined,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.routeSummaryHazardsOfflineNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.containerColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color containerColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: theme.textTheme.labelLarge?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyAndPrivacyCard extends StatelessWidget {
  const _SafetyAndPrivacyCard({
    required this.l10n,
    required this.theme,
    required this.colors,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.directions_car_outlined,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.routeSummarySafetyNotice,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.shield_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.routeSummaryPrivacyNotice,
                    style: theme.textTheme.bodySmall,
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
