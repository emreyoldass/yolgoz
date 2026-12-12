import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yolgoz/features/map/presentation/map_screen.dart';
import 'package:yolgoz/features/route/presentation/route_summary_screen.dart';
import 'package:yolgoz/features/settings/presentation/settings_screen.dart';

/// Route path constants for YolGöz navigation.
final class AppRoutes {
  const AppRoutes._();

  /// Initial home route.
  static const String home = '/';

  /// RAM-only A→B route hazard summary route.
  static const String routeSummary = '/route-summary';

  /// Settings and KVKK privacy route.
  static const String settings = '/settings';
}

/// Provides the root [GoRouter] configuration.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        builder: (BuildContext context, GoRouterState state) =>
            const MapScreen(),
      ),
      GoRoute(
        path: AppRoutes.routeSummary,
        builder: (BuildContext context, GoRouterState state) =>
            const RouteSummaryScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
    ],
  );
});
