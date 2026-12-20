import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../l10n/app_localizations.dart';

/// Supported locales
const List<Locale> supportedLocales = [
  Locale('id'),
  Locale('en'),
];

/// Locale provider - stores user language preference
final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('id'));

  void setLocale(Locale locale) {
    if (supportedLocales.any((l) => l.languageCode == locale.languageCode)) {
      state = locale;
    }
  }

  void setLanguageCode(String languageCode) {
    final locale = Locale(languageCode);
    if (supportedLocales.any((l) => l.languageCode == locale.languageCode)) {
      state = locale;
    }
  }
}

/// Localizations delegates - includes Flutter's built-in delegates for Material, Cupertino, Widgets
final List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];