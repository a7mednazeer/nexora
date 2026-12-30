import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);

class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() =>
      ThemeMode.values.asNameMap()[ref
          .read(prefsProvider)
          .getString('theme')] ??
      ThemeMode.system;

  void set(ThemeMode mode) {
    state = mode;
    ref.read(prefsProvider).setString('theme', mode.name);
  }
}

/// null means "follow the device language".
class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.read(prefsProvider).getString('locale');
    return code == null ? null : Locale(code);
  }

  void set(String code) {
    state = Locale(code);
    ref.read(prefsProvider).setString('locale', code);
  }
}

final themeProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);
final localeProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);
