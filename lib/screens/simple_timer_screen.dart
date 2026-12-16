import 'package:flutter/material.dart';
import '../core/alarm_service.dart';
import '../core/foreground_service.dart';
import '../core/countdown_controller.dart';
import '../core/notification_service.dart';
import '../core/time_format.dart';
import '../widgets/circular_time_display.dart';
import '../widgets/duration_picker_sheet.dart';

class SimpleTimerScreen extends StatefulWidget {
  const SimpleTimerScreen({super.key});

  @override
  State<SimpleTimerScreen> createState() => _SimpleTimerScreenState();
}

class _SimpleTimerScreenState extends State<SimpleTimerScreen>
    with WidgetsBindingObserver {
  late final CountdownController _controller;
  Duration _selectedDuration = const Duration(minutes: 5);
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = CountdownController(onFinished: _handleFinished)
      ..configure(_selectedDuration);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Al salir de la pantalla, si había una cuenta regresiva, la apagamos.
    NotificationService.instance.cancelAlarm();
    AppForegroundService.instance.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Si el sistema suspendió el ticker, esto cierra el timer al instante.
      _controller.syncNow();
    }
  }

  // ── Lógica ────────────────────────────────────────────────────────────

  void _handleFinished() {
    if (!mounted) return;
    AlarmService.instance.playAlarm();
    // En foreground, el aviso lo da Dialog  audioplayers.
    // En background, la notificación con full-screen intent es quien
    // despierta el teléfono y suena (stream de alarma).
    final bool isForeground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (isForeground) {
      AlarmService.instance.playAlarm();
    }
    _showFinishedDialog();
  }

  Future<void> _showFinishedDialog() async {
    if (_dialogOpen || !mounted) return;
    _dialogOpen = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            icon: Icon(
              Icons.alarm_on_rounded,
              size: 36,
              color: Theme.of(dialogContext).colorScheme.primary,
            ),
            title: const Text('¡Tiempo cumplido!'),
            content: Text(
              'El temporizador de ${describeDuration(_selectedDuration)} ha terminado.',
            ),
            actions: <Widget>[
              FilledButton(
                autofocus: true,
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Detener alarma'),
              ),
            ],
          ),
        );
      },
    );

    _dialogOpen = false;
    await NotificationService.instance.cancelAlarm();
    await AlarmService.instance.stop();
    await AppForegroundService.instance.stop();
    if (mounted) _controller.reset();
  }

  Future<void> _start() async {
    _controller.start();
    final DateTime? deadline = _controller.deadline;
    if (deadline != null) {
      await NotificationService.instance.scheduleAlarm(
        deadline: deadline,
        description:
            'El temporizador de ${describeDuration(_selectedDuration)} ha terminado.',
      );
    }
    await AppForegroundService.instance.start(
      title: 'Temporizador activo',
      text: 'Restante: ${formatDuration(_controller.displayRemaining)}',
    );
  }
  Future<void> _pause() async {
    _controller.pause();
    await NotificationService.instance.cancelAlarm();
    await AppForegroundService.instance.stop();
  }
  Future<void> _reset() async {
    _controller.reset();
    await NotificationService.instance.cancelAlarm();
    await AppForegroundService.instance.stop();
  }

  Future<void> _pickDuration() async {
    if (!_controller.isIdle) return;
    final Duration? result = await showDurationPickerSheet(
      context,
      initial: _selectedDuration,
    );
    if (result == null || result <= Duration.zero) return;
    setState(() {
      _selectedDuration = result;
      _controller.configure(result);
    });
  }

  String _statusLabel(TimerStatus status) {
    switch (status) {
      case TimerStatus.idle:
        return 'LISTO';
      case TimerStatus.running:
        return 'EN MARCHA';
      case TimerStatus.paused:
        return 'EN PAUSA';
      case TimerStatus.finished:
        return 'FINALIZADO';
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Temporizador')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (BuildContext context, Widget? _) {
              return Column(
                children: <Widget>[
                  const Spacer(),
                  GestureDetector(
                    onTap: _controller.isIdle ? _pickDuration : null,
                    child: CircularTimeDisplay(
                      progress: _controller.progress,
                      time: formatDuration(_controller.displayRemaining),
                      topLabel: _statusLabel(_controller.status),
                      bottomLabel:
                          _controller.isIdle ? 'Toca para ajustar' : null,
                    ),
                  ),
                  const Spacer(),
                  _buildControls(),
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildControls() {
    switch (_controller.status) {
      case TimerStatus.idle:
        return Column(
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Iniciar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickDuration,
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Ajustar tiempo'),
              ),
            ),
          ],
        );

      case TimerStatus.running:
        return Column(
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
                label: const Text('Pausar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Reiniciar'),
              ),
            ),
          ],
        );

      case TimerStatus.paused:
        return Column(
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Reanudar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Reiniciar'),
              ),
            ),
          ],
        );

      case TimerStatus.finished:
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Reiniciar'),
          ),
        );
    }
  }
}