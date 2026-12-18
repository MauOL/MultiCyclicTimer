import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Estado de un temporizador activo (simple o cadena) que sobrevive
/// a cierres del proceso.
class PersistedTimerState {
  const PersistedTimerState({
    required this.kind,
    required this.steps,
    required this.index,
    this.deadline,
    this.pausedRemaining,
  });

  /// 'simple' o 'chain'.
  final String kind;

  /// Para 'simple' contiene `[duración]`; para 'chain' todos los pasos.
  final List<Duration> steps;

  /// 0 en 'simple'; índice activo en 'chain'.
  final int index;

  /// Momento en que debe finalizar (si está corriendo).
  final DateTime? deadline;

  /// Restante cuando está en pausa (deadline = null).
  final Duration? pausedRemaining;

  Duration get currentStep => steps[index];

  bool get isExpired =>
      deadline != null && deadline!.isBefore(DateTime.now());

  bool get isPaused => pausedRemaining != null;

  bool get isRunning => deadline != null && !isExpired;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'kind': kind,
        'steps': steps.map((Duration d) => d.inSeconds).toList(),
        'index': index,
        'deadline': deadline?.millisecondsSinceEpoch,
        'pausedRemaining': pausedRemaining?.inMilliseconds,
      };

  factory PersistedTimerState.fromJson(Map<String, dynamic> json) {
    return PersistedTimerState(
      kind: json['kind'] as String,
      steps: (json['steps'] as List<dynamic>)
          .map((dynamic v) => Duration(seconds: v as int))
          .toList(),
      index: json['index'] as int,
      deadline: json['deadline'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(json['deadline'] as int),
      pausedRemaining: json['pausedRemaining'] == null
          ? null
          : Duration(milliseconds: json['pausedRemaining'] as int),
    );
  }
}

/// Wrapper de SharedPreferences con las dos piezas que persistimos:
/// los pasos de la cadena y el temporizador activo (slot único).
class AppPersistence {
  AppPersistence._();

  static final AppPersistence instance = AppPersistence._();

  static const String _kChainSteps  = 'chain_steps';
  static const String _kActiveTimer = 'active_timer';
  static const String _kThemeSeed   = 'theme_seed_key';
  static const String _kThemeDark   = 'theme_dark';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Pasos de la cadena ────────────────────────────────────────────────

  List<Duration> loadChainSteps() {
    final List<String>? raw = _prefs.getStringList(_kChainSteps);
    if (raw == null) return <Duration>[];
    return raw
        .map((String s) => Duration(seconds: int.tryParse(s) ?? 0))
        .where((Duration d) => d > Duration.zero)
        .toList();
  }

  Future<void> saveChainSteps(List<Duration> steps) async {
    await _prefs.setStringList(
      _kChainSteps,
      steps.map((Duration d) => d.inSeconds.toString()).toList(),
    );
  }

  // ── Temporizador activo ───────────────────────────────────────────────

  PersistedTimerState? loadActiveTimer() {
    final String? raw = _prefs.getString(_kActiveTimer);
    if (raw == null) return null;
    try {
      return PersistedTimerState.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      // Datos corruptos: los ignoramos para no bloquear el arranque.
      return null;
    }
  }

  Future<void> saveActiveTimer(PersistedTimerState state) async {
    await _prefs.setString(_kActiveTimer, jsonEncode(state.toJson()));
  }

  Future<void> clearActiveTimer() async {
    await _prefs.remove(_kActiveTimer);
  }

  // ── Tema ──────────────────────────────────────────────────────────────
  String? loadThemeSeedKey() => _prefs.getString(_kThemeSeed);

  Future<void> saveThemeSeedKey(String key) =>
      _prefs.setString(_kThemeSeed, key);

  bool? loadThemeDark() => _prefs.getBool(_kThemeDark);
  
  Future<void> saveThemeDark(bool value) =>
      _prefs.setBool(_kThemeDark, value);
}