import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/presentation/map_pin_report_sheet.dart';

Widget _buildSheetHost({
  required Locale locale,
  required ValueChanged<HazardType?> onResult,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Builder(
        builder: (BuildContext context) {
          return Center(
            child: ElevatedButton(
              onPressed: () async {
                final HazardType? picked = await showMapPinReportSheet(context);
                onResult(picked);
              },
              child: const Text('Open'),
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  testWidgets(
    'renders localized TR strings, road-sign icons, and >= 64 dp choice buttons',
    (WidgetTester tester) async {
      HazardType? result = HazardType.bump;
      bool completed = false;

      await tester.pumpWidget(
        _buildSheetHost(
          locale: const Locale('tr'),
          onResult: (HazardType? value) {
            result = value;
            completed = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(MapPinReportSheet), findsOneWidget);
      expect(find.text('Seçilen noktada ne var?'), findsOneWidget);
      expect(
        find.text('Uzun basarak seçtiğiniz noktaya bildirim ekleyin.'),
        findsOneWidget,
      );
      expect(find.text('Çukur Bildir'), findsOneWidget);
      expect(find.text('Tümsek Bildir'), findsOneWidget);
      expect(find.text('Vazgeç'), findsOneWidget);

      final Finder potholeFinder = find.byKey(
        MapPinReportSheet.potholeButtonKey,
      );
      final Finder bumpFinder = find.byKey(MapPinReportSheet.bumpButtonKey);
      expect(tester.getSize(potholeFinder).height, greaterThanOrEqualTo(64.0));
      expect(tester.getSize(bumpFinder).height, greaterThanOrEqualTo(64.0));

      final Image potholeImage = tester.widget<Image>(
        find.descendant(of: potholeFinder, matching: find.byType(Image)),
      );
      expect(
        potholeImage.image,
        const AssetImage('assets/icons/hazard_pothole.png'),
      );

      final Image bumpImage = tester.widget<Image>(
        find.descendant(of: bumpFinder, matching: find.byType(Image)),
      );
      expect(bumpImage.image, const AssetImage('assets/icons/hazard_bump.png'));

      await tester.tap(find.byKey(MapPinReportSheet.cancelButtonKey));
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      expect(result, isNull);
    },
  );

  testWidgets('renders localized EN strings and returns selected HazardType', (
    WidgetTester tester,
  ) async {
    HazardType? result;

    await tester.pumpWidget(
      _buildSheetHost(
        locale: const Locale('en'),
        onResult: (HazardType? value) => result = value,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text("What's at this location?"), findsOneWidget);
    expect(
      find.text('Report a hazard at the pinned location.'),
      findsOneWidget,
    );
    expect(find.text('Report Pothole'), findsOneWidget);
    expect(find.text('Report Bump'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.byKey(MapPinReportSheet.potholeButtonKey));
    await tester.pumpAndSettle();
    expect(result, HazardType.pothole);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MapPinReportSheet.bumpButtonKey));
    await tester.pumpAndSettle();
    expect(result, HazardType.bump);
  });
}
