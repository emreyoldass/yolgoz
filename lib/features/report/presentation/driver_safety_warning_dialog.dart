import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';

/// Displays the one-time driver-safety warning dialog before the first manual report.
///
/// Returns `true` when the user confirms with "Anladım" / "I Understand".
Future<bool> showDriverSafetyWarningDialog(BuildContext context) async {
  final bool? acknowledged = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return const DriverSafetyWarningDialog();
    },
  );
  return acknowledged ?? false;
}

/// One-time safety dialog reminding drivers not to report while moving.
class DriverSafetyWarningDialog extends StatelessWidget {
  /// Creates a [DriverSafetyWarningDialog].
  const DriverSafetyWarningDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return AlertDialog(
      icon: Icon(
        Icons.health_and_safety_outlined,
        size: 36,
        color: colors.primary,
      ),
      title: Text(l10n.driverSafetyWarningTitle),
      content: Text(
        l10n.driverSafetyWarningBody,
        style: theme.textTheme.bodyMedium,
      ),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.driverSafetyWarningConfirm),
        ),
      ],
    );
  }
}
