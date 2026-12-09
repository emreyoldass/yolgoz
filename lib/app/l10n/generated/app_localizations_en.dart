// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'YolGöz';

  @override
  String get switchLanguageTooltip => 'Switch language';

  @override
  String get currentLanguageLabel => 'EN';

  @override
  String get locationRationaleTitle => 'Location for Nearby Hazards';

  @override
  String get locationRationaleBody =>
      'Your location is used only to show nearby potholes and speed bumps. It is never stored as a route, and you can still use the map without granting permission.';

  @override
  String get locationRationaleAllow => 'Allow Location';

  @override
  String get locationRationaleLater => 'Not Now';

  @override
  String get locationDeniedBannerMessage =>
      'Location access is off. You can still browse the map.';

  @override
  String get locationOpenSettingsAction => 'Open Settings';

  @override
  String get myLocationTooltip => 'Center on my location';

  @override
  String get locationServiceDisabledMessage =>
      'Location services are off. Turn on GPS to find your location.';

  @override
  String get locationUnavailableMessage =>
      'Could not get your location right now. Please try again.';

  @override
  String get offlineModeChipLabel => 'Offline';

  @override
  String get offlineModeTooltip =>
      'Backend unavailable. Map is running in offline mode.';

  @override
  String get hazardTypePothole => 'Pothole';

  @override
  String get hazardTypeBump => 'Speed Bump';

  @override
  String get hazardStatusActive => 'Active';

  @override
  String get hazardStatusPossiblyFixed => 'Possibly fixed';

  @override
  String hazardConfidenceLabel(int percent) {
    return 'Confidence: $percent%';
  }

  @override
  String get hazardPossiblyFixedHint =>
      'This hazard has not been re-confirmed recently.';

  @override
  String get hazardSheetCloseAction => 'Close';

  @override
  String get reportPotholeButton => 'Report Pothole';

  @override
  String get reportBumpButton => 'Report Bump';

  @override
  String get driverSafetyWarningTitle => 'Driver Safety Warning';

  @override
  String get driverSafetyWarningBody =>
      'Do not use your phone while driving. Report only when stopped, or ask a passenger to report.';

  @override
  String get driverSafetyWarningConfirm => 'I Understand';

  @override
  String get manualReportPotholeSuccess => 'Pothole reported';

  @override
  String get manualReportBumpSuccess => 'Speed bump reported';

  @override
  String get manualReportUndoAction => 'Undo';

  @override
  String get manualReportUndoneMessage => 'Report undone';

  @override
  String get manualReportLocationRequiredHint =>
      'Location is needed to report. Tap to enable.';

  @override
  String get manualReportThrottledMessage =>
      'Same hazard cannot be reported again within 10 seconds.';

  @override
  String get manualReportFailedMessage =>
      'Could not save report. Please try again.';
}
