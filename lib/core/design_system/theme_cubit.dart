import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class ThemeCubit extends Cubit<ThemeMode> {
  static const String storageKey = 'theme_mode_v1';

  final SharedPreferences _preferences;

  ThemeCubit(this._preferences) : super(_readStoredTheme(_preferences));

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _preferences.setString(storageKey, _encodeTheme(mode));
  }

  static ThemeMode _readStoredTheme(SharedPreferences preferences) {
    final raw = preferences.getString(storageKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _encodeTheme(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
