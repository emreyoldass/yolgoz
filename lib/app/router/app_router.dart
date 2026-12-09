import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yolgoz/app/screens/home_placeholder_screen.dart';

/// Route path constants for YolGöz navigation.
final class AppRoutes {
  const AppRoutes._();

  /// Initial home route.
  static const String home = '/';
}

/// Provides the root [GoRouter] configuration.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        builder: (BuildContext context, GoRouterState state) =>
            const HomePlaceholderScreen(),
      ),
    ],
  );
});
