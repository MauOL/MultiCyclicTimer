import 'package:flutter/material.dart';
import '../core/app_persistence.dart';
import '../core/app_theme.dart';

/// Estado global del tema (color de acento + modo claro/oscuro).
/// Se comporta como [ChainStore]: singleton + ChangeNotifier + persistencia.
class ThemeStore extends ChangeNotifier {
  ThemeStore._();

  static final ThemeStore instance = ThemeStore._();

  static const String defaultSeedKey = 'purple';

  String _seedKey = defaultSeedKey;
  bool _isDark = true;

  /// Clave del seed actual (una de las de [AppTheme.seeds]).
  String get seedKey => _seedKey;

  /// Color de acento efectivo.
  Color get seed => AppTheme.seeds[_seedKey] ?? AppTheme.defaultSeed;

  bool get isDark => _isDark;

  /// Hidrata el store desde disco (llamar una vez en `main`).
  void loadFrom({String? seedKey, bool? isDark}) {
    _seedKey = (seedKey != null && AppTheme.seeds.containsKey(seedKey))
        ? seedKey
        : defaultSeedKey;
    _isDark = isDark ?? true;
    notifyListeners();
  }

  void setSeedKey(String key) {
    if (_seedKey == key || !AppTheme.seeds.containsKey(key)) return;
    _seedKey = key;
    AppPersistence.instance.saveThemeSeedKey(_seedKey);
    notifyListeners();
  }

  void setIsDark(bool value) {
    if (_isDark == value) return;
    _isDark = value;
    AppPersistence.instance.saveThemeDark(_isDark);
    notifyListeners();
  }
}