import 'package:flutter/material.dart';
import '../core/time_format.dart';

Future<Duration?> showDurationPickerSheet(
  BuildContext context, {
  Duration initial = const Duration(minutes: 5),
  String title = 'Programar temporizador',
}) {
  return showModalBottomSheet<Duration>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (BuildContext context) =>
        _DurationPickerSheet(initial: initial, title: title),
  );
}

class _DurationPickerSheet extends StatefulWidget {
  const _DurationPickerSheet({required this.initial, required this.title});

  final Duration initial;
  final String title;

  @override
  State<_DurationPickerSheet> createState() => _DurationPickerSheetState();
}

class _DurationPickerSheetState extends State<_DurationPickerSheet> {
  static const List<Duration> _presets = <Duration>[
    Duration(minutes: 1),
    Duration(minutes: 3),
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(hours: 1),
  ];

  late int _hours;
  late int _minutes;
  late int _seconds;

  late final FixedExtentScrollController _hoursController;
  late final FixedExtentScrollController _minutesController;
  late final FixedExtentScrollController _secondsController;

  @override
  void initState() {
    super.initState();
    // % 24 evita que la rueda reciba un índice fuera de rango.
    _hours = widget.initial.inHours % 24;
    _minutes = widget.initial.inMinutes.remainder(60);
    _seconds = widget.initial.inSeconds.remainder(60);

    _hoursController = FixedExtentScrollController(initialItem: _hours);
    _minutesController = FixedExtentScrollController(initialItem: _minutes);
    _secondsController = FixedExtentScrollController(initialItem: _seconds);
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    _secondsController.dispose();
    super.dispose();
  }

  Duration get _duration =>
      Duration(hours: _hours, minutes: _minutes, seconds: _seconds);

  void _applyPreset(Duration preset) {
    setState(() {
      _hours = preset.inHours;
      _minutes = preset.inMinutes.remainder(60);
      _seconds = preset.inSeconds.remainder(60);
    });
    _animateTo(_hoursController, _hours);
    _animateTo(_minutesController, _minutes);
    _animateTo(_secondsController, _seconds);
  }

  void _animateTo(FixedExtentScrollController controller, int item) {
    controller.animateToItem(
      item,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _presetLabel(Duration d) {
    if (d.inHours >= 1) return '${d.inHours} h';
    return '${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool canConfirm = _duration > Duration.zero;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            widget.title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _presets
                .map(
                  (Duration p) => ActionChip(
                    label: Text(_presetLabel(p)),
                    onPressed: () => _applyPreset(p),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              _buildWheel(
                label: 'Horas',
                controller: _hoursController,
                count: 24,
                onChanged: (int v) => setState(() => _hours = v),
              ),
              _buildWheel(
                label: 'Minutos',
                controller: _minutesController,
                count: 60,
                onChanged: (int v) => setState(() => _minutes = v),
              ),
              _buildWheel(
                label: 'Segundos',
                controller: _secondsController,
                count: 60,
                onChanged: (int v) => setState(() => _seconds = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: canConfirm
                  ? () => Navigator.of(context).pop(_duration)
                  : null,
              child: Text(
                canConfirm
                    ? 'Programar ${formatDuration(_duration)}'
                    : 'Elige una duración',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWheel({
    required String label,
    required FixedExtentScrollController controller,
    required int count,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 160,
            child: ListWheelScrollView.useDelegate(
              controller: controller,
              physics: const FixedExtentScrollPhysics(),
              itemExtent: 48,
              diameterRatio: 1.8,
              perspective: 0.003,
              squeeze: 1.1,
              onSelectedItemChanged: onChanged,
              childDelegate: ListWheelChildBuilderDelegate(
                childCount: count,
                builder: (BuildContext context, int index) {
                  return Center(
                    child: Text(
                      index.toString().padLeft(2, '0'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}