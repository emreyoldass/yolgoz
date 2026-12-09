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
  String get homeHeadline => 'Pothole & Bump Map';

  @override
  String get homeSubtitle =>
      'Map road hazards automatically using phone sensors and community reports.';

  @override
  String get setupReadyBadge => 'Setup Ready';

  @override
  String get switchLanguageTooltip => 'Switch language';

  @override
  String get currentLanguageLabel => 'EN';

  @override
  String get plannedMapTitle => 'Map View';

  @override
  String get plannedMapSubtitle =>
      'Nearby potholes and speed bumps will appear here.';

  @override
  String get plannedReportTitle => 'Quick Report';

  @override
  String get plannedReportSubtitle =>
      'One-tap manual pothole or speed bump reporting.';

  @override
  String get plannedDetectionTitle => 'Auto Detection';

  @override
  String get plannedDetectionSubtitle =>
      'Background sensor pipeline for automatic detection.';
}
