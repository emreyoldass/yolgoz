import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/hazards/presentation/hazard_detail_sheet.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

class _FakeVotingHazardRepository implements HazardRepository {
  final List<({String hazardId, HazardVerdict verdict})> voteCalls =
      <({String hazardId, HazardVerdict verdict})>[];

  HazardVoteResult nextVoteResult = const HazardVoteSuccess(
    HazardStatus.active,
  );
  Completer<HazardVoteResult>? pendingVoteCompleter;

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    return const HazardsSuccess(<Hazard>[]);
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async {
    voteCalls.add((hazardId: hazardId, verdict: verdict));
    final Completer<HazardVoteResult>? completer = pendingVoteCompleter;
    if (completer != null) {
      pendingVoteCompleter = null;
      return completer.future;
    }
    return nextVoteResult;
  }
}

Widget _wrapSheet(
  Hazard hazard,
  Locale locale, {
  BackendStatus backendStatus = BackendStatus.available,
  HazardRepository? repository,
}) {
  return ProviderScope(
    overrides: [
      backendStatusProvider.overrideWithValue(backendStatus),
      hazardRepositoryProvider.overrideWithValue(
        repository ?? _FakeVotingHazardRepository(),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: HazardDetailSheet(hazard: hazard)),
    ),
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

        final Image headerImage = tester.widget<Image>(find.byType(Image));
        expect(headerImage.width, 52);
        expect(headerImage.height, 52);

        final Finder dotsFinder = find.byKey(
          const Key('hazard_confirmation_dots'),
        );
        expect(dotsFinder, findsOneWidget);
        final List<Container> dotContainers = tester
            .widgetList<Container>(
              find.descendant(of: dotsFinder, matching: find.byType(Container)),
            )
            .toList();
        expect(dotContainers, hasLength(5));
        final ColorScheme colors = Theme.of(tester.element(dotsFinder))
            .colorScheme;
        final int filledCount = dotContainers.where((Container dot) {
          final BoxDecoration? decoration = dot.decoration as BoxDecoration?;
          return decoration?.color == colors.primary;
        }).length;
        expect(filledCount, 3);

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
        expect(find.byKey(const Key('hazard_confirmation_dots')), findsNothing);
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
        expect(find.byKey(const Key('hazard_confirmation_dots')), findsNothing);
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

    testWidgets(
      'submits still_there vote, disables buttons while submitting, updates status, and shows TR feedback',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-vote-1',
          type: HazardType.pothole,
          position: point,
          confidence: 0.7,
          status: HazardStatus.possiblyFixed,
          uniqueDevices: 5,
        );
        final Completer<HazardVoteResult> completer =
            Completer<HazardVoteResult>();
        final _FakeVotingHazardRepository repo = _FakeVotingHazardRepository()
          ..pendingVoteCompleter = completer;

        await tester.pumpWidget(
          _wrapSheet(hazard, const Locale('tr'), repository: repo),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bu tehlike hâlâ orada mı?'), findsOneWidget);
        expect(find.text('Hâlâ orada'), findsOneWidget);
        expect(find.text('Onarıldı'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('hazard_vote_still_there_button')),
        );
        await tester.pump();

        // While submitting, both buttons are disabled.
        final ButtonStyleButton stillBtnSubmitting = tester
            .widget<ButtonStyleButton>(
              find.byKey(const Key('hazard_vote_still_there_button')),
            );
        final ButtonStyleButton fixedBtnSubmitting = tester
            .widget<ButtonStyleButton>(
              find.byKey(const Key('hazard_vote_fixed_button')),
            );
        expect(stillBtnSubmitting.onPressed, isNull);
        expect(fixedBtnSubmitting.onPressed, isNull);

        completer.complete(const HazardVoteSuccess(HazardStatus.active));
        await tester.pumpAndSettle();

        expect(repo.voteCalls, hasLength(1));
        expect(repo.voteCalls.single.hazardId, 'h-vote-1');
        expect(repo.voteCalls.single.verdict, HazardVerdict.stillThere);
        expect(find.text('Onaylı (Aktif)'), findsOneWidget);
        expect(
          find.byKey(const Key('hazard_vote_feedback_banner')),
          findsOneWidget,
        );
        expect(
          find.text('Teşekkürler, tehlikenin hâlâ orada olduğu kaydedildi.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'submits fixed vote in EN and shows both pending-repair and marked-fixed feedback',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-vote-2',
          type: HazardType.bump,
          position: point,
          confidence: 0.9,
          status: HazardStatus.active,
          uniqueDevices: 6,
        );
        final _FakeVotingHazardRepository repo = _FakeVotingHazardRepository()
          ..nextVoteResult = const HazardVoteSuccess(HazardStatus.active);

        await tester.pumpWidget(
          _wrapSheet(hazard, const Locale('en'), repository: repo),
        );
        await tester.pumpAndSettle();

        expect(find.text('Is this hazard still there?'), findsOneWidget);
        expect(find.text('Still there'), findsOneWidget);
        expect(find.text('Fixed'), findsOneWidget);

        await tester.tap(find.byKey(const Key('hazard_vote_fixed_button')));
        await tester.pumpAndSettle();

        expect(repo.voteCalls, hasLength(1));
        expect(repo.voteCalls.single.verdict, HazardVerdict.fixed);
        expect(
          find.text('Thanks, your repair report has been saved.'),
          findsOneWidget,
        );

        // Next fixed vote transitions hazard to fixed (null resulting status).
        repo.nextVoteResult = const HazardVoteSuccess(null);
        await tester.tap(find.byKey(const Key('hazard_vote_fixed_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Thanks, this hazard has been marked as fixed.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'disables voting buttons and shows offline hint in TR and EN when backend is unavailable',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-offline',
          type: HazardType.pothole,
          position: point,
          confidence: 0.8,
          status: HazardStatus.active,
          uniqueDevices: 5,
        );
        final _FakeVotingHazardRepository repo = _FakeVotingHazardRepository();

        await tester.pumpWidget(
          _wrapSheet(
            hazard,
            const Locale('tr'),
            backendStatus: BackendStatus.unavailable,
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        final ButtonStyleButton stillBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hazard_vote_still_there_button')),
        );
        final ButtonStyleButton fixedBtn = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hazard_vote_fixed_button')),
        );
        expect(stillBtn.onPressed, isNull);
        expect(fixedBtn.onPressed, isNull);
        expect(find.text('Çevrimdışı modda oylama yapılamaz.'), findsOneWidget);
        expect(repo.voteCalls, isEmpty);

        await tester.pumpWidget(
          _wrapSheet(
            hazard,
            const Locale('en'),
            backendStatus: BackendStatus.unavailable,
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Voting is unavailable while offline.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shows non-blocking inline error feedback on network and auth failures without dialogs',
      (WidgetTester tester) async {
        const Hazard hazard = Hazard(
          id: 'h-err',
          type: HazardType.pothole,
          position: point,
          confidence: 0.8,
          status: HazardStatus.active,
          uniqueDevices: 5,
        );
        final _FakeVotingHazardRepository repo = _FakeVotingHazardRepository()
          ..nextVoteResult = const HazardVoteFailure(NetworkFailure('Timeout'));

        await tester.pumpWidget(
          _wrapSheet(hazard, const Locale('tr'), repository: repo),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hazard_vote_still_there_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.text('Oyunuz kaydedilemedi. Lütfen tekrar deneyin.'),
          findsOneWidget,
        );

        repo.nextVoteResult = const HazardVoteFailure(
          AuthFailure('Not signed in'),
        );
        await tester.tap(find.byKey(const Key('hazard_vote_fixed_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Oylama için oturum açılamadı. Lütfen tekrar deneyin.'),
          findsOneWidget,
        );

        // Verify EN error strings as well.
        await tester.pumpWidget(
          _wrapSheet(hazard, const Locale('en'), repository: repo),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('hazard_vote_fixed_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Could not authenticate to vote. Please try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders localized color-coded severity chips for mild, moderate, and severe in TR and EN',
      (WidgetTester tester) async {
        const Hazard mildHazard = Hazard(
          id: 'h-mild',
          type: HazardType.pothole,
          position: point,
          confidence: 0.25,
          status: HazardStatus.active,
        );
        const Hazard moderateHazard = Hazard(
          id: 'h-moderate',
          type: HazardType.bump,
          position: point,
          confidence: 0.6,
          status: HazardStatus.active,
          maxMagnitude: 11.5,
        );
        const Hazard severeHazard = Hazard(
          id: 'h-severe',
          type: HazardType.pothole,
          position: point,
          confidence: 0.2,
          status: HazardStatus.active,
          maxMagnitude: 15.0,
        );

        final Finder chipFinder = find.byKey(const Key('hazard_severity_chip'));

        // Mild - TR & EN
        await tester.pumpWidget(_wrapSheet(mildHazard, const Locale('tr')));
        await tester.pumpAndSettle();
        expect(chipFinder, findsOneWidget);
        expect(
          find.descendant(of: chipFinder, matching: find.text('Hafif')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: chipFinder,
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsNothing,
        );
        final ColorScheme mildColors = Theme.of(tester.element(chipFinder))
            .colorScheme;
        final BoxDecoration mildDecoration =
            tester.widget<Container>(chipFinder).decoration! as BoxDecoration;
        expect(mildDecoration.color, mildColors.surfaceContainerHighest);

        await tester.pumpWidget(_wrapSheet(mildHazard, const Locale('en')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chipFinder, matching: find.text('Mild')),
          findsOneWidget,
        );

        // Moderate - TR & EN
        await tester.pumpWidget(_wrapSheet(moderateHazard, const Locale('tr')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chipFinder, matching: find.text('Orta')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: chipFinder,
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsNothing,
        );
        final ColorScheme moderateColors = Theme.of(tester.element(chipFinder))
            .colorScheme;
        final BoxDecoration moderateDecoration =
            tester.widget<Container>(chipFinder).decoration! as BoxDecoration;
        expect(moderateDecoration.color, moderateColors.tertiaryContainer);

        await tester.pumpWidget(_wrapSheet(moderateHazard, const Locale('en')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chipFinder, matching: find.text('Moderate')),
          findsOneWidget,
        );

        // Severe - TR & EN (driven by maxMagnitude even though confidence is low)
        await tester.pumpWidget(_wrapSheet(severeHazard, const Locale('tr')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chipFinder, matching: find.text('Derin')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: chipFinder,
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsOneWidget,
        );
        final ColorScheme severeColors = Theme.of(tester.element(chipFinder))
            .colorScheme;
        final BoxDecoration severeDecoration =
            tester.widget<Container>(chipFinder).decoration! as BoxDecoration;
        expect(severeDecoration.color, severeColors.errorContainer);

        await tester.pumpWidget(_wrapSheet(severeHazard, const Locale('en')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: chipFinder, matching: find.text('Severe')),
          findsOneWidget,
        );
      },
    );
  });
}
