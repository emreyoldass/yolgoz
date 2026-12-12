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
  String get hazardSeverityMild => 'Hafif';

  @override
  String get hazardSeverityModerate => 'Orta';

  @override
  String get hazardSeveritySevere => 'Derin';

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

  @override
  String get settingsTitle => 'Ayarlar ve Gizlilik';

  @override
  String get settingsTooltip => 'Ayarlar ve gizlilik';

  @override
  String get settingsProximityAlertsTitle => 'Yaklaşma Uyarıları';

  @override
  String get settingsProximityAlertsSubtitle =>
      'Sürüş sırasında yakındaki çukur ve tümsekler için uyarı al';

  @override
  String get settingsVoiceAlertsTitle => 'Sesli Uyarılar';

  @override
  String get settingsVoiceAlertsSubtitle =>
      'Yaklaşan çukur ve tümsekleri sesli olarak bildir';

  @override
  String get voiceAlertPotholeAhead => 'İleride çukur var';

  @override
  String get voiceAlertBumpAhead => 'İleride tümsek var';

  @override
  String get settingsKvkkTitle => 'KVKK ve Gizlilik Bildirimi';

  @override
  String get settingsKvkkIntro =>
      'YolGöz gizliliğinizi korumak üzere minimum veri ilkesiyle tasarlanmıştır:';

  @override
  String get settingsKvkkAnonymousPoint =>
      'Yalnızca anonim cihaz kimliği kullanılır; ad, e-posta veya telefon numarası toplanmaz.';

  @override
  String get settingsKvkkNoRoutePoint =>
      'Yalnızca tekil tehlike bildirimleri kaydedilir; rota geçmişi veya sürekli konum izi tutulmaz.';

  @override
  String get settingsKvkkServerRetentionPoint =>
      'Sunucudaki bildirimler 180 gün sonra otomatik olarak silinir.';

  @override
  String get settingsKvkkLocalQueuePoint =>
      'Çevrimdışı bekleyen yerel bildirim kuyruğu en fazla 7 gün saklanır.';

  @override
  String get settingsDeleteDataTitle => 'Veri Yönetimi';

  @override
  String get settingsDeleteDataDescription =>
      'Bu anonim cihaza ait sunucudaki tüm bildirimlerinizi, oylarınızı ve cihazdaki bekleyen kuyruğu kalıcı olarak silebilirsiniz.';

  @override
  String get settingsDeleteDataButton => 'Verilerimi Sil';

  @override
  String get settingsDeleteConfirmTitle => 'Verileriniz Silinsin mi?';

  @override
  String get settingsDeleteConfirmBody =>
      'Bu işlem anonim cihazınıza ait sunucudaki tüm bildirimleri, oyları ve yerel bekleyen kuyruğu kalıcı olarak siler. Bu işlem geri alınamaz.';

  @override
  String get settingsDeleteConfirmCancel => 'Vazgeç';

  @override
  String get settingsDeleteConfirmAction => 'Evet, Sil';

  @override
  String get settingsDeleteDataSuccess => 'Verileriniz başarıyla silindi.';

  @override
  String get settingsDeleteDataOfflineError =>
      'Sunucuya ulaşılamadı. Yerel kuyruk temizlendi; sunucu verilerini silmek için çevrimiçi olduğunuzda tekrar deneyin.';

  @override
  String get settingsDeleteDataAuthError =>
      'Verileri silmek için oturum doğrulanamadı. Lütfen tekrar deneyin.';

  @override
  String get settingsDeleteDataError =>
      'Verileriniz silinirken bir hata oluştu. Lütfen tekrar deneyin.';

  @override
  String get autoDetectedPotholeBanner => 'Otomatik algılandı: Çukur eklendi';

  @override
  String get autoDetectedBumpBanner => 'Otomatik algılandı: Tümsek eklendi';

  @override
  String get drawerSubtitle => 'Çukur ve Tümsek Haritası';

  @override
  String get drawerMapTitle => 'Harita';

  @override
  String get drawerAutoDetectionTitle => 'Otomatik Algılama';

  @override
  String get drawerDetectionStatusOff => 'Kapalı';

  @override
  String get drawerDetectionStatusActive => 'Aktif';

  @override
  String get drawerDetectionStatusPaused => 'Beklemede';

  @override
  String get drawerDetectionStatusUnsupported => 'Desteklenmiyor';

  @override
  String drawerDetectionSummary(String status, int count) {
    return '$status · Bu oturumda: $count';
  }

  @override
  String get drawerReportQueueTitle => 'Bildirim Kuyruğu';

  @override
  String drawerReportQueueSummary(int pending, int uploaded) {
    return 'Bekleyen: $pending · Gönderilen: $uploaded';
  }

  @override
  String get drawerSyncNowAction => 'Şimdi senkronize et';

  @override
  String get drawerSyncingLabel => 'Senkronize ediliyor...';

  @override
  String get drawerSettingsTitle => 'Ayarlar ve Gizlilik (KVKK)';

  @override
  String get drawerLanguageTitle => 'Dil (TR / EN)';

  @override
  String get drawerSectionDriving => 'Sürüş';

  @override
  String get drawerSectionData => 'Veri';

  @override
  String get drawerSectionApp => 'Uygulama';

  @override
  String get drawerThemeTitle => 'Tema';

  @override
  String get settingsThemeTitle => 'Tema';

  @override
  String get settingsThemeSubtitle =>
      'Gece sürüşü için koyu tema seçebilirsiniz';

  @override
  String get themeModeSystem => 'Sistem';

  @override
  String get themeModeLight => 'Açık';

  @override
  String get themeModeDark => 'Koyu';

  @override
  String get settingsMapAttribution =>
      'Harita verisi: © OpenStreetMap katkıda bulunanları · OpenFreeMap';

  @override
  String get mapPinReportTitle => 'Seçilen noktada ne var?';

  @override
  String get mapPinReportSubtitle =>
      'Uzun basarak seçtiğiniz noktaya bildirim ekleyin.';

  @override
  String get mapPinReportCancel => 'Vazgeç';

  @override
  String get drawerRoadQualityTitle => 'Bölge Yol Kalitesi';

  @override
  String get roadQualitySheetTitle => 'Bölge Yol Kalitesi';

  @override
  String get roadQualitySheetSubtitle =>
      'Görünür harita alanındaki tehlikelere göre';

  @override
  String get roadQualityScoreLabel => 'Yol Kalite Puanı';

  @override
  String roadQualityScoreOutOf(int score) {
    return '$score / 100';
  }

  @override
  String get roadQualityGradeGood => 'İyi';

  @override
  String get roadQualityGradeFair => 'Orta';

  @override
  String get roadQualityGradePoor => 'Bozuk';

  @override
  String get roadQualityMetricPotholes => 'Çukur';

  @override
  String get roadQualityMetricBumps => 'Tümsek';

  @override
  String get roadQualityMetricConfirmed => 'Onaylı';

  @override
  String get roadQualityMetricUnconfirmed => 'Onay bekleyen';

  @override
  String get roadQualityMetricSevere => 'Derin';

  @override
  String get roadQualityMetricTotal => 'Toplam';

  @override
  String get roadQualityEmptyTitle => 'Bu alanda kayıtlı tehlike yok';

  @override
  String get roadQualityEmptyMessage =>
      'Görünür harita alanında henüz çukur veya tümsek kaydı bulunmuyor. Haritayı yakınlaştırıp kaydırarak diğer bölgeleri inceleyebilirsiniz.';

  @override
  String get roadQualityAnonymousNote =>
      'Yalnızca görünür alandaki anonim tehlike kayıtlarından hesaplanır; rota veya kişisel veri tutulmaz.';

  @override
  String get drawerRouteSummaryTitle => 'Rota Çukur Özeti';

  @override
  String get routeSummaryTitle => 'Rota Çukur Özeti';

  @override
  String get routeSummaryOriginCurrent => 'Başlangıç: Mevcut konumunuz';

  @override
  String get routeSummaryOriginMapCenter => 'Başlangıç: Harita merkezi';

  @override
  String get routeSummaryUseMyLocationAction => 'Konumum';

  @override
  String get routeSummaryDestinationLabel => 'Varış noktası ara';

  @override
  String get routeSummaryDestinationHint => 'Örn. Kadıköy, Taksim, Ankara...';

  @override
  String get routeSummarySearchAction => 'Ara';

  @override
  String get routeSummaryNoSuggestions => 'Eşleşen yer bulunamadı.';

  @override
  String routeSummaryHeadline(int potholes, int bumps) {
    return 'Bu rotada $potholes çukur, $bumps tümsek var';
  }

  @override
  String get routeSummaryZeroHazardsNote =>
      'Bu rota boyunca kayıtlı tehlike bulunmadı.';

  @override
  String routeSummaryDistanceLabel(String km) {
    return '$km km';
  }

  @override
  String routeSummaryDurationLabel(int minutes) {
    return '$minutes dk';
  }

  @override
  String get routeSummaryPotholesLabel => 'Çukur';

  @override
  String get routeSummaryBumpsLabel => 'Tümsek';

  @override
  String get routeSummaryConfirmedLabel => 'Onaylı';

  @override
  String get routeSummaryUnconfirmedLabel => 'Onay bekliyor';

  @override
  String get routeSummarySevereLabel => 'Derin';

  @override
  String get routeSummaryApiKeyMissingTitle => 'Rota servisi yapılandırılmadı';

  @override
  String get routeSummaryApiKeyMissingBody =>
      'Rota çukur özetini kullanmak için ücretsiz OpenRouteService API anahtarını (ORS_API_KEY) env/dev.json dosyasına ekleyin.';

  @override
  String get routeSummaryErrorRateLimit =>
      'Ücretsiz rota kotasına ulaşıldı. Lütfen biraz sonra tekrar deneyin.';

  @override
  String get routeSummaryErrorNetwork =>
      'Rota servisine ulaşılamadı. İnternet bağlantınızı kontrol edin.';

  @override
  String get routeSummaryErrorGeneric =>
      'Rota analizi tamamlanamadı. Lütfen tekrar deneyin.';

  @override
  String get routeSummaryHazardsOfflineNote =>
      'Tehlike sunucusuna ulaşılamadığı için rota üzerindeki tehlikeler eksik olabilir.';

  @override
  String get routeSummarySafetyNotice =>
      'Sürüş güvenliği: Rota özetini yalnızca araç dururken kontrol edin.';

  @override
  String get routeSummaryPrivacyNotice =>
      'Gizlilik: Başlangıç, varış ve rota bilgisi yalnızca bellekte (RAM) işlenir; cihaza veya sunucuya asla kaydedilmez.';
}
