/// ============================================================================
/// EasyStocktake - Provider de Tema
/// ============================================================================
/// Este arquivo implementa o provider de tema usando ChangeNotifier.
/// Gerencia o tema claro/escuro do aplicativo.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider para gerenciamento do tema do aplicativo
class ThemeProvider extends ChangeNotifier {
  // Chave para SharedPreferences
  static const String _keyThemeMode = 'theme_mode';

  // Modo do tema atual
  ThemeMode _themeMode = ThemeMode.system;

  /// Retorna o modo do tema atual
  ThemeMode get themeMode => _themeMode;

  /// Verifica se está no modo escuro
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Verifica se está usando tema do sistema
  bool get isSystemMode => _themeMode == ThemeMode.system;

  /// Inicializa o provider carregando preferência salva
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(_keyThemeMode);

    if (savedMode != null) {
      _themeMode = _themeModeFromString(savedMode);
      notifyListeners();
    }
  }

  /// Define o modo do tema
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, _themeModeToString(mode));
  }

  /// Alterna entre tema claro e escuro
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  /// Converte string para ThemeMode
  ThemeMode _themeModeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  /// Converte ThemeMode para string
  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
