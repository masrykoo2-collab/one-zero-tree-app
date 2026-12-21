import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';

final appLocaleProvider = NotifierProvider<AppLocaleController, Locale>(
  AppLocaleController.new,
);

class AppLocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    return AppConfig.defaultLocale;
  }

  Future<void> restoreLocale() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString('app_locale');
    if (languageCode == null) return;

    final storedLocale = Locale(languageCode);
    if (AppConfig.supportedLocales.contains(storedLocale)) {
      state = storedLocale;
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (!AppConfig.supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported app locale');
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('app_locale', locale.languageCode);
    state = locale;
  }
}
