import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

/// Opens a compact bottom sheet allowing the user to pick a hazard type at a
/// long-pressed map location.
///
/// Returns the selected [HazardType], or `null` if cancelled/dismissed.
Future<HazardType?> showMapPinReportSheet(BuildContext context) {
  return showModalBottomSheet<HazardType>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      return const MapPinReportSheet();
    },
  );
}

/// Compact modal bottom sheet for reporting a hazard at a pinned map location.
class MapPinReportSheet extends StatelessWidget {
  /// Creates a [MapPinReportSheet].
  const MapPinReportSheet({super.key});

  /// Widget key for the pothole choice button.
  static const Key potholeButtonKey = Key('map_pin_report_pothole_button');

  /// Widget key for the speed bump choice button.
  static const Key bumpButtonKey = Key('map_pin_report_bump_button');

  /// Widget key for the cancel button.
  static const Key cancelButtonKey = Key('map_pin_report_cancel_button');

  static const Color _potholeButtonColor = Color(0xFFC62828);
  static const Color _bumpButtonColor = Color(0xFFE65100);
  static const String _potholeAssetPath = 'assets/icons/hazard_pothole.png';
  static const String _bumpAssetPath = 'assets/icons/hazard_bump.png';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.mapPinReportTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.mapPinReportSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: _PinReportChoiceButton(
                    key: potholeButtonKey,
                    assetPath: _potholeAssetPath,
                    fallbackIcon: Icons.warning_rounded,
                    label: l10n.reportPotholeButton,
                    backgroundColor: _potholeButtonColor,
                    onTap: () => Navigator.of(context).pop(HazardType.pothole),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PinReportChoiceButton(
                    key: bumpButtonKey,
                    assetPath: _bumpAssetPath,
                    fallbackIcon: Icons.terrain_rounded,
                    label: l10n.reportBumpButton,
                    backgroundColor: _bumpButtonColor,
                    onTap: () => Navigator.of(context).pop(HazardType.bump),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextButton(
              key: cancelButtonKey,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.mapPinReportCancel),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinReportChoiceButton extends StatelessWidget {
  const _PinReportChoiceButton({
    required this.assetPath,
    required this.fallbackIcon,
    required this.label,
    required this.backgroundColor,
    required this.onTap,
    super.key,
  });

  final String assetPath;
  final IconData fallbackIcon;
  final String label;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: backgroundColor,
        elevation: 2,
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
                  Image.asset(
                    assetPath,
                    width: 32,
                    height: 32,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) {
                      return Icon(fallbackIcon, size: 28, color: Colors.white);
                    },
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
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
