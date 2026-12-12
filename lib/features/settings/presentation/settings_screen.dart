import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/alerts/presentation/alerts_providers.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';
import 'package:yolgoz/features/settings/presentation/settings_providers.dart';

/// Settings & Privacy screen with proximity alerts toggle, KVKK privacy notice,
/// and confirmed "Delete my data" action.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates a [SettingsScreen].
  const SettingsScreen({super.key});

  /// Widget key for the theme mode [SegmentedButton].
  static const Key themeSelectorKey = Key('settings_theme_selector');

  /// Widget key for the proximity alerts [SwitchListTile].
  static const Key proximityAlertsSwitchKey = Key(
    'settings_proximity_alerts_switch',
  );

  /// Widget key for the voice alerts [SwitchListTile].
  static const Key voiceAlertsSwitchKey = Key('settings_voice_alerts_switch');

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _confirmAndDeleteData() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.settingsDeleteConfirmTitle),
          content: Text(l10n.settingsDeleteConfirmBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.settingsDeleteConfirmCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.settingsDeleteConfirmAction),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final DeleteDataResult result = await ref
        .read(deleteMyDataControllerProvider.notifier)
        .deleteMyData();

    if (!mounted) {
      return;
    }

    final AppLocalizations currentL10n = AppLocalizations.of(context);
    final String message = switch (result) {
      DeleteDataSuccess() => currentL10n.settingsDeleteDataSuccess,
      DeleteDataFailure(failure: BackendUnavailableFailure()) =>
        currentL10n.settingsDeleteDataOfflineError,
      DeleteDataFailure(failure: AuthFailure()) =>
        currentL10n.settingsDeleteDataAuthError,
      DeleteDataFailure() => currentL10n.settingsDeleteDataError,
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final bool alertsEnabled = ref.watch(settingsAlertsEnabledProvider);
    final bool voiceAlertsEnabled = ref.watch(voiceAlertsEnabledProvider);
    final DeleteMyDataState deleteState = ref.watch(
      deleteMyDataControllerProvider,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.brightness_6_outlined,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.settingsThemeTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.settingsThemeSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      key: SettingsScreen.themeSelectorKey,
                      showSelectedIcon: false,
                      segments: <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          icon: const Icon(Icons.brightness_auto_outlined),
                          label: Text(l10n.themeModeSystem),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          icon: const Icon(Icons.light_mode_outlined),
                          label: Text(l10n.themeModeLight),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          icon: const Icon(Icons.dark_mode_outlined),
                          label: Text(l10n.themeModeDark),
                        ),
                      ],
                      selected: <ThemeMode>{themeMode},
                      onSelectionChanged: (Set<ThemeMode> selection) {
                        if (selection.isNotEmpty) {
                          unawaited(
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(selection.first),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    key: SettingsScreen.proximityAlertsSwitchKey,
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: Text(l10n.settingsProximityAlertsTitle),
                    subtitle: Text(l10n.settingsProximityAlertsSubtitle),
                    value: alertsEnabled,
                    onChanged: (bool value) {
                      unawaited(
                        ref
                            .read(settingsAlertsEnabledProvider.notifier)
                            .setEnabled(value),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    key: SettingsScreen.voiceAlertsSwitchKey,
                    secondary: const Icon(Icons.record_voice_over_outlined),
                    title: Text(l10n.settingsVoiceAlertsTitle),
                    subtitle: Text(l10n.settingsVoiceAlertsSubtitle),
                    value: voiceAlertsEnabled,
                    onChanged: alertsEnabled
                        ? (bool value) {
                            unawaited(
                              ref
                                  .read(voiceAlertsEnabledProvider.notifier)
                                  .setEnabled(value),
                            );
                          }
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.privacy_tip_outlined, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.settingsKvkkTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.settingsKvkkIntro,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    _PrivacyBullet(
                      icon: Icons.badge_outlined,
                      text: l10n.settingsKvkkAnonymousPoint,
                    ),
                    const SizedBox(height: 8),
                    _PrivacyBullet(
                      icon: Icons.route_outlined,
                      text: l10n.settingsKvkkNoRoutePoint,
                    ),
                    const SizedBox(height: 8),
                    _PrivacyBullet(
                      icon: Icons.cloud_done_outlined,
                      text: l10n.settingsKvkkServerRetentionPoint,
                    ),
                    const SizedBox(height: 8),
                    _PrivacyBullet(
                      icon: Icons.schedule_outlined,
                      text: l10n.settingsKvkkLocalQueuePoint,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.settingsDeleteDataTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.settingsDeleteDataDescription,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.error,
                        foregroundColor: colors.onError,
                      ),
                      onPressed: deleteState.isDeleting
                          ? null
                          : () => unawaited(_confirmAndDeleteData()),
                      icon: deleteState.isDeleting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onError,
                              ),
                            )
                          : const Icon(Icons.delete_forever_outlined),
                      label: Text(l10n.settingsDeleteDataButton),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                l10n.settingsMapAttribution,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyBullet extends StatelessWidget {
  const _PrivacyBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
      ],
    );
  }
}
