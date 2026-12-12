import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/app/router/app_router.dart';
import 'package:yolgoz/app/theme/app_theme.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';

/// Root widget for the YolGöz application.
class YolGozApp extends ConsumerWidget {
  /// Creates [YolGozApp].
  const YolGozApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    final Locale locale = ref.watch(localeProvider);
    final ThemeMode themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
