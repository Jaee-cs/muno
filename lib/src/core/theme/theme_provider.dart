import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme.dart';

/// Theme mode provider - stores user preference (light, dark, system)
enum AppThemeMode {
  light,
  dark,
  system,
}

/// Convert an [AppThemeMode] to the string stored in Firestore.
String appThemeModeToStorage(AppThemeMode mode) {
  switch (mode) {
    case AppThemeMode.light:
      return 'light';
    case AppThemeMode.dark:
      return 'dark';
    case AppThemeMode.system:
      return 'system';
  }
}

/// Convert a Firestore string into an [AppThemeMode] (defaults to light).
AppThemeMode appThemeModeFromStorage(String? value) {
  switch (value) {
    case 'dark':
      return AppThemeMode.dark;
    case 'system':
      return AppThemeMode.system;
    case 'light':
    default:
      return AppThemeMode.light;
  }
}

/// Provider for theme mode state
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, AppThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<AppThemeMode> {
  ThemeModeNotifier() : super(AppThemeMode.light);

  void setThemeMode(AppThemeMode mode) {
    if (state != mode) state = mode;
  }

  /// Apply the value stored in Firestore (`light` / `dark` / `system`).
  void setThemeModeFromStorage(String? value) {
    setThemeMode(appThemeModeFromStorage(value));
  }
}

/// Provider to get Material ThemeMode from AppThemeMode
final materialThemeModeProvider = Provider<ThemeMode>((ref) {
  final appThemeMode = ref.watch(themeModeProvider);
  switch (appThemeMode) {
    case AppThemeMode.light:
      return ThemeMode.light;
    case AppThemeMode.dark:
      return ThemeMode.dark;
    case AppThemeMode.system:
      return ThemeMode.system;
  }
});

/// Provider for light theme
final lightThemeProvider = Provider<ThemeData>((ref) {
  return MunoLightTheme.themeData;
});

/// Provider for dark theme
final darkThemeProvider = Provider<ThemeData>((ref) {
  return MunoDarkTheme.themeData;
});
