import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'YolGöz'**
  String get appTitle;

  /// No description provided for @switchLanguageTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Dili değiştir'**
  String get switchLanguageTooltip;

  /// No description provided for @currentLanguageLabel.
  ///
  /// In tr, this message translates to:
  /// **'TR'**
  String get currentLanguageLabel;

  /// No description provided for @locationRationaleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakındaki Tehlikeler İçin Konum'**
  String get locationRationaleTitle;

  /// No description provided for @locationRationaleBody.
  ///
  /// In tr, this message translates to:
  /// **'Konumunuz yalnızca yakınınızdaki çukur ve tümsekleri göstermek için kullanılır. Rota geçmişi olarak asla kaydedilmez; konum izni olmadan da haritayı kullanabilirsiniz.'**
  String get locationRationaleBody;

  /// No description provided for @locationRationaleAllow.
  ///
  /// In tr, this message translates to:
  /// **'Konuma İzin Ver'**
  String get locationRationaleAllow;

  /// No description provided for @locationRationaleLater.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi Değil'**
  String get locationRationaleLater;

  /// No description provided for @locationDeniedBannerMessage.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni kapalı. Haritayı manuel kullanabilirsiniz.'**
  String get locationDeniedBannerMessage;

  /// No description provided for @locationOpenSettingsAction.
  ///
  /// In tr, this message translates to:
  /// **'Ayarları Aç'**
  String get locationOpenSettingsAction;

  /// No description provided for @myLocationTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Konumuma git'**
  String get myLocationTooltip;

  /// No description provided for @locationServiceDisabledMessage.
  ///
  /// In tr, this message translates to:
  /// **'Konum servisleri kapalı. Konumunuzu görmek için GPS\'i açın.'**
  String get locationServiceDisabledMessage;

  /// No description provided for @locationUnavailableMessage.
  ///
  /// In tr, this message translates to:
  /// **'Şu anda konum alınamadı. Tekrar deneyin.'**
  String get locationUnavailableMessage;

  /// No description provided for @offlineModeChipLabel.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı'**
  String get offlineModeChipLabel;

  /// No description provided for @offlineModeTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamıyor. Harita çevrimdışı modda.'**
  String get offlineModeTooltip;

  /// No description provided for @hazardTypePothole.
  ///
  /// In tr, this message translates to:
  /// **'Çukur'**
  String get hazardTypePothole;

  /// No description provided for @hazardTypeBump.
  ///
  /// In tr, this message translates to:
  /// **'Tümsek'**
  String get hazardTypeBump;

  /// No description provided for @hazardStatusActive.
  ///
  /// In tr, this message translates to:
  /// **'Onaylı (Aktif)'**
  String get hazardStatusActive;

  /// No description provided for @hazardStatusUnconfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Onay bekliyor ({count}/5)'**
  String hazardStatusUnconfirmed(int count);

  /// No description provided for @hazardStatusPossiblyFixed.
  ///
  /// In tr, this message translates to:
  /// **'Onarılmış olabilir'**
  String get hazardStatusPossiblyFixed;

  /// No description provided for @hazardSeverityMild.
  ///
  /// In tr, this message translates to:
  /// **'Hafif'**
  String get hazardSeverityMild;

  /// No description provided for @hazardSeverityModerate.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get hazardSeverityModerate;

  /// No description provided for @hazardSeveritySevere.
  ///
  /// In tr, this message translates to:
  /// **'Derin'**
  String get hazardSeveritySevere;

  /// No description provided for @hazardConfidenceLabel.
  ///
  /// In tr, this message translates to:
  /// **'Güven: %{percent}'**
  String hazardConfidenceLabel(int percent);

  /// No description provided for @hazardConfirmationProgressLabel.
  ///
  /// In tr, this message translates to:
  /// **'Onay ilerlemesi: {count}/5'**
  String hazardConfirmationProgressLabel(int count);

  /// No description provided for @hazardUnconfirmedHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu levha 5 farklı kullanıcı bildirdiğinde aktifleşir.'**
  String get hazardUnconfirmedHint;

  /// No description provided for @hazardPossiblyFixedHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu tehlike uzun süredir yeniden doğrulanmadı.'**
  String get hazardPossiblyFixedHint;

  /// No description provided for @hazardSheetCloseAction.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get hazardSheetCloseAction;

  /// No description provided for @hazardVoteSectionLabel.
  ///
  /// In tr, this message translates to:
  /// **'Bu tehlike hâlâ orada mı?'**
  String get hazardVoteSectionLabel;

  /// No description provided for @hazardVoteStillThereButton.
  ///
  /// In tr, this message translates to:
  /// **'Hâlâ orada'**
  String get hazardVoteStillThereButton;

  /// No description provided for @hazardVoteFixedButton.
  ///
  /// In tr, this message translates to:
  /// **'Onarıldı'**
  String get hazardVoteFixedButton;

  /// No description provided for @hazardVoteOfflineHint.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı modda oylama yapılamaz.'**
  String get hazardVoteOfflineHint;

  /// No description provided for @hazardVoteStillThereSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Teşekkürler, tehlikenin hâlâ orada olduğu kaydedildi.'**
  String get hazardVoteStillThereSuccess;

  /// No description provided for @hazardVoteFixedSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Teşekkürler, onarıldı bildiriminiz kaydedildi.'**
  String get hazardVoteFixedSuccess;

  /// No description provided for @hazardVoteMarkedFixedSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Teşekkürler, tehlike onarıldı olarak işaretlendi.'**
  String get hazardVoteMarkedFixedSuccess;

  /// No description provided for @hazardVoteFailedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Oyunuz kaydedilemedi. Lütfen tekrar deneyin.'**
  String get hazardVoteFailedMessage;

  /// No description provided for @hazardVoteAuthError.
  ///
  /// In tr, this message translates to:
  /// **'Oylama için oturum açılamadı. Lütfen tekrar deneyin.'**
  String get hazardVoteAuthError;

  /// No description provided for @reportPotholeButton.
  ///
  /// In tr, this message translates to:
  /// **'Çukur Bildir'**
  String get reportPotholeButton;

  /// No description provided for @reportBumpButton.
  ///
  /// In tr, this message translates to:
  /// **'Tümsek Bildir'**
  String get reportBumpButton;

  /// No description provided for @driverSafetyWarningTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş Güvenliği Uyarısı'**
  String get driverSafetyWarningTitle;

  /// No description provided for @driverSafetyWarningBody.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş sırasında telefonunuzu kullanmayın. Bildirimi yalnızca araç dururken yapın veya bir yolcudan yapmasını isteyin.'**
  String get driverSafetyWarningBody;

  /// No description provided for @driverSafetyWarningConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Anladım'**
  String get driverSafetyWarningConfirm;

  /// No description provided for @manualReportPotholeSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Çukur bildirildi'**
  String get manualReportPotholeSuccess;

  /// No description provided for @manualReportBumpSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Tümsek bildirildi'**
  String get manualReportBumpSuccess;

  /// No description provided for @manualReportUndoAction.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get manualReportUndoAction;

  /// No description provided for @manualReportUndoneMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim geri alındı'**
  String get manualReportUndoneMessage;

  /// No description provided for @manualReportLocationRequiredHint.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim için konum gerekli. İzin vermek için dokunun.'**
  String get manualReportLocationRequiredHint;

  /// No description provided for @manualReportThrottledMessage.
  ///
  /// In tr, this message translates to:
  /// **'Aynı tehlike 10 saniye içinde tekrar bildirilemez.'**
  String get manualReportThrottledMessage;

  /// No description provided for @manualReportFailedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim kaydedilemedi. Tekrar deneyin.'**
  String get manualReportFailedMessage;

  /// No description provided for @detectionChipOff.
  ///
  /// In tr, this message translates to:
  /// **'Oto Algılama: Kapalı'**
  String get detectionChipOff;

  /// No description provided for @detectionChipActive.
  ///
  /// In tr, this message translates to:
  /// **'Oto Algılama: Aktif'**
  String get detectionChipActive;

  /// No description provided for @detectionChipPaused.
  ///
  /// In tr, this message translates to:
  /// **'Oto Algılama: Beklemede'**
  String get detectionChipPaused;

  /// No description provided for @detectionChipUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Oto Algılama: Desteklenmiyor'**
  String get detectionChipUnsupported;

  /// No description provided for @detectionChipTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik çukur ve tümsek algılamayı aç veya kapat'**
  String get detectionChipTooltip;

  /// No description provided for @detectionRationaleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik Algılama'**
  String get detectionRationaleTitle;

  /// No description provided for @detectionRationaleIntro.
  ///
  /// In tr, this message translates to:
  /// **'YolGöz, sürüş sırasında telefon sensörleriyle çukur ve tümsekleri otomatik olarak algılayabilir.'**
  String get detectionRationaleIntro;

  /// No description provided for @detectionRationaleDrivingOnly.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca sürüş sırasında (≥ 15 km/s) çalışır; araç durduğunda pil tasarrufu için beklemeye geçer.'**
  String get detectionRationaleDrivingOnly;

  /// No description provided for @detectionRationaleNoRouteHistory.
  ///
  /// In tr, this message translates to:
  /// **'Rota geçmişi veya kişisel veri asla kaydedilmez; yalnızca algılanan tehlike noktaları paylaşılır.'**
  String get detectionRationaleNoRouteHistory;

  /// No description provided for @detectionRationaleNotification.
  ///
  /// In tr, this message translates to:
  /// **'Aktif olduğu sürece şeffaflık için kalıcı bir bildirim gösterilir.'**
  String get detectionRationaleNotification;

  /// No description provided for @detectionRationaleEnable.
  ///
  /// In tr, this message translates to:
  /// **'Etkinleştir'**
  String get detectionRationaleEnable;

  /// No description provided for @detectionRationaleNotNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi Değil'**
  String get detectionRationaleNotNow;

  /// No description provided for @detectionPermissionDeniedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik algılama için konum izni gerekli. Manuel bildirim kullanmaya devam edebilirsiniz.'**
  String get detectionPermissionDeniedMessage;

  /// No description provided for @detectionNotificationDeniedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik algılama için bildirim izni gerekli. Manuel bildirim kullanmaya devam edebilirsiniz.'**
  String get detectionNotificationDeniedMessage;

  /// No description provided for @detectionStartFailedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik algılama başlatılamadı. Tekrar deneyin.'**
  String get detectionStartFailedMessage;

  /// No description provided for @detectionNotificationTitle.
  ///
  /// In tr, this message translates to:
  /// **'YolGöz Otomatik Algılama'**
  String get detectionNotificationTitle;

  /// No description provided for @detectionNotificationText.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş sırasında çukur ve tümsekler algılanıyor'**
  String get detectionNotificationText;

  /// No description provided for @detectionNotificationChannelName.
  ///
  /// In tr, this message translates to:
  /// **'YolGöz Otomatik Algılama'**
  String get detectionNotificationChannelName;

  /// No description provided for @fieldTestRecordStart.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt'**
  String get fieldTestRecordStart;

  /// No description provided for @fieldTestRecordStop.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı Durdur'**
  String get fieldTestRecordStop;

  /// No description provided for @fieldTestRecordTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Hata ayıklama saha testi kaydı (konumsuz)'**
  String get fieldTestRecordTooltip;

  /// No description provided for @fieldTestSavedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Saha testi kaydedildi ({count} örnek)'**
  String fieldTestSavedMessage(int count);

  /// No description provided for @proximityAlertPotholeAhead.
  ///
  /// In tr, this message translates to:
  /// **'İleride Çukur — {distance} m'**
  String proximityAlertPotholeAhead(int distance);

  /// No description provided for @proximityAlertBumpAhead.
  ///
  /// In tr, this message translates to:
  /// **'İleride Tümsek — {distance} m'**
  String proximityAlertBumpAhead(int distance);

  /// No description provided for @settingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar ve Gizlilik'**
  String get settingsTitle;

  /// No description provided for @settingsTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar ve gizlilik'**
  String get settingsTooltip;

  /// No description provided for @settingsProximityAlertsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yaklaşma Uyarıları'**
  String get settingsProximityAlertsTitle;

  /// No description provided for @settingsProximityAlertsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş sırasında yakındaki çukur ve tümsekler için uyarı al'**
  String get settingsProximityAlertsSubtitle;

  /// No description provided for @settingsVoiceAlertsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sesli Uyarılar'**
  String get settingsVoiceAlertsTitle;

  /// No description provided for @settingsVoiceAlertsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Yaklaşan çukur ve tümsekleri sesli olarak bildir'**
  String get settingsVoiceAlertsSubtitle;

  /// No description provided for @voiceAlertPotholeAhead.
  ///
  /// In tr, this message translates to:
  /// **'İleride çukur var'**
  String get voiceAlertPotholeAhead;

  /// No description provided for @voiceAlertBumpAhead.
  ///
  /// In tr, this message translates to:
  /// **'İleride tümsek var'**
  String get voiceAlertBumpAhead;

  /// No description provided for @settingsKvkkTitle.
  ///
  /// In tr, this message translates to:
  /// **'KVKK ve Gizlilik Bildirimi'**
  String get settingsKvkkTitle;

  /// No description provided for @settingsKvkkIntro.
  ///
  /// In tr, this message translates to:
  /// **'YolGöz gizliliğinizi korumak üzere minimum veri ilkesiyle tasarlanmıştır:'**
  String get settingsKvkkIntro;

  /// No description provided for @settingsKvkkAnonymousPoint.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca anonim cihaz kimliği kullanılır; ad, e-posta veya telefon numarası toplanmaz.'**
  String get settingsKvkkAnonymousPoint;

  /// No description provided for @settingsKvkkNoRoutePoint.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca tekil tehlike bildirimleri kaydedilir; rota geçmişi veya sürekli konum izi tutulmaz.'**
  String get settingsKvkkNoRoutePoint;

  /// No description provided for @settingsKvkkServerRetentionPoint.
  ///
  /// In tr, this message translates to:
  /// **'Sunucudaki bildirimler 180 gün sonra otomatik olarak silinir.'**
  String get settingsKvkkServerRetentionPoint;

  /// No description provided for @settingsKvkkLocalQueuePoint.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı bekleyen yerel bildirim kuyruğu en fazla 7 gün saklanır.'**
  String get settingsKvkkLocalQueuePoint;

  /// No description provided for @settingsDeleteDataTitle.
  ///
  /// In tr, this message translates to:
  /// **'Veri Yönetimi'**
  String get settingsDeleteDataTitle;

  /// No description provided for @settingsDeleteDataDescription.
  ///
  /// In tr, this message translates to:
  /// **'Bu anonim cihaza ait sunucudaki tüm bildirimlerinizi, oylarınızı ve cihazdaki bekleyen kuyruğu kalıcı olarak silebilirsiniz.'**
  String get settingsDeleteDataDescription;

  /// No description provided for @settingsDeleteDataButton.
  ///
  /// In tr, this message translates to:
  /// **'Verilerimi Sil'**
  String get settingsDeleteDataButton;

  /// No description provided for @settingsDeleteConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Verileriniz Silinsin mi?'**
  String get settingsDeleteConfirmTitle;

  /// No description provided for @settingsDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem anonim cihazınıza ait sunucudaki tüm bildirimleri, oyları ve yerel bekleyen kuyruğu kalıcı olarak siler. Bu işlem geri alınamaz.'**
  String get settingsDeleteConfirmBody;

  /// No description provided for @settingsDeleteConfirmCancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get settingsDeleteConfirmCancel;

  /// No description provided for @settingsDeleteConfirmAction.
  ///
  /// In tr, this message translates to:
  /// **'Evet, Sil'**
  String get settingsDeleteConfirmAction;

  /// No description provided for @settingsDeleteDataSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Verileriniz başarıyla silindi.'**
  String get settingsDeleteDataSuccess;

  /// No description provided for @settingsDeleteDataOfflineError.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamadı. Yerel kuyruk temizlendi; sunucu verilerini silmek için çevrimiçi olduğunuzda tekrar deneyin.'**
  String get settingsDeleteDataOfflineError;

  /// No description provided for @settingsDeleteDataAuthError.
  ///
  /// In tr, this message translates to:
  /// **'Verileri silmek için oturum doğrulanamadı. Lütfen tekrar deneyin.'**
  String get settingsDeleteDataAuthError;

  /// No description provided for @settingsDeleteDataError.
  ///
  /// In tr, this message translates to:
  /// **'Verileriniz silinirken bir hata oluştu. Lütfen tekrar deneyin.'**
  String get settingsDeleteDataError;

  /// No description provided for @autoDetectedPotholeBanner.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik algılandı: Çukur eklendi'**
  String get autoDetectedPotholeBanner;

  /// No description provided for @autoDetectedBumpBanner.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik algılandı: Tümsek eklendi'**
  String get autoDetectedBumpBanner;

  /// No description provided for @drawerSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Çukur ve Tümsek Haritası'**
  String get drawerSubtitle;

  /// No description provided for @drawerMapTitle.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get drawerMapTitle;

  /// No description provided for @drawerAutoDetectionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik Algılama'**
  String get drawerAutoDetectionTitle;

  /// No description provided for @drawerDetectionStatusOff.
  ///
  /// In tr, this message translates to:
  /// **'Kapalı'**
  String get drawerDetectionStatusOff;

  /// No description provided for @drawerDetectionStatusActive.
  ///
  /// In tr, this message translates to:
  /// **'Aktif'**
  String get drawerDetectionStatusActive;

  /// No description provided for @drawerDetectionStatusPaused.
  ///
  /// In tr, this message translates to:
  /// **'Beklemede'**
  String get drawerDetectionStatusPaused;

  /// No description provided for @drawerDetectionStatusUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Desteklenmiyor'**
  String get drawerDetectionStatusUnsupported;

  /// No description provided for @drawerDetectionSummary.
  ///
  /// In tr, this message translates to:
  /// **'{status} · Bu oturumda: {count}'**
  String drawerDetectionSummary(String status, int count);

  /// No description provided for @drawerReportQueueTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim Kuyruğu'**
  String get drawerReportQueueTitle;

  /// No description provided for @drawerReportQueueSummary.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen: {pending} · Gönderilen: {uploaded}'**
  String drawerReportQueueSummary(int pending, int uploaded);

  /// No description provided for @drawerSyncNowAction.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi senkronize et'**
  String get drawerSyncNowAction;

  /// No description provided for @drawerSyncingLabel.
  ///
  /// In tr, this message translates to:
  /// **'Senkronize ediliyor...'**
  String get drawerSyncingLabel;

  /// No description provided for @drawerSettingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar ve Gizlilik (KVKK)'**
  String get drawerSettingsTitle;

  /// No description provided for @drawerLanguageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Dil (TR / EN)'**
  String get drawerLanguageTitle;

  /// No description provided for @drawerSectionDriving.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş'**
  String get drawerSectionDriving;

  /// No description provided for @drawerSectionData.
  ///
  /// In tr, this message translates to:
  /// **'Veri'**
  String get drawerSectionData;

  /// No description provided for @drawerSectionApp.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama'**
  String get drawerSectionApp;

  /// No description provided for @drawerThemeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get drawerThemeTitle;

  /// No description provided for @settingsThemeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get settingsThemeTitle;

  /// No description provided for @settingsThemeSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Gece sürüşü için koyu tema seçebilirsiniz'**
  String get settingsThemeSubtitle;

  /// No description provided for @themeModeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeModeDark;

  /// No description provided for @settingsMapAttribution.
  ///
  /// In tr, this message translates to:
  /// **'Harita verisi: © OpenStreetMap katkıda bulunanları · OpenFreeMap'**
  String get settingsMapAttribution;

  /// No description provided for @mapPinReportTitle.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen noktada ne var?'**
  String get mapPinReportTitle;

  /// No description provided for @mapPinReportSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Uzun basarak seçtiğiniz noktaya bildirim ekleyin.'**
  String get mapPinReportSubtitle;

  /// No description provided for @mapPinReportCancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get mapPinReportCancel;

  /// No description provided for @drawerRoadQualityTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bölge Yol Kalitesi'**
  String get drawerRoadQualityTitle;

  /// No description provided for @roadQualitySheetTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bölge Yol Kalitesi'**
  String get roadQualitySheetTitle;

  /// No description provided for @roadQualitySheetSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Görünür harita alanındaki tehlikelere göre'**
  String get roadQualitySheetSubtitle;

  /// No description provided for @roadQualityScoreLabel.
  ///
  /// In tr, this message translates to:
  /// **'Yol Kalite Puanı'**
  String get roadQualityScoreLabel;

  /// No description provided for @roadQualityScoreOutOf.
  ///
  /// In tr, this message translates to:
  /// **'{score} / 100'**
  String roadQualityScoreOutOf(int score);

  /// No description provided for @roadQualityGradeGood.
  ///
  /// In tr, this message translates to:
  /// **'İyi'**
  String get roadQualityGradeGood;

  /// No description provided for @roadQualityGradeFair.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get roadQualityGradeFair;

  /// No description provided for @roadQualityGradePoor.
  ///
  /// In tr, this message translates to:
  /// **'Bozuk'**
  String get roadQualityGradePoor;

  /// No description provided for @roadQualityMetricPotholes.
  ///
  /// In tr, this message translates to:
  /// **'Çukur'**
  String get roadQualityMetricPotholes;

  /// No description provided for @roadQualityMetricBumps.
  ///
  /// In tr, this message translates to:
  /// **'Tümsek'**
  String get roadQualityMetricBumps;

  /// No description provided for @roadQualityMetricConfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Onaylı'**
  String get roadQualityMetricConfirmed;

  /// No description provided for @roadQualityMetricUnconfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Onay bekleyen'**
  String get roadQualityMetricUnconfirmed;

  /// No description provided for @roadQualityMetricSevere.
  ///
  /// In tr, this message translates to:
  /// **'Derin'**
  String get roadQualityMetricSevere;

  /// No description provided for @roadQualityMetricTotal.
  ///
  /// In tr, this message translates to:
  /// **'Toplam'**
  String get roadQualityMetricTotal;

  /// No description provided for @roadQualityEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu alanda kayıtlı tehlike yok'**
  String get roadQualityEmptyTitle;

  /// No description provided for @roadQualityEmptyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Görünür harita alanında henüz çukur veya tümsek kaydı bulunmuyor. Haritayı yakınlaştırıp kaydırarak diğer bölgeleri inceleyebilirsiniz.'**
  String get roadQualityEmptyMessage;

  /// No description provided for @roadQualityAnonymousNote.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca görünür alandaki anonim tehlike kayıtlarından hesaplanır; rota veya kişisel veri tutulmaz.'**
  String get roadQualityAnonymousNote;

  /// No description provided for @drawerRouteSummaryTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rota Çukur Özeti'**
  String get drawerRouteSummaryTitle;

  /// No description provided for @routeSummaryTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rota Çukur Özeti'**
  String get routeSummaryTitle;

  /// No description provided for @routeSummaryOriginCurrent.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç: Mevcut konumunuz'**
  String get routeSummaryOriginCurrent;

  /// No description provided for @routeSummaryOriginMapCenter.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç: Harita merkezi'**
  String get routeSummaryOriginMapCenter;

  /// No description provided for @routeSummaryUseMyLocationAction.
  ///
  /// In tr, this message translates to:
  /// **'Konumum'**
  String get routeSummaryUseMyLocationAction;

  /// No description provided for @routeSummaryDestinationLabel.
  ///
  /// In tr, this message translates to:
  /// **'Varış noktası ara'**
  String get routeSummaryDestinationLabel;

  /// No description provided for @routeSummaryDestinationHint.
  ///
  /// In tr, this message translates to:
  /// **'Örn. Kadıköy, Taksim, Ankara...'**
  String get routeSummaryDestinationHint;

  /// No description provided for @routeSummarySearchAction.
  ///
  /// In tr, this message translates to:
  /// **'Ara'**
  String get routeSummarySearchAction;

  /// No description provided for @routeSummaryNoSuggestions.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen yer bulunamadı.'**
  String get routeSummaryNoSuggestions;

  /// No description provided for @routeSummaryHeadline.
  ///
  /// In tr, this message translates to:
  /// **'Bu rotada {potholes} çukur, {bumps} tümsek var'**
  String routeSummaryHeadline(int potholes, int bumps);

  /// No description provided for @routeSummaryZeroHazardsNote.
  ///
  /// In tr, this message translates to:
  /// **'Bu rota boyunca kayıtlı tehlike bulunmadı.'**
  String get routeSummaryZeroHazardsNote;

  /// No description provided for @routeSummaryDistanceLabel.
  ///
  /// In tr, this message translates to:
  /// **'{km} km'**
  String routeSummaryDistanceLabel(String km);

  /// No description provided for @routeSummaryDurationLabel.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String routeSummaryDurationLabel(int minutes);

  /// No description provided for @routeSummaryPotholesLabel.
  ///
  /// In tr, this message translates to:
  /// **'Çukur'**
  String get routeSummaryPotholesLabel;

  /// No description provided for @routeSummaryBumpsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tümsek'**
  String get routeSummaryBumpsLabel;

  /// No description provided for @routeSummaryConfirmedLabel.
  ///
  /// In tr, this message translates to:
  /// **'Onaylı'**
  String get routeSummaryConfirmedLabel;

  /// No description provided for @routeSummaryUnconfirmedLabel.
  ///
  /// In tr, this message translates to:
  /// **'Onay bekliyor'**
  String get routeSummaryUnconfirmedLabel;

  /// No description provided for @routeSummarySevereLabel.
  ///
  /// In tr, this message translates to:
  /// **'Derin'**
  String get routeSummarySevereLabel;

  /// No description provided for @routeSummaryApiKeyMissingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rota servisi yapılandırılmadı'**
  String get routeSummaryApiKeyMissingTitle;

  /// No description provided for @routeSummaryApiKeyMissingBody.
  ///
  /// In tr, this message translates to:
  /// **'Rota çukur özetini kullanmak için ücretsiz OpenRouteService API anahtarını (ORS_API_KEY) env/dev.json dosyasına ekleyin.'**
  String get routeSummaryApiKeyMissingBody;

  /// No description provided for @routeSummaryErrorRateLimit.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz rota kotasına ulaşıldı. Lütfen biraz sonra tekrar deneyin.'**
  String get routeSummaryErrorRateLimit;

  /// No description provided for @routeSummaryErrorNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Rota servisine ulaşılamadı. İnternet bağlantınızı kontrol edin.'**
  String get routeSummaryErrorNetwork;

  /// No description provided for @routeSummaryErrorGeneric.
  ///
  /// In tr, this message translates to:
  /// **'Rota analizi tamamlanamadı. Lütfen tekrar deneyin.'**
  String get routeSummaryErrorGeneric;

  /// No description provided for @routeSummaryHazardsOfflineNote.
  ///
  /// In tr, this message translates to:
  /// **'Tehlike sunucusuna ulaşılamadığı için rota üzerindeki tehlikeler eksik olabilir.'**
  String get routeSummaryHazardsOfflineNote;

  /// No description provided for @routeSummarySafetyNotice.
  ///
  /// In tr, this message translates to:
  /// **'Sürüş güvenliği: Rota özetini yalnızca araç dururken kontrol edin.'**
  String get routeSummarySafetyNotice;

  /// No description provided for @routeSummaryPrivacyNotice.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik: Başlangıç, varış ve rota bilgisi yalnızca bellekte (RAM) işlenir; cihaza veya sunucuya asla kaydedilmez.'**
  String get routeSummaryPrivacyNotice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
