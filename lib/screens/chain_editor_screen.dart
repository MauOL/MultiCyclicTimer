import 'package:flutter/material.dart';
import '../core/app_persistence.dart';
import '../core/time_format.dart';
import '../state/chain_store.dart';
import '../widgets/duration_picker_sheet.dart';
import '../widgets/theme_picker_sheet.dart';
import 'chain_run_screen.dart';

class ChainEditorScreen extends StatefulWidget {
  const ChainEditorScreen({super.key});

  @override
  State<ChainEditorScreen> createState() => _ChainEditorScreenState();
}

class _ChainEditorScreenState extends State<ChainEditorScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _checkMissedChain());
  }
  
  Future<void> _checkMissedChain() async {
    final PersistedTimerState? state =
        AppPersistence.instance.loadActiveTimer();
    if (state == null || state.kind != 'chain') return;
    final bool expired = state.isExpired;
    final bool paused = state.pausedRemaining != null;
    if (!expired && !paused) return;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          icon: Icon(
            Icons.link_off_rounded,
            size: 36,
            color: Theme.of(ctx).colorScheme.primary,
          ),
          title: Text(expired
                ? 'El paso ${state.index + 1} de ${state.steps.length} '
                    'terminó mientras la app estaba cerrada.'
                : 'La cadena quedó pausada en el paso '
                    '${state.index + 1} de ${state.steps.length}.',),
          content: Text(
            'El paso ${state.index + 1} de ${state.steps.length} '
            'terminó mientras la app estaba cerrada.',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
    await AppPersistence.instance.clearActiveTimer();
  }

  Future<void> _addStep(BuildContext context) async {
    final Duration? duration = await showDurationPickerSheet(
      context,
      initial: const Duration(minutes: 1),
      title: 'Nuevo paso de la cadena',
    );
    if (duration == null || duration <= Duration.zero) return;
    ChainStore.instance.add(duration);
  }

  Future<void> _startChain(BuildContext context, List<Duration> steps) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ChainRunScreen(steps: steps),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timers encadenados'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Tema',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => showThemePickerSheet(context),
          ),
          ListenableBuilder(
            listenable: ChainStore.instance,
            builder: (BuildContext context, Widget? _) {
              if (ChainStore.instance.steps.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Vaciar cadena',
                icon: const Icon(Icons.delete_sweep_rounded),
                onPressed: ChainStore.instance.clear,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: ChainStore.instance,
          builder: (BuildContext context, Widget? _) {
            final List<Duration> steps = ChainStore.instance.steps;
            if (steps.isEmpty) return _buildEmpty(context);
            return Column(
              children: <Widget>[
                Expanded(child: _buildList(steps)),
                _buildFooter(context, steps),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.link_rounded,
              size: 72,
              color: scheme.primary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'Aún no hay pasos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Agrega dos o más temporizadores y se ejecutarán uno tras otro.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _addStep(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agregar primer paso'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<Duration> steps) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: steps.length,
      buildDefaultDragHandles: false,
      onReorder: ChainStore.instance.reorder,
      itemBuilder: (BuildContext context, int index) {
        final Duration step = steps[index];
        final ColorScheme scheme = Theme.of(context).colorScheme;

        return Padding(
          key: ValueKey<Object>(ObjectKey('step-$index-${step.inSeconds}')),
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: scheme.primary.withValues(alpha: 0.22),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
              title: Text(
                formatDuration(step),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(describeDuration(step)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Eliminar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => ChainStore.instance.removeAt(index),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(BuildContext context, List<Duration> steps) {
    final bool canRun = steps.length >= 2;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '${steps.length} paso${steps.length == 1 ? '' : 's'}',
                style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
              Text(
                'Total ${describeDuration(ChainStore.instance.totalDuration)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _addStep(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agregar paso'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  canRun ? () => _startChain(context, steps) : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                canRun ? 'Iniciar cadena' : 'Agrega al menos 2 pasos',
              ),
            ),
          ),
        ],
      ),
    );
  }
}