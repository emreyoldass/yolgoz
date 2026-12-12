// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'YolGöz';

  @override
  String get switchLanguageTooltip => 'Dili değiştir';

  @override
  String get currentLanguageLabel => 'TR';

  @override
  String get locationRationaleTitle => 'Yakındaki Tehlikeler İçin Konum';

  @override
  String get locationRationaleBody =>
      'Konumunuz yalnızca yakınınızdaki çukur ve tümsekleri göstermek için kullanılır. Rota geçmişi olarak asla kaydedilmez; konum izni olmadan da haritayı kullanabilirsiniz.';

  @override
  String get locationRationaleAllow => 'Konuma İzin Ver';

  @override
  String get locationRationaleLater => 'Şimdi Değil';

  @override
  String get locationDeniedBannerMessage =>
      'Konum izni kapalı. Haritayı manuel kullanabilirsiniz.';

  @override
  String get locationOpenSettingsAction => 'Ayarları Aç';

  @override
  String get myLocationTooltip => 'Konumuma git';

  @override
  String get locationServiceDisabledMessage =>
      'Konum servisleri kapalı. Konumunuzu görmek için GPS\'i açın.';

  @override
  String get locationUnavailableMessage =>
      'Şu anda konum alınamadı. Tekrar deneyin.';

  @override
  String get offlineModeChipLabel => 'Çevrimdışı';

  @override
  String get offlineModeTooltip =>
      'Sunucuya ulaşılamıyor. Harita çevrimdışı modda.';

  @override
  String get hazardTypePothole => 'Çukur';

  @override
  String get hazardTypeBump => 'Tümsek';

  @override
  String get hazardStatusActive => 'Onaylı (Aktif)';

  @override
  String hazardStatusUnconfirmed(int count) {
    return 'Onay bekliyor ($count/5)';
  }

  @override
  String get hazardStatusPossiblyFixed => 'Onarılmış olabilir';

  @override
  String hazardConfidenceLabel(int percent) {
    return 'Güven: %$percent';
  }

  @override
  String hazardConfirmationProgressLabel(int count) {
    return 'Onay ilerlemesi: $count/5';
  }

  @override
  String get hazardUnconfirmedHint =>
      'Bu levha 5 farklı kullanıcı bildirdiğinde aktifleşir.';

  @override
  String get hazardPossiblyFixedHint =>
      'Bu tehlike uzun süredir yeniden doğrulanmadı.';

  @override
  String get hazardSheetCloseAction => 'Kapat';

  @override
  String get hazardVoteSectionLabel => 'Bu tehlike hâlâ orada mı?';

  @override
  String get hazardVoteStillThereButton => 'Hâlâ orada';

  @override
  String get hazardVoteFixedButton => 'Onarıldı';

  @override
  String get hazardVoteOfflineHint => 'Çevrimdışı modda oylama yapılamaz.';

  @override
  String get hazardVoteStillThereSuccess =>
      'Teşekkürler, tehlikenin hâlâ orada olduğu kaydedildi.';

  @override
  String get hazardVoteFixedSuccess =>
      'Teşekkürler, onarıldı bildiriminiz kaydedildi.';

  @override
  String get hazardVoteMarkedFixedSuccess =>
      'Teşekkürler, tehlike onarıldı olarak işaretlendi.';

  @override
  String get hazardVoteFailedMessage =>
      'Oyunuz kaydedilemedi. Lütfen tekrar deneyin.';

  @override
  String get hazardVoteAuthError =>
      'Oylama için oturum açılamadı. Lütfen tekrar deneyin.';

  @override
  String get reportPotholeButton => 'Çukur Bildir';

  @override
  String get reportBumpButton => 'Tümsek Bildir';

  @override
  String get driverSafetyWarningTitle => 'Sürüş Güvenliği Uyarısı';

  @override
  String get driverSafetyWarningBody =>
      'Sürüş sırasında telefonunuzu kullanmayın. Bildirimi yalnızca araç dururken yapın veya bir yolcudan yapmasını isteyin.';

  @override
  String get driverSafetyWarningConfirm => 'Anladım';

  @override
  String get manualReportPotholeSuccess => 'Çukur bildirildi';

  @override
  String get manualReportBumpSuccess => 'Tümsek bildirildi';

  @override
  String get manualReportUndoAction => 'Geri al';

  @override
  String get manualReportUndoneMessage => 'Bildirim geri alındı';

  @override
  String get manualReportLocationRequiredHint =>
      'Bildirim için konum gerekli. İzin vermek için dokunun.';

  @override
  String get manualReportThrottledMessage =>
      'Aynı tehlike 10 saniye içinde tekrar bildirilemez.';

  @override
  String get manualReportFailedMessage =>
      'Bildirim kaydedilemedi. Tekrar deneyin.';

  @override
  String get detectionChipOff => 'Oto Algılama: Kapalı';

  @override
  String get detectionChipActive => 'Oto Algılama: Aktif';

  @override
  String get detectionChipPaused => 'Oto Algılama: Beklemede';

  @override
  String get detectionChipUnsupported => 'Oto Algılama: Desteklenmiyor';

  @override
  String get detectionChipTooltip =>
      'Otomatik çukur ve tümsek algılamayı aç veya kapat';

  @override
  String get detectionRationaleTitle => 'Otomatik Algılama';

  @override
  String get detectionRationaleIntro =>
      'YolGöz, sürüş sırasında telefon sensörleriyle çukur ve tümsekleri otomatik olarak algılayabilir.';

  @override
  String get detectionRationaleDrivingOnly =>
      'Yalnızca sürüş sırasında (≥ 15 km/s) çalışır; araç durduğunda pil tasarrufu için beklemeye geçer.';

  @override
  String get detectionRationaleNoRouteHistory =>
      'Rota geçmişi veya kişisel veri asla kaydedilmez; yalnızca algılanan tehlike noktaları paylaşılır.';

  @override
  String get detectionRationaleNotification =>
      'Aktif olduğu sürece şeffaflık için kalıcı bir bildirim gösterilir.';

  @override
  String get detectionRationaleEnable => 'Etkinleştir';

  @override
  String get detectionRationaleNotNow => 'Şimdi Değil';

  @override
  String get detectionPermissionDeniedMessage =>
      'Otomatik algılama için konum izni gerekli. Manuel bildirim kullanmaya devam edebilirsiniz.';

  @override
  String get detectionNotificationDeniedMessage =>
      'Otomatik algılama için bildirim izni gerekli. Manuel bildirim kullanmaya devam edebilirsiniz.';

  @override
  String get detectionStartFailedMessage =>
      'Otomatik algılama başlatılamadı. Tekrar deneyin.';

  @override
  String get detectionNotificationTitle => 'YolGöz Otomatik Algılama';

  @override
  String get detectionNotificationText =>
      'Sürüş sırasında çukur ve tümsekler algılanıyor';

  @override
  String get detectionNotificationChannelName => 'YolGöz Otomatik Algılama';

  @override
  String get fieldTestRecordStart => 'Kayıt';

  @override
  String get fieldTestRecordStop => 'Kaydı Durdur';

  @override
  String get fieldTestRecordTooltip =>
      'Hata ayıklama saha testi kaydı (konumsuz)';

  @override
  String fieldTestSavedMessage(int count) {
    return 'Saha testi kaydedildi ($count örnek)';
  }

  @override
  String proximityAlertPotholeAhead(int distance) {
    return 'İleride Çukur — $distance m';
  }

  @override
  String proximityAlertBumpAhead(int distance) {
    return 'İleride Tümsek — $distance m';
  }
}
