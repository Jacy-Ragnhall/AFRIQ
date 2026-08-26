import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The initial locale, read from disk in `main()` before the app builds and
/// injected here, so the very first frame is already in the saved language with
/// no flash of English. Overridden in the root ProviderScope.
final initialLocaleProvider = Provider<Locale>(
  (ref) => const Locale('en'),
);

/// The app's current UI language. Only English and French are offered; the
/// choice persists across launches.
class LocaleController extends Notifier<Locale> {
  static const String prefsKey = 'app_locale';
  static const List<Locale> supported = [Locale('en'), Locale('fr')];

  @override
  Locale build() => ref.read(initialLocaleProvider);

  Future<void> setLocale(Locale locale) async {
    if (locale == state) return;
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, locale.languageCode);
  }

  /// Reads the saved language code at startup. Returns 'en' when nothing has
  /// been chosen yet, or the stored value is not one we support.
  static Future<Locale> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(prefsKey);
    return code == 'fr' ? const Locale('fr') : const Locale('en');
  }
}

final localeControllerProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);
