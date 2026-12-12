import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';
import 'package:yolgoz/features/settings/presentation/settings_providers.dart';

/// Settings & Privacy screen with proximity alerts toggle, KVKK privacy notice,
/// and confirmed "Delete my data" action.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates a [SettingsScreen].
  const SettingsScreen({super.key});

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
    final bool alertsEnabled = ref.watch(settingsAlertsEnabledProvider);
    final DeleteMyDataState deleteState = ref.watch(
      deleteMyDataControllerProvider,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: SwitchListTile(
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
        ],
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
