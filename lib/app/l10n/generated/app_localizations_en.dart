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
  String get hazardStatusActive => 'Confirmed (Active)';

  @override
  String hazardStatusUnconfirmed(int count) {
    return 'Pending confirmation ($count/5)';
  }

  @override
  String get hazardStatusPossiblyFixed => 'Possibly fixed';

  @override
  String get hazardSeverityMild => 'Mild';

  @override
  String get hazardSeverityModerate => 'Moderate';

  @override
  String get hazardSeveritySevere => 'Severe';

  @override
  String hazardConfidenceLabel(int percent) {
    return 'Confidence: $percent%';
  }

  @override
  String hazardConfirmationProgressLabel(int count) {
    return 'Confirmation progress: $count/5';
  }

  @override
  String get hazardUnconfirmedHint =>
      'This sign becomes active once 5 different users report it.';

  @override
  String get hazardPossiblyFixedHint =>
      'This hazard has not been re-confirmed recently.';

  @override
  String get hazardSheetCloseAction => 'Close';

  @override
  String get hazardVoteSectionLabel => 'Is this hazard still there?';

  @override
  String get hazardVoteStillThereButton => 'Still there';

  @override
  String get hazardVoteFixedButton => 'Fixed';

  @override
  String get hazardVoteOfflineHint => 'Voting is unavailable while offline.';

  @override
  String get hazardVoteStillThereSuccess =>
      'Thanks, confirmed that the hazard is still there.';

  @override
  String get hazardVoteFixedSuccess =>
      'Thanks, your repair report has been saved.';

  @override
  String get hazardVoteMarkedFixedSuccess =>
      'Thanks, this hazard has been marked as fixed.';

  @override
  String get hazardVoteFailedMessage =>
      'Could not save your vote. Please try again.';

  @override
  String get hazardVoteAuthError =>
      'Could not authenticate to vote. Please try again.';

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

  @override
  String get detectionChipOff => 'Auto Detect: Off';

  @override
  String get detectionChipActive => 'Auto Detect: Active';

  @override
  String get detectionChipPaused => 'Auto Detect: Paused';

  @override
  String get detectionChipUnsupported => 'Auto Detect: Unsupported';

  @override
  String get detectionChipTooltip =>
      'Toggle automatic pothole and speed bump detection';

  @override
  String get detectionRationaleTitle => 'Automatic Detection';

  @override
  String get detectionRationaleIntro =>
      'YolGöz can automatically detect potholes and speed bumps using phone sensors while you drive.';

  @override
  String get detectionRationaleDrivingOnly =>
      'Only runs while driving (≥ 15 km/h); pauses when stationary to save battery.';

  @override
  String get detectionRationaleNoRouteHistory =>
      'No route history or personal data is ever stored; only detected hazard points are shared.';

  @override
  String get detectionRationaleNotification =>
      'A persistent notification is shown while active for transparency.';

  @override
  String get detectionRationaleEnable => 'Enable';

  @override
  String get detectionRationaleNotNow => 'Not Now';

  @override
  String get detectionPermissionDeniedMessage =>
      'Location permission is required for automatic detection. You can continue using manual reporting.';

  @override
  String get detectionNotificationDeniedMessage =>
      'Notification permission is required for automatic detection. You can continue using manual reporting.';

  @override
  String get detectionStartFailedMessage =>
      'Could not start automatic detection. Please try again.';

  @override
  String get detectionNotificationTitle => 'YolGöz Auto Detection';

  @override
  String get detectionNotificationText =>
      'Detecting potholes and speed bumps while driving';

  @override
  String get detectionNotificationChannelName => 'YolGöz Auto Detection';

  @override
  String get fieldTestRecordStart => 'Record';

  @override
  String get fieldTestRecordStop => 'Stop Rec';

  @override
  String get fieldTestRecordTooltip =>
      'Debug field-test recorder (no coordinates)';

  @override
  String fieldTestSavedMessage(int count) {
    return 'Field test saved ($count samples)';
  }

  @override
  String proximityAlertPotholeAhead(int distance) {
    return 'Pothole ahead — $distance m';
  }

  @override
  String proximityAlertBumpAhead(int distance) {
    return 'Speed bump ahead — $distance m';
  }

  @override
  String get settingsTitle => 'Settings & Privacy';

  @override
  String get settingsTooltip => 'Settings and privacy';

  @override
  String get settingsProximityAlertsTitle => 'Proximity Alerts';

  @override
  String get settingsProximityAlertsSubtitle =>
      'Get alerted about nearby potholes and speed bumps while driving';

  @override
  String get settingsVoiceAlertsTitle => 'Voice Alerts';

  @override
  String get settingsVoiceAlertsSubtitle =>
      'Speak warnings aloud for upcoming potholes and speed bumps';

  @override
  String get voiceAlertPotholeAhead => 'Pothole ahead';

  @override
  String get voiceAlertBumpAhead => 'Speed bump ahead';

  @override
  String get settingsKvkkTitle => 'Privacy & KVKK Notice';

  @override
  String get settingsKvkkIntro =>
      'YolGöz is designed with data minimization to protect your privacy:';

  @override
  String get settingsKvkkAnonymousPoint =>
      'Uses an anonymous device ID only; no name, email, or phone number is collected.';

  @override
  String get settingsKvkkNoRoutePoint =>
      'Stores discrete hazard events only; no route history or continuous location traces are kept.';

  @override
  String get settingsKvkkServerRetentionPoint =>
      'Server-side reports are automatically deleted after 180 days.';

  @override
  String get settingsKvkkLocalQueuePoint =>
      'Local offline pending report queue is purged after 7 days.';

  @override
  String get settingsDeleteDataTitle => 'Data Management';

  @override
  String get settingsDeleteDataDescription =>
      'Permanently delete all server-side reports and votes linked to this anonymous device, as well as any local pending reports.';

  @override
  String get settingsDeleteDataButton => 'Delete My Data';

  @override
  String get settingsDeleteConfirmTitle => 'Delete Your Data?';

  @override
  String get settingsDeleteConfirmBody =>
      'This will permanently erase all server-side reports and votes associated with your anonymous device and clear the local pending queue. This action cannot be undone.';

  @override
  String get settingsDeleteConfirmCancel => 'Cancel';

  @override
  String get settingsDeleteConfirmAction => 'Yes, Delete';

  @override
  String get settingsDeleteDataSuccess => 'Your data has been deleted.';

  @override
  String get settingsDeleteDataOfflineError =>
      'Backend unavailable. Local queue cleared; please try again when online to delete server records.';

  @override
  String get settingsDeleteDataAuthError =>
      'Could not authenticate to delete data. Please try again.';

  @override
  String get settingsDeleteDataError =>
      'Could not delete your data. Please try again.';

  @override
  String get autoDetectedPotholeBanner => 'Auto-detected: Pothole added';

  @override
  String get autoDetectedBumpBanner => 'Auto-detected: Speed bump added';

  @override
  String get drawerSubtitle => 'Pothole & Speed Bump Map';

  @override
  String get drawerMapTitle => 'Map';

  @override
  String get drawerAutoDetectionTitle => 'Auto-Detection';

  @override
  String get drawerDetectionStatusOff => 'Off';

  @override
  String get drawerDetectionStatusActive => 'Active';

  @override
  String get drawerDetectionStatusPaused => 'Paused';

  @override
  String get drawerDetectionStatusUnsupported => 'Unsupported';

  @override
  String drawerDetectionSummary(String status, int count) {
    return '$status · This session: $count';
  }

  @override
  String get drawerReportQueueTitle => 'Report Queue';

  @override
  String drawerReportQueueSummary(int pending, int uploaded) {
    return 'Pending: $pending · Uploaded: $uploaded';
  }

  @override
  String get drawerSyncNowAction => 'Sync now';

  @override
  String get drawerSyncingLabel => 'Syncing...';

  @override
  String get drawerSettingsTitle => 'Settings & Privacy (KVKK)';

  @override
  String get drawerLanguageTitle => 'Language (TR / EN)';

  @override
  String get drawerSectionDriving => 'Driving';

  @override
  String get drawerSectionData => 'Data';

  @override
  String get drawerSectionApp => 'App';

  @override
  String get drawerThemeTitle => 'Theme';

  @override
  String get settingsThemeTitle => 'Theme';

  @override
  String get settingsThemeSubtitle => 'Choose dark theme for night driving';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get settingsMapAttribution =>
      'Map data: © OpenStreetMap contributors · OpenFreeMap';

  @override
  String get mapPinReportTitle => 'What\'s at this location?';

  @override
  String get mapPinReportSubtitle => 'Report a hazard at the pinned location.';

  @override
  String get mapPinReportCancel => 'Cancel';

  @override
  String get drawerRoadQualityTitle => 'Area Road Quality';

  @override
  String get roadQualitySheetTitle => 'Area Road Quality';

  @override
  String get roadQualitySheetSubtitle =>
      'Based on hazards in the visible map area';

  @override
  String get roadQualityScoreLabel => 'Road Quality Score';

  @override
  String roadQualityScoreOutOf(int score) {
    return '$score / 100';
  }

  @override
  String get roadQualityGradeGood => 'Good';

  @override
  String get roadQualityGradeFair => 'Fair';

  @override
  String get roadQualityGradePoor => 'Poor';

  @override
  String get roadQualityMetricPotholes => 'Potholes';

  @override
  String get roadQualityMetricBumps => 'Speed Bumps';

  @override
  String get roadQualityMetricConfirmed => 'Confirmed';

  @override
  String get roadQualityMetricUnconfirmed => 'Pending';

  @override
  String get roadQualityMetricSevere => 'Severe';

  @override
  String get roadQualityMetricTotal => 'Total';

  @override
  String get roadQualityEmptyTitle => 'No hazards in this area';

  @override
  String get roadQualityEmptyMessage =>
      'No potholes or speed bumps are currently loaded in the visible map area. Zoom in or pan the map to inspect another area.';

  @override
  String get roadQualityAnonymousNote =>
      'Calculated locally from anonymous hazards in view; no route or personal data is stored.';

  @override
  String get drawerRouteSummaryTitle => 'Route Hazard Summary';

  @override
  String get routeSummaryTitle => 'Route Hazard Summary';

  @override
  String get routeSummaryOriginCurrent => 'Start: Your current location';

  @override
  String get routeSummaryOriginMapCenter => 'Start: Map center';

  @override
  String get routeSummaryUseMyLocationAction => 'My location';

  @override
  String get routeSummaryDestinationLabel => 'Search destination';

  @override
  String get routeSummaryDestinationHint => 'e.g. Kadıköy, Taksim, Ankara...';

  @override
  String get routeSummarySearchAction => 'Search';

  @override
  String get routeSummaryNoSuggestions => 'No matching places found.';

  @override
  String routeSummaryHeadline(int potholes, int bumps) {
    return '$potholes potholes, $bumps speed bumps on this route';
  }

  @override
  String get routeSummaryZeroHazardsNote =>
      'No recorded hazards found along this route.';

  @override
  String routeSummaryDistanceLabel(String km) {
    return '$km km';
  }

  @override
  String routeSummaryDurationLabel(int minutes) {
    return '$minutes min';
  }

  @override
  String get routeSummaryPotholesLabel => 'Potholes';

  @override
  String get routeSummaryBumpsLabel => 'Speed Bumps';

  @override
  String get routeSummaryConfirmedLabel => 'Confirmed';

  @override
  String get routeSummaryUnconfirmedLabel => 'Pending';

  @override
  String get routeSummarySevereLabel => 'Severe';

  @override
  String get routeSummaryApiKeyMissingTitle => 'Route service not configured';

  @override
  String get routeSummaryApiKeyMissingBody =>
      'To use route hazard summary, add a free OpenRouteService API key (ORS_API_KEY) to env/dev.json.';

  @override
  String get routeSummaryErrorRateLimit =>
      'Free route quota reached. Please try again shortly.';

  @override
  String get routeSummaryErrorNetwork =>
      'Could not reach route service. Check your internet connection.';

  @override
  String get routeSummaryErrorGeneric =>
      'Could not analyze route. Please try again.';

  @override
  String get routeSummaryHazardsOfflineNote =>
      'Hazard backend is offline; hazards along this route may be incomplete.';

  @override
  String get routeSummarySafetyNotice =>
      'Driver safety: Only check route summaries while parked.';

  @override
  String get routeSummaryPrivacyNotice =>
      'Privacy: Origin, destination, and route are processed in RAM only and are never saved to disk or servers.';
}
