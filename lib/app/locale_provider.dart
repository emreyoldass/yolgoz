import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/core/config/app_config.dart';

/// Controls the active application [Locale].
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => const Locale(AppConfig.defaultLocaleCode);

  /// Updates the active locale to [locale].
  void setLocale(Locale locale) {
    state = locale;
  }

  /// Toggles between Turkish (`tr`) and English (`en`).
  void toggleLocale() {
    state = state.languageCode == 'tr'
        ? const Locale('en')
        : const Locale('tr');
  }
}

/// Provides the currently selected [Locale] and its controller.
final NotifierProvider<LocaleController, Locale> localeProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);
