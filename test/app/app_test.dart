import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/app.dart';
import 'package:yolgoz/app/theme/app_theme.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_screen.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

class _AppTestLocationRepository implements LocationRepository {
  _AppTestLocationRepository({
    this.permission = LocationPermissionStatus.granted,
  });

  final LocationPermissionStatus permission;

  @override
  Future<LocationPermissionStatus> checkPermission() async => permission;

  @override
  Future<LocationPermissionStatus> requestPermission() async => permission;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationFixResult> getCurrentPosition() async {
    return const LocationFixSuccess(
      LatLngPoint(latitude: 41.0082, longitude: 28.9784),
    );
  }

  @override
  Future<bool> openAppSettings() async => true;
}

Widget _fakeMapBuilder(MapViewConfig config) {
  return const SizedBox.expand(key: Key('app_test_map_view'));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('renders Turkish MapScreen at root route by default', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(
            _AppTestLocationRepository(),
          ),
          mapViewBuilderProvider.overrideWithValue(_fakeMapBuilder),
        ],
        child: const YolGozApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byKey(const Key('app_test_map_view')), findsOneWidget);
    expect(find.text('YolGöz'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);
    expect(find.byTooltip('Konumuma git'), findsOneWidget);
  });

  testWidgets('switches language between Turkish and English on MapScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(
            _AppTestLocationRepository(
              permission: LocationPermissionStatus.deniedForever,
            ),
          ),
          mapViewBuilderProvider.overrideWithValue(_fakeMapBuilder),
        ],
        child: const YolGozApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TR'), findsOneWidget);
    expect(find.text('Ayarları Aç'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.byTooltip('Center on my location'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    expect(find.text('TR'), findsOneWidget);
    expect(find.text('Ayarları Aç'), findsOneWidget);
  });

  testWidgets(
    'wires themeModeProvider into MaterialApp and defines dark palette',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        themeModePreferenceKey: 'dark',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            locationRepositoryProvider.overrideWithValue(
              _AppTestLocationRepository(),
            ),
            mapViewBuilderProvider.overrideWithValue(_fakeMapBuilder),
          ],
          child: const YolGozApp(),
        ),
      );
      await tester.pumpAndSettle();

      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(app.themeMode, ThemeMode.dark);
      expect(app.darkTheme?.scaffoldBackgroundColor, const Color(0xFF121417));
      expect(app.darkTheme?.cardTheme.color, const Color(0xFF1C2026));
      expect(app.darkTheme?.colorScheme.error, AppTheme.darkTrafficRed);
      expect(app.darkTheme?.colorScheme.secondary, AppTheme.darkTrafficAmber);
    },
  );
}
