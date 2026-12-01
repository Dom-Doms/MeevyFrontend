import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/group_pomodoro.dart';
import '../view_models/group_pomodoro_view_model.dart';
import '../widgets/pomodoro_timer_ring.dart';

/*
 * Schermata del Pomodoro condiviso.
 *
 * Osserva il ViewModel senza effettuare
 * direttamente richieste HTTP.
 */
class GroupPomodoroScreen extends StatelessWidget {
  const GroupPomodoroScreen({super.key});

  /*
   * Richiede conferma prima di annullare.
   *
   * Il backend conserva il tempo di studio svolto.
   */
  Future<void> _confirmCancel(BuildContext context) async {
    final vm = context.read<GroupPomodoroViewModel>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annullare il Pomodoro?'),
        content: const Text(
          'La sessione condivisa verrà annullata '
          'per tutti i partecipanti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Indietro'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await vm.cancel();
    }
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupPomodoroViewModel>();
    final session = vm.session;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final busy = vm.isActing || vm.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro di gruppo'),
        actions: [
          IconButton(
            onPressed: busy ? null : vm.load,
            tooltip: 'Aggiorna timer',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            if (vm.isLoading && session == null) ...[
              const SizedBox(height: 120),
              const Center(child: CircularProgressIndicator()),
            ],

            if (vm.errorMessage != null) ...[
              Card(
                color: colors.errorContainer,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        vm.errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: busy ? null : vm.load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Riprova'),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (session != null) ...[
              const SizedBox(height: 12),

              Text(
                'Studia insieme al tuo gruppo.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 28),

              Center(
                child: PomodoroTimerRing(
                  phaseLabel: vm.displayPhase == null
                      ? 'Terminato'
                      : vm.phaseLabel,
                  timeText: vm.formattedPhaseRemaining,
                  statusText: vm.statusLabel,
                  progress: vm.phaseProgress,
                ),
              ),

              const SizedBox(height: 28),

              Row(
                children: [
                  Expanded(
                    child: _infoCard(
                      context,
                      icon: Icons.menu_book_outlined,
                      label: 'Durata studio',
                      value: '${session.studyDurationSeconds ~/ 60} min',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _infoCard(
                      context,
                      icon: Icons.free_breakfast_outlined,
                      label: 'Pausa breve',
                      value: '${session.breakDurationSeconds ~/ 60} min',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              _infoCard(
                context,
                icon: Icons.repeat,
                label: 'Ciclo corrente',
                value:
                    '${vm.displayCycleNumber} '
                    'di ${session.cycleCount}',
              ),

              const SizedBox(height: 12),

              _infoCard(
                context,
                icon: Icons.schedule_outlined,
                label: 'Tempo totale residuo',
                value: vm.formattedSessionRemaining,
              ),

              const SizedBox(height: 24),

              // Comandi disponibili secondo lo stato.
              if (session.status == GroupPomodoroStatus.ready)
                FilledButton.icon(
                  onPressed: busy ? null : vm.start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Avvia sessione'),
                ),

              if (session.status == GroupPomodoroStatus.running)
                FilledButton.icon(
                  onPressed: busy ? null : vm.pause,
                  icon: const Icon(Icons.pause),
                  label: const Text('Pausa'),
                ),

              if (session.status == GroupPomodoroStatus.paused)
                FilledButton.icon(
                  onPressed: busy ? null : vm.resume,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Riprendi'),
                ),

              if (!session.isFinished) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _confirmCancel(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Annulla sessione'),
                ),
              ],

              if (session.isFinished)
                Card(
                  color: colors.primaryContainer,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          session.status == GroupPomodoroStatus.completed
                              ? Icons.check_circle_outline
                              : Icons.event_busy_outlined,
                          color: colors.primary,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          vm.statusLabel,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tempo di studio registrato: '
                          '${session.studiedSeconds ~/ 60} min',
                        ),
                      ],
                    ),
                  ),
                ),

              if (vm.actionError != null) ...[
                const SizedBox(height: 16),
                Text(
                  vm.actionError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.error),
                ),
              ],

              if (busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],

              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}
