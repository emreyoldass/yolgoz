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
  String get hazardStatusActive => 'Aktif';

  @override
  String get hazardStatusPossiblyFixed => 'Onarılmış olabilir';

  @override
  String hazardConfidenceLabel(int percent) {
    return 'Güven: %$percent';
  }

  @override
  String get hazardPossiblyFixedHint =>
      'Bu tehlike uzun süredir yeniden doğrulanmadı.';

  @override
  String get hazardSheetCloseAction => 'Kapat';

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
}
