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
  String get homeHeadline => 'Çukur & Tümsek Haritası';

  @override
  String get homeSubtitle =>
      'Telefon sensörleri ve topluluk bildirimleriyle yol bozukluklarını haritalandırın.';

  @override
  String get setupReadyBadge => 'Kurulum Hazır';

  @override
  String get switchLanguageTooltip => 'Dili değiştir';

  @override
  String get currentLanguageLabel => 'TR';

  @override
  String get plannedMapTitle => 'Harita Görünümü';

  @override
  String get plannedMapSubtitle =>
      'Yakındaki çukur ve tümsekler haritada gösterilecek.';

  @override
  String get plannedReportTitle => 'Hızlı Bildirim';

  @override
  String get plannedReportSubtitle =>
      'Tek dokunuşla çukur veya tümsek bildirimi.';

  @override
  String get plannedDetectionTitle => 'Otomatik Algılama';

  @override
  String get plannedDetectionSubtitle =>
      'Arka plan sensör analizi ile otomatik kayıt.';
}
