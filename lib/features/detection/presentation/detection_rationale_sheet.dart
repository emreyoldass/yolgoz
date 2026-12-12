import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';

/// Displays an in-app explanation before requesting permissions or starting
/// automatic background hazard detection.
///
/// Returns `true` if the user explicitly confirms enabling detection, or
/// `false` if dismissed.
Future<bool> showDetectionRationaleSheet(BuildContext context) async {
  final bool? accepted = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      return const DetectionRationaleSheet();
    },
  );
  return accepted ?? false;
}

/// Modal bottom sheet explaining driving-only sensing, privacy guarantees,
/// and the persistent notification before enabling automatic detection.
class DetectionRationaleSheet extends StatelessWidget {
  /// Creates a [DetectionRationaleSheet].
  const DetectionRationaleSheet({super.key});

  /// Widget key for the primary enable button.
  static const Key enableButtonKey = Key('detection_rationale_enable_button');

  /// Widget key for the dismiss / not-now button.
  static const Key notNowButtonKey = Key('detection_rationale_not_now_button');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.sensors_rounded,
                  color: colors.onPrimaryContainer,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.detectionRationaleTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.detectionRationaleIntro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _RationaleBullet(
              icon: Icons.directions_car_outlined,
              text: l10n.detectionRationaleDrivingOnly,
            ),
            const SizedBox(height: 10),
            _RationaleBullet(
              icon: Icons.shield_outlined,
              text: l10n.detectionRationaleNoRouteHistory,
            ),
            const SizedBox(height: 10),
            _RationaleBullet(
              icon: Icons.notifications_active_outlined,
              text: l10n.detectionRationaleNotification,
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: enableButtonKey,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.detectionRationaleEnable),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: notNowButtonKey,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.detectionRationaleNotNow),
            ),
          ],
        ),
      ),
    );
  }
}

class _RationaleBullet extends StatelessWidget {
  const _RationaleBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
