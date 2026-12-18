import 'package:flutter/foundation.dart';

import '../core/countdown_controller.dart';

/// Orquesta la ejecución secuencial de varios temporizadores.
/// Reutiliza un único [CountdownController] para el paso activo.
class ChainController extends ChangeNotifier {
  ChainController({required List<Duration> steps})
      : _steps = List<Duration>.unmodifiable(steps) {
    _step = CountdownController(onFinished: _handleStepFinished);
    if (_steps.isNotEmpty) {
      _step.configure(_steps.first);
    }
  }

  final List<Duration> _steps;

  late CountdownController _step;
  int _index = 0;
  bool _awaitingAck = false;
  bool _completed = false;

  List<Duration> get steps => _steps;
  CountdownController get step => _step;
  int get index => _index;
  int get total => _steps.length;
  bool get awaitingAck => _awaitingAck;
  bool get completed => _completed;
  bool get isLast => _index == _steps.length - 1;

  void _handleStepFinished() {
    _awaitingAck = true;
    notifyListeners();
  }

  void start() => _step.start();
  void pause() => _step.pause();
  void resetStep() => _step.reset();

  /// Llamado cuando el usuario confirma el fin del paso actual.
  void acknowledge() {
    if (!_awaitingAck) return;
    _awaitingAck = false;

    if (isLast) {
      _completed = true;
      notifyListeners();
      return;
    }

    _index++;
    _step.configure(_steps[_index]);
    _step.start();
    notifyListeners();
  }

  @override
  void dispose() {
    _step.dispose();
    super.dispose();
  }
}