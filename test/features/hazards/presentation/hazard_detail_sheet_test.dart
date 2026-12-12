import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/presentation/hazard_detail_sheet.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

Widget _wrapSheet(Hazard hazard, Locale locale) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: HazardDetailSheet(hazard: hazard)),
  );
}

void main() {
  const LatLngPoint point = LatLngPoint(latitude: 41.0082, longitude: 28.9784);

  group('HazardDetailSheet', () {
    testWidgets(
      'renders Turkish unconfirmed badge, dimmed icon, progress bar, and hint',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-unconfirmed',
          type: HazardType.pothole,
          position: point,
          confidence: 0.4,
          status: HazardStatus.unconfirmed,
          uniqueDevices: 3,
        );

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('tr')));
        await tester.pumpAndSettle();

        expect(find.text('Çukur'), findsOneWidget);
        expect(find.text('Onay bekliyor (3/5)'), findsOneWidget);
        expect(find.text('Onay ilerlemesi: 3/5'), findsOneWidget);
        expect(
          find.text('Bu levha 5 farklı kullanıcı bildirdiğinde aktifleşir.'),
          findsOneWidget,
        );

        final Opacity iconOpacity = tester.widget<Opacity>(
          find.byType(Opacity),
        );
        expect(iconOpacity.opacity, 0.55);

        final LinearProgressIndicator progress = tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            );
        expect(progress.value, closeTo(0.6, 0.001));
      },
    );

    testWidgets(
      'renders English unconfirmed badge, dimmed icon, progress bar, and hint',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-unconfirmed-en',
          type: HazardType.bump,
          position: point,
          confidence: 0.2,
          status: HazardStatus.unconfirmed,
          uniqueDevices: 2,
        );

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Speed Bump'), findsOneWidget);
        expect(find.text('Pending confirmation (2/5)'), findsOneWidget);
        expect(find.text('Confirmation progress: 2/5'), findsOneWidget);
        expect(
          find.text(
            'This sign becomes active once 5 different users report it.',
          ),
          findsOneWidget,
        );

        final LinearProgressIndicator progress = tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            );
        expect(progress.value, closeTo(0.4, 0.001));
      },
    );

    testWidgets(
      'renders active hazard with full opacity and confirmed badge in TR and EN',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-active',
          type: HazardType.pothole,
          position: point,
          confidence: 0.85,
          status: HazardStatus.active,
          uniqueDevices: 6,
        );

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('tr')));
        await tester.pumpAndSettle();

        expect(find.text('Onaylı (Aktif)'), findsOneWidget);
        expect(find.text('Güven: %85'), findsOneWidget);
        final Opacity iconOpacity = tester.widget<Opacity>(
          find.byType(Opacity),
        );
        expect(iconOpacity.opacity, 1.0);

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Confirmed (Active)'), findsOneWidget);
        expect(find.text('Confidence: 85%'), findsOneWidget);
      },
    );

    testWidgets(
      'renders possiblyFixed hazard with dimmed icon and hint in TR and EN',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-fixed',
          type: HazardType.bump,
          position: point,
          confidence: 0.3,
          status: HazardStatus.possiblyFixed,
        );

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('tr')));
        await tester.pumpAndSettle();

        expect(find.text('Onarılmış olabilir'), findsOneWidget);
        expect(
          find.text('Bu tehlike uzun süredir yeniden doğrulanmadı.'),
          findsOneWidget,
        );
        final Opacity iconOpacity = tester.widget<Opacity>(
          find.byType(Opacity),
        );
        expect(iconOpacity.opacity, 0.55);

        await tester.pumpWidget(_wrapSheet(hazard, const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Possibly fixed'), findsOneWidget);
        expect(
          find.text('This hazard has not been re-confirmed recently.'),
          findsOneWidget,
        );
      },
    );
  });
}
