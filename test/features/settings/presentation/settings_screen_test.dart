import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/app.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/alerts/presentation/alerts_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';
import 'package:yolgoz/features/settings/presentation/settings_providers.dart';
import 'package:yolgoz/features/settings/presentation/settings_screen.dart';

class _FakeLocationRepository implements LocationRepository {
  @override
  Future<LocationPermissionStatus> checkPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      LocationPermissionStatus.granted;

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

class _FakePrivacyRepository implements PrivacyRepository {
  _FakePrivacyRepository(this._handler);

  final Future<DeleteDataResult> Function() _handler;
  int callCount = 0;

  @override
  Future<DeleteDataResult> deleteMyData() {
    callCount++;
    return _handler();
  }
}

Widget _fakeMapBuilder(MapViewConfig config) {
  return const SizedBox.expand(key: Key('settings_test_map_view'));
}

Widget _buildStandaloneSettingsApp({
  required PrivacyRepository privacyRepository,
  Locale locale = const Locale('tr'),
}) {
  return ProviderScope(
    overrides: [privacyRepositoryProvider.overrideWithValue(privacyRepository)],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('navigates from MapScreen gear icon to /settings', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(
            _FakeLocationRepository(),
          ),
          mapViewBuilderProvider.overrideWithValue(_fakeMapBuilder),
          privacyRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const YolGozApp(),
      ),
    );
    await tester.pumpAndSettle();

    final Finder gearButton = find.byIcon(Icons.settings_outlined);
    expect(gearButton, findsOneWidget);

    await tester.tap(gearButton);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Ayarlar ve Gizlilik'), findsOneWidget);
  });

  testWidgets('displays KVKK privacy copy in Turkish and English', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('tr'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KVKK ve Gizlilik Bildirimi'), findsOneWidget);
    expect(find.textContaining('anonim cihaz kimliği'), findsOneWidget);
    expect(find.textContaining('rota geçmişi'), findsOneWidget);
    expect(find.textContaining('180 gün'), findsOneWidget);
    expect(find.textContaining('7 gün'), findsOneWidget);
    expect(find.text('Verilerimi Sil'), findsOneWidget);

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Privacy & KVKK Notice'), findsOneWidget);
    expect(find.textContaining('anonymous device ID'), findsOneWidget);
    expect(find.textContaining('route history'), findsOneWidget);
    expect(find.textContaining('180 days'), findsOneWidget);
    expect(find.textContaining('7 days'), findsOneWidget);
    expect(find.text('Delete My Data'), findsOneWidget);
  });

  testWidgets('persists proximity alerts toggle in SharedPreferences', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    final Finder proximitySwitch = find.byKey(
      SettingsScreen.proximityAlertsSwitchKey,
    );
    SwitchListTile tile = tester.widget<SwitchListTile>(proximitySwitch);
    expect(tile.value, isTrue);

    await tester.tap(proximitySwitch);
    await tester.pumpAndSettle();

    tile = tester.widget<SwitchListTile>(proximitySwitch);
    expect(tile.value, isFalse);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(proximityAlertsPreferenceKey), isFalse);

    // Mount a fresh ProviderScope and verify persisted `false` value loads.
    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    tile = tester.widget<SwitchListTile>(proximitySwitch);
    expect(tile.value, isFalse);
  });

  testWidgets('displays localized voice alerts switch in Turkish and English', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('tr'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(SettingsScreen.voiceAlertsSwitchKey), findsOneWidget);
    expect(find.text('Sesli Uyarılar'), findsOneWidget);

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(SettingsScreen.voiceAlertsSwitchKey), findsOneWidget);
    expect(find.text('Voice Alerts'), findsOneWidget);
  });

  testWidgets(
    'persists voice alerts toggle and disables it when proximity alerts are off',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
        () async => const DeleteDataSuccess(0),
      );

      await tester.pumpWidget(
        _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final Finder proximitySwitch = find.byKey(
        SettingsScreen.proximityAlertsSwitchKey,
      );
      final Finder voiceSwitch = find.byKey(
        SettingsScreen.voiceAlertsSwitchKey,
      );

      SwitchListTile voiceTile = tester.widget<SwitchListTile>(voiceSwitch);
      expect(voiceTile.value, isTrue);
      expect(voiceTile.onChanged, isNotNull);

      await tester.tap(voiceSwitch);
      await tester.pumpAndSettle();

      voiceTile = tester.widget<SwitchListTile>(voiceSwitch);
      expect(voiceTile.value, isFalse);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(voiceAlertsPreferenceKey), isFalse);

      // Mount a fresh ProviderScope and verify persisted `false` value loads.
      await tester.pumpWidget(
        _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
      );
      await tester.pumpAndSettle();

      voiceTile = tester.widget<SwitchListTile>(voiceSwitch);
      expect(voiceTile.value, isFalse);

      // Turn voice alerts back on, then turn off proximity alerts.
      await tester.tap(voiceSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(voiceSwitch).value, isTrue);

      await tester.tap(proximitySwitch);
      await tester.pumpAndSettle();

      voiceTile = tester.widget<SwitchListTile>(voiceSwitch);
      expect(voiceTile.onChanged, isNull);
    },
  );

  testWidgets('cancel in delete confirmation dialog does not call repository', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(3),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Verilerimi Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verilerimi Sil'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Verileriniz Silinsin mi?'), findsOneWidget);

    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(fakeRepo.callCount, 0);
  });

  testWidgets('confirm delete shows loading state then success snackbar', (
    WidgetTester tester,
  ) async {
    final Completer<DeleteDataResult> completer = Completer<DeleteDataResult>();
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () => completer.future,
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Verilerimi Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verilerimi Sil'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Evet, Sil'));
    await tester.pump();

    expect(fakeRepo.callCount, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(const DeleteDataSuccess(4));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Verileriniz başarıyla silindi.'), findsOneWidget);
  });

  testWidgets(
    'confirm delete shows offline snackbar on BackendUnavailableFailure',
    (WidgetTester tester) async {
      final _FakePrivacyRepository offlineRepo = _FakePrivacyRepository(
        () async =>
            const DeleteDataFailure(BackendUnavailableFailure('offline')),
      );

      await tester.pumpWidget(
        _buildStandaloneSettingsApp(
          privacyRepository: offlineRepo,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Delete My Data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete My Data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, Delete'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Backend unavailable. Local queue cleared; please try again when online to delete server records.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('confirm delete shows auth snackbar on AuthFailure', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository authRepo = _FakePrivacyRepository(
      () async => const DeleteDataFailure(AuthFailure('not authenticated')),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: authRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delete My Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete My Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not authenticate to delete data. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('confirm delete shows generic error snackbar on NetworkFailure', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository networkRepo = _FakePrivacyRepository(
      () async => const DeleteDataFailure(NetworkFailure('timeout')),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: networkRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delete My Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete My Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not delete your data. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('displays localized theme selector in Turkish and English', (
    WidgetTester tester,
  ) async {
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('tr'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(SettingsScreen.themeSelectorKey), findsOneWidget);
    expect(find.text('Tema'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('Açık'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(
        privacyRepository: fakeRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('persists selected theme mode in SharedPreferences', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final _FakePrivacyRepository fakeRepo = _FakePrivacyRepository(
      () async => const DeleteDataSuccess(0),
    );

    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    SegmentedButton<ThemeMode> selector = tester
        .widget<SegmentedButton<ThemeMode>>(
          find.byKey(SettingsScreen.themeSelectorKey),
        );
    expect(selector.selected, <ThemeMode>{ThemeMode.system});

    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();

    selector = tester.widget<SegmentedButton<ThemeMode>>(
      find.byKey(SettingsScreen.themeSelectorKey),
    );
    expect(selector.selected, <ThemeMode>{ThemeMode.dark});

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(themeModePreferenceKey), 'dark');

    // Mount a fresh ProviderScope and verify persisted `dark` value loads.
    await tester.pumpWidget(
      _buildStandaloneSettingsApp(privacyRepository: fakeRepo),
    );
    await tester.pumpAndSettle();

    selector = tester.widget<SegmentedButton<ThemeMode>>(
      find.byKey(SettingsScreen.themeSelectorKey),
    );
    expect(selector.selected, <ThemeMode>{ThemeMode.dark});
  });
}
