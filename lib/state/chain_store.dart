import '../core/app_persistence.dart';
import 'package:flutter/foundation.dart';

/// Almacén en memoria de los pasos de la cadena.
/// Sobrevive al cambio de pestaña / navegación dentro de la sesión.
class ChainStore extends ChangeNotifier {
  ChainStore._();

  static final ChainStore instance = ChainStore._();

  final List<Duration> _steps = <Duration>[];

  List<Duration> get steps => List<Duration>.unmodifiable(_steps);

  Duration get totalDuration =>
      _steps.fold(Duration.zero, (Duration prev, Duration s) => prev + s);

  /// Hidrata el store desde disco (llamar una vez en `main`).
  void loadFrom(List<Duration> persisted) {
    _steps
      ..clear()
      ..addAll(persisted);
    notifyListeners();
  }

  void add(Duration duration) {
    _steps.add(duration);
    _persist();
    notifyListeners();
  }

  void removeAt(int index) {
    _steps.removeAt(index);
    _persist();
    notifyListeners();
  }

  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final Duration moved = _steps.removeAt(oldIndex);
    _steps.insert(newIndex, moved);
    _persist();
    notifyListeners();
  }

  void clear() {
    _steps.clear();
    _persist();
    notifyListeners();
  }

  void _persist() {
    // Fire-and-forget: no bloqueamos la UI en cada edición.
    AppPersistence.instance.saveChainSteps(_steps);
  }
}