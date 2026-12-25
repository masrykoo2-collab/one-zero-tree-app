import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final appThemeModeProvider =
    NotifierProvider<AppThemeModeController, ThemeMode>(
      AppThemeModeController.new,
    );

class AppThemeModeController extends Notifier<ThemeMode> {
  AppThemeModeController([this._initial = ThemeMode.light]);
  final ThemeMode _initial;
  @override
  ThemeMode build() => _initial;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('app_dark_mode') ?? false) state = ThemeMode.dark;
  }

  Future<void> setDark(bool dark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_dark_mode', dark);
    state = dark ? ThemeMode.dark : ThemeMode.light;
  }
}
