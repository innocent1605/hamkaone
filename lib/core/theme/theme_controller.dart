import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pilihan tema (default light) di perangkat, key `theme_mode`.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs) {
    mode = switch (_prefs.getString('theme_mode')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };
  }

  final SharedPreferences _prefs;
  ThemeMode mode = ThemeMode.light;

  void set(ThemeMode m) {
    mode = m;
    _prefs.setString('theme_mode', m.name);
    notifyListeners();
  }
}
