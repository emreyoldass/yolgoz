import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/road_quality_summary.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/hazards/presentation/road_quality_summary_sheet.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

ProviderContainer _createContainer(List<Hazard> hazards) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
    ],
  );
  final HazardsController controller = container.read(
    hazardsControllerProvider.notifier,
  );
  for (final Hazard hazard in hazards) {
    controller.recordLocalHazard(hazard);
  }
  return container;
}

Widget _wrapSheet(ProviderContainer container, Locale locale) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: RoadQualitySummarySheet()),
    ),
  );
}

void main() {
  const LatLngPoint point = LatLngPoint(latitude: 41.0082, longitude: 28.9784);

  Hazard makeHazard({
    required String id,
    HazardType type = HazardType.pothole,
    HazardStatus status = HazardStatus.active,
    double confidence = 0.6,
    double? maxMagnitude,
  }) {
    return Hazard(
      id: id,
      type: type,
      position: point,
      confidence: confidence,
      status: status,
      uniqueDevices: status == HazardStatus.active ? 5 : 2,
      maxMagnitude: maxMagnitude,
    );
  }

  group('RoadQualitySummarySheet', () {
    testWidgets(
      'renders empty-area state, 100/100 score, and anonymous note in TR and EN',
      (WidgetTester tester) async {
        final ProviderContainer container = _createContainer(const <Hazard>[]);
        addTearDown(container.dispose);

        await tester.pumpWidget(_wrapSheet(container, const Locale('tr')));
        await tester.pumpAndSettle();

        expect(find.text('Bölge Yol Kalitesi'), findsOneWidget);
        expect(find.text('100 / 100'), findsOneWidget);
        expect(find.text('İyi'), findsOneWidget);
        expect(
          find.byKey(RoadQualitySummarySheet.emptyStateKey),
          findsOneWidget,
        );
        expect(find.text('Bu alanda kayıtlı tehlike yok'), findsOneWidget);
        expect(
          find.byKey(RoadQualitySummarySheet.potholeTileKey),
          findsNothing,
        );
        expect(
          find.byKey(RoadQualitySummarySheet.anonymousNoteKey),
          findsOneWidget,
        );
        expect(
          find.textContaining('rota veya kişisel veri tutulmaz'),
          findsOneWidget,
        );

        await tester.pumpWidget(_wrapSheet(container, const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Area Road Quality'), findsOneWidget);
        expect(find.text('100 / 100'), findsOneWidget);
        expect(find.text('Good'), findsOneWidget);
        expect(find.text('No hazards in this area'), findsOneWidget);
        expect(
          find.textContaining('no route or personal data is stored'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders breakdown tiles with accurate counts and fair grade in TR and EN',
      (WidgetTester tester) async {
        final List<Hazard> hazards = <Hazard>[
          makeHazard(
            id: 'h-1',
            type: HazardType.pothole,
            status: HazardStatus.active,
            maxMagnitude: 15.5, // severe
          ),
          makeHazard(
            id: 'h-2',
            type: HazardType.pothole,
            status: HazardStatus.active,
            maxMagnitude: 10.5, // moderate
          ),
          makeHazard(
            id: 'h-3',
            type: HazardType.pothole,
            status: HazardStatus.unconfirmed,
            confidence: 0.3, // mild
          ),
          makeHazard(
            id: 'h-4',
            type: HazardType.bump,
            status: HazardStatus.active,
            maxMagnitude: 10.0, // moderate
          ),
        ];
        final AreaRoadQualitySummary expected =
            AreaRoadQualitySummary.fromHazards(hazards);
        expect(expected.grade, RoadQualityGrade.fair);

        final ProviderContainer container = _createContainer(hazards);
        addTearDown(container.dispose);

        await tester.pumpWidget(_wrapSheet(container, const Locale('tr')));
        await tester.pumpAndSettle();

        expect(find.byKey(RoadQualitySummarySheet.emptyStateKey), findsNothing);
        expect(find.text('${expected.score} / 100'), findsOneWidget);
        expect(find.text('Orta'), findsOneWidget);

        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.potholeTileKey),
            matching: find.text('Çukur'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.potholeTileKey),
            matching: find.text('3'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.bumpTileKey),
            matching: find.text('Tümsek'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.bumpTileKey),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.confirmedTileKey),
            matching: find.text('Onaylı'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.confirmedTileKey),
            matching: find.text('3'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.unconfirmedTileKey),
            matching: find.text('Onay bekleyen'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.unconfirmedTileKey),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.severeTileKey),
            matching: find.text('Derin'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.severeTileKey),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.totalTileKey),
            matching: find.text('Toplam'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(RoadQualitySummarySheet.totalTileKey),
            matching: find.text('4'),
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(_wrapSheet(container, const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Fair'), findsOneWidget);
        expect(find.text('Potholes'), findsOneWidget);
        expect(find.text('Speed Bumps'), findsOneWidget);
        expect(find.text('Confirmed'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('Severe'), findsOneWidget);
        expect(find.text('Total'), findsOneWidget);
      },
    );

    testWidgets(
      'renders poor grade with warning styling and dismisses via showRoadQualitySummarySheet',
      (WidgetTester tester) async {
        final List<Hazard> severeHazards = List<Hazard>.generate(
          6,
          (int i) => makeHazard(
            id: 'sev-$i',
            type: HazardType.pothole,
            status: HazardStatus.active,
            maxMagnitude: 16.0,
          ),
        );
        final ProviderContainer container = _createContainer(severeHazards);
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('tr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) {
                    return ElevatedButton(
                      onPressed: () =>
                          unawaited(showRoadQualitySummarySheet(context)),
                      child: const Text('Open Summary'),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Summary'));
        await tester.pumpAndSettle();

        expect(find.byType(RoadQualitySummarySheet), findsOneWidget);
        expect(find.text('Bozuk'), findsOneWidget);

        final Finder severeTile = find.byKey(
          RoadQualitySummarySheet.severeTileKey,
        );
        final ColorScheme colors = Theme.of(tester.element(severeTile))
            .colorScheme;
        final Container severeContainer = tester.widget<Container>(
          find.descendant(of: severeTile, matching: find.byType(Container)),
        );
        final BoxDecoration decoration =
            severeContainer.decoration! as BoxDecoration;
        expect(decoration.color, colors.errorContainer);

        await tester.tap(find.text('Kapat'));
        await tester.pumpAndSettle();
        expect(find.byType(RoadQualitySummarySheet), findsNothing);
      },
    );
  });
}
