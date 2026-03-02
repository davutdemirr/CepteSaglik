import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TemaServisi extends ChangeNotifier {
  static const String _temaAnahtari = 'tema_tercihi';
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  TemaServisi() {
    _yukle();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final karanlikMi = prefs.getBool(_temaAnahtari) ?? false;
    _themeMode = karanlikMi ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> temaDegistir(bool karanlikMi) async {
    _themeMode = karanlikMi ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_temaAnahtari, karanlikMi);
  }

  Future<void> toggleTheme() async {
    await temaDegistir(!isDark);
  }
}
