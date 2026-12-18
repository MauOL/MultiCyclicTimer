import 'dart:async';
import 'package:flutter/foundation.dart';
import 'time_format.dart';

enum TimerStatus { idle, running, paused, finished }

/// Controla una cuenta regresiva.
/// No usa `Timer.periodic` para el conteo real: guarda una "fecha límite"
/// y recalcula el restante, de modo que no hay deriva (drift) acumulada.
class CountdownController extends ChangeNotifier {
  CountdownController({this.onFinished});

  final VoidCallback? onFinished;

  Timer? _ticker;
  DateTime? _deadline;
  Duration _total = Duration.zero;
  Duration _remaining = Duration.zero;
  TimerStatus _status = TimerStatus.idle;
  int _lastAnnouncedSecond = -1;

  Duration get total => _total;
  Duration get remaining => _remaining;
  Duration get displayRemaining => ceilToSecond(_remaining);
  TimerStatus get status => _status;
  DateTime? get deadline => _deadline;

  bool get isIdle => _status == TimerStatus.idle;
  bool get isRunning => _status == TimerStatus.running;
  bool get isPaused => _status == TimerStatus.paused;
  bool get isFinished => _status == TimerStatus.finished;

  /// 0.0 al inicio, 1.0 al terminar.
  double get progress {
    final int totalMs = _total.inMilliseconds;
    if (totalMs <= 0) return 0;
    final double value = 1 - (_remaining.inMilliseconds / totalMs);
    return value.clamp(0.0, 1.0);
  }

  /// Fija una nueva duración y deja el timer en reposo.
  void configure(Duration duration) {
    _stopTicker();
    _total = duration;
    _remaining = duration;
    _deadline = null;
    _status = TimerStatus.idle;
    _lastAnnouncedSecond = duration.inSeconds;
    notifyListeners();
  }

  void start() {
    if (_total <= Duration.zero) return;
    if (_status == TimerStatus.running) return;

    // Reanudar desde pausa conserva _remaining; reiniciar desde 0 o
    // desde "finished" vuelve a la duración total.
    if (_remaining <= Duration.zero || _status == TimerStatus.finished) {
      _remaining = _total;
    }

    _deadline = DateTime.now().add(_remaining);
    _status = TimerStatus.running;
    _lastAnnouncedSecond = ceilToSecond(_remaining).inSeconds;
    _startTicker();
    notifyListeners();
  }

  void pause() {
    if (_status != TimerStatus.running) return;
    _remaining = _safeRemaining();
    _stopTicker();
    _status = TimerStatus.paused;
    notifyListeners();
  }

  void reset() {
    _stopTicker();
    _remaining = _total;
    _deadline = null;
    _status = TimerStatus.idle;
    _lastAnnouncedSecond = _total.inSeconds;
    notifyListeners();
  }

  /// Recalcula el restante contra la deadline real. Úsalo al volver
  /// de segundo plano / pantalla apagada.
  void syncNow() {
    if (_deadline == null) return;
    _tick();
  }

  /// Rehidrata el controller a partir de un estado persistido.
  /// - [running]: arranca con `remaining` como tiempo restante.
  /// - [paused]: queda pausado con `remaining`.
  /// - [silent]: si `remaining <= 0`, marca finalizado sin invocar onFinished
  ///   (evita sonar la alarma de nuevo; la notificación ya sonó antes).
  void restore({
    required Duration total,
    required Duration remaining,
    bool running = false,
    bool paused = false,
    bool silent = false,
  }) {
    _stopTicker();
    _total = total;
    _deadline = null;
    _lastAnnouncedSecond = ceilToSecond(remaining).inSeconds;
    if (running && remaining > Duration.zero) {
      _remaining = remaining;
      _deadline = DateTime.now().add(remaining);
      _status = TimerStatus.running;
      _startTicker();
      notifyListeners();
    } else if (paused) {
      _remaining = remaining;
      _status = TimerStatus.paused;
      notifyListeners();
    } else if (remaining <= Duration.zero) {
      _remaining = Duration.zero;
      _status = TimerStatus.finished;
      notifyListeners();
      if (!silent) onFinished?.call();
    } else {
      _remaining = remaining;
      _status = TimerStatus.idle;
      notifyListeners();
    }
  }

  Duration _safeRemaining() {
    final DateTime? deadline = _deadline;
    if (deadline == null) return _remaining;
    final Duration diff = deadline.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  void _startTicker() {
    _ticker?.cancel();
    // 200 ms: suficiente para que el cambio de segundo se vea fluido
    // sin reconstruir la UI 60 veces por segundo.
    _ticker = Timer.periodic(const Duration(milliseconds: 200), _handleTick);
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _handleTick(Timer _) {
    _tick();
  }

  void _tick() {
    final Duration diff = _safeRemaining();
    _remaining = diff;

    if (diff <= Duration.zero) {
      _stopTicker();
      _remaining = Duration.zero;
      _deadline = null; // evita re-disparar onFinished en syncNow()
      _status = TimerStatus.finished;
      notifyListeners();
      onFinished?.call();
      return;
    }

    // Sólo notificamos cuando cambia el segundo mostrado.
    final int second = ceilToSecond(diff).inSeconds;
    if (second != _lastAnnouncedSecond) {
      _lastAnnouncedSecond = second;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}
