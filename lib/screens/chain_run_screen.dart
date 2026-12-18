import 'package:flutter/material.dart';
import '../core/alarm_service.dart';
import '../core/app_persistence.dart';
import '../core/foreground_service.dart';
import '../core/time_format.dart';
import '../core/notification_service.dart';
import '../state/chain_controller.dart';
import '../widgets/circular_time_display.dart';

class ChainRunScreen extends StatefulWidget {
  const ChainRunScreen({super.key, required this.steps});

  final List<Duration> steps;

  @override
  State<ChainRunScreen> createState() => _ChainRunScreenState();
}

class _ChainRunScreenState extends State<ChainRunScreen>
    with WidgetsBindingObserver {
  late final ChainController _chain;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chain = ChainController(steps: widget.steps);
    _chain.addListener(_onChainChanged);
    _startCurrentStep();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chain.removeListener(_onChainChanged);
    _chain.dispose();
    AlarmService.instance.stop();
    // El dispose se dispara tanto al abandonar la cadena con el botón
    // atrás como al cerrar la app. En ambos casos el paso actual ya no
    // aplica, así que cancelamos notif  foreground service para no
    // dejar avisos huérfanos.
    NotificationService.instance.cancelAlarm();
    AppForegroundService.instance.stop();
    AppPersistence.instance.clearActiveTimer();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _chain.step.syncNow();
    }
  }
  String get _stepDescription =>
      'El paso ${_chain.index + 1} de ${_chain.total} ha terminado.';
  Future<void> _scheduleCurrentStep() async {
    final DateTime? deadline = _chain.step.deadline;
    if (deadline == null) return;
    await NotificationService.instance.scheduleAlarm(
      deadline: deadline,
      description: _stepDescription,
    );
  }
  Future<void> _startCurrentStep() async {
    _chain.start();
    await _persistActiveChain();
    await _scheduleCurrentStep();
    await AppForegroundService.instance.start(
      title: 'Cadena activa',
      text: 'Paso ${_chain.index + 1} de ${_chain.total}',
    );
  }
  Future<void> _pauseStep() async {
    _chain.pause();
    await _persistPausedStep();
    await NotificationService.instance.cancelAlarm();
    await AppForegroundService.instance.stop();
  }

  Future<void> _resetStep() async {
    _chain.resetStep();
    await AppPersistence.instance.clearActiveTimer();
    await NotificationService.instance.cancelAlarm();
    await AppForegroundService.instance.stop();
  }

  Future<void> _persistActiveChain() async {
    await AppPersistence.instance.saveActiveTimer(
      PersistedTimerState(
        kind: 'chain',
        steps: _chain.steps,
        index: _chain.index,
        deadline: _chain.step.deadline,
      ),
    );
  }

  Future<void> _persistPausedStep() async {
    await AppPersistence.instance.saveActiveTimer(
      PersistedTimerState(
        kind: 'chain',
        steps: _chain.steps,
        index: _chain.index,
        pausedRemaining: _chain.step.remaining,
      ),
    );
  }

  // ── Lógica ────────────────────────────────────────────────────────────

  void _onChainChanged() {
    if (_chain.awaitingAck && !_dialogOpen) {
      _dialogOpen = true;
      final bool isForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isForeground) {
        AlarmService.instance.playAlarm();
      }
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _presentStepEndedDialog());
    }
  }

  Future<void> _presentStepEndedDialog() async {
    if (!mounted) {
      _dialogOpen = false;
      return;
    }

    final bool last = _chain.isLast;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            icon: Icon(
              Icons.notifications_active_rounded,
              size: 36,
              color: Theme.of(dialogContext).colorScheme.primary,
            ),
            title: Text(
              last
                  ? '¡Último paso terminado!'
                  : '¡Paso ${_chain.index + 1} terminado!',
            ),
            content: Text(
              last
                  ? 'La cadena ha finalizado.'
                  : 'Pulsa continuar para iniciar el paso ${_chain.index + 2} de ${_chain.total}.',
            ),
            actions: <Widget>[
              FilledButton(
                autofocus: true,
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(last ? 'Finalizar' : 'Continuar'),
              ),
            ],
          ),
        );
      },
    );

    _dialogOpen = false;
    await AlarmService.instance.stop();
    await _acknowledgeAndAdvance();
  }

  Future<void> _acknowledgeAndAdvance() async {
    await NotificationService.instance.cancelAlarm();
    _chain.acknowledge();
    if (_chain.completed) {
      await AppPersistence.instance.clearActiveTimer();
      await AppForegroundService.instance.stop();
      return;
    }

    await _persistActiveChain();
    // El paso siguiente ya está configurado y arrancado dentro de
    // `acknowledge()`. Programamos su notificación y refrescamos el texto.
    await _scheduleCurrentStep();
    await AppForegroundService.instance.update(
      title: 'Cadena activa',
      text: 'Paso ${_chain.index + 1} de ${_chain.total}',
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[_chain, _chain.step]),
      builder: (BuildContext context, Widget? _) {
        if (_chain.total == 0) {
          return Scaffold(
            appBar: AppBar(title: const Text('Cadena')),
            body: const Center(child: Text('Sin pasos')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('Paso ${_chain.index + 1} de ${_chain.total}'),
          ),
          body: SafeArea(
            child: _chain.completed ? _buildCompleted() : _buildRunning(),
          ),
        );
      },
    );
  }

  Widget _buildRunning() {
    return Column(
      children: <Widget>[
        const Spacer(),
        CircularTimeDisplay(
          progress: _chain.step.progress,
          time: formatDuration(_chain.step.displayRemaining),
          topLabel: 'PASO ${_chain.index + 1} DE ${_chain.total}',
          bottomLabel: _statusLabel(),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _buildControls(),
        ),
        const SizedBox(height: 20),
        _buildStepStrip(),
        const SizedBox(height: 24),
      ],
    );
  }

  String _statusLabel() {
    if (_chain.awaitingAck) return 'FINALIZADO';
    if (_chain.step.isRunning) return 'EN MARCHA';
    if (_chain.step.isPaused) return 'EN PAUSA';
    return 'LISTO';
  }

  Widget _buildControls() {
    final bool running = _chain.step.isRunning;
    final String startLabel =
        _chain.step.isPaused ? 'Reanudar' : 'Iniciar';

    return Row(
      children: <Widget>[
        Expanded(
          child: FilledButton.icon(
            onPressed: _chain.awaitingAck
                ? null
                : (running ? _pauseStep : _startCurrentStep),
            icon: Icon(
              running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
            label: Text(running ? 'Pausar' : startLabel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _chain.awaitingAck ? null : _resetStep,
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Reiniciar'),
          ),
        ),
      ],
    );
  }

  Widget _buildStepStrip() {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _chain.total,
        separatorBuilder: (BuildContext _, int __) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int i) {
          final bool done = i < _chain.index;
          final bool current = i == _chain.index;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: current
                  ? scheme.primary.withValues(alpha: 0.22)
                  : scheme.surfaceContainerHighest
                      .withValues(alpha: done ? 0.35 : 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: current ? scheme.primary : Colors.transparent,
              ),
            ),
            child: Row(
              children: <Widget>[
                if (done) ...<Widget>[
                  Icon(Icons.check_circle_rounded,
                      size: 16, color: scheme.primary),
                  const SizedBox(width: 6),
                ],
                Text(
                  formatDuration(_chain.steps[i]),
                  style: TextStyle(
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    color: scheme.onSurface
                        .withValues(alpha: done || current ? 1 : 0.55),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompleted() {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.check_circle_outline_rounded,
              size: 72,
              color: scheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              '¡Cadena completada!',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Se completaron ${_chain.total} pasos.',
              style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Volver'),
            ),
          ],
        ),
      ),
    );
  }
}