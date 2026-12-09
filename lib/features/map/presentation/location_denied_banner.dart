import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';

/// Compact non-blocking banner shown when location permission is denied.
class LocationDeniedBanner extends StatelessWidget {
  /// Creates a [LocationDeniedBanner].
  const LocationDeniedBanner({required this.onOpenSettings, super.key});

  /// Invoked when the user taps the settings action button.
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.location_off_outlined,
              size: 20,
              color: colors.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.locationDeniedBannerMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                foregroundColor: colors.onSecondaryContainer,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(l10n.locationOpenSettingsAction),
            ),
          ],
        ),
      ),
    );
  }
}
