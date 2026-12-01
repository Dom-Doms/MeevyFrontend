import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/group_pomodoro.dart';
import '../view_models/group_pomodoro_view_model.dart';
import '../widgets/pomodoro_timer_ring.dart';
import '../../../calendar/presentation/view_models/participants_view_model.dart';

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
    final participants = context.watch<ParticipantsViewModel>();

    final canControl =
        participants.isLoaded &&
        participants.isJoined &&
        !participants.isLoading &&
        !participants.isSaving;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final busy = vm.isActing || vm.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro di gruppo'),
        actions: [
          IconButton(
            onPressed: busy
                ? null
                : () async {
                    await Future.wait([vm.load(), participants.load()]);
                  },
            tooltip: 'Aggiorna timer',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([vm.load(), participants.load()]);
        },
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

              //TODO
              const SizedBox(height: 16),

              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.people_outline, color: colors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Partecipanti',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (participants.isLoaded)
                            Text(
                              '${participants.participants.length}',
                              style: theme.textTheme.bodyMedium,
                            ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      if (participants.isLoading)
                        const LinearProgressIndicator(),

                      if (participants.errorMessage != null) ...[
                        Text(
                          participants.errorMessage!,
                          style: TextStyle(color: colors.error),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: participants.isLoading
                              ? null
                              : participants.load,
                          child: const Text('Riprova'),
                        ),
                      ],

                      if (participants.isLoaded) ...[
                        if (participants.participants.isEmpty)
                          const Text('Nessun partecipante iscritto.'),

                        for (final person in participants.participants)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: colors.primaryContainer,
                                  child: Icon(
                                    Icons.person_outline,
                                    size: 18,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    person.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 12),

                        if (!participants.isJoined && !session.isFinished)
                          FilledButton.icon(
                            onPressed:
                                participants.isSaving || participants.isLoading
                                ? null
                                : participants.join,
                            icon: const Icon(Icons.person_add_outlined),
                            label: const Text('Partecipa alla sessione'),
                          ),

                        if (participants.isJoined && !session.isFinished)
                          OutlinedButton.icon(
                            onPressed: participants.isSaving
                                ? null
                                : participants.leave,
                            icon: const Icon(Icons.logout),
                            label: const Text('Abbandona sessione'),
                          ),
                      ],

                      if (participants.actionError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          participants.actionError!,
                          style: TextStyle(color: colors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (participants.isLoaded && !participants.isJoined) ...[
                Text(
                  'Iscriviti alla sessione per utilizzare '
                  'i controlli del Pomodoro.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (session.status == GroupPomodoroStatus.ready &&
                  session.startMode == GroupPomodoroStartMode.scheduled) ...[
                Card(
                  elevation: 0,
                  color: colors.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.event_outlined),
                        const SizedBox(height: 8),

                        if (vm.scheduledStartAt == null) ...[
                          const Text(
                            'Impossibile verificare l’orario programmato.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: vm.loadSchedule,
                            child: const Text('Riprova'),
                          ),
                        ] else ...[
                          Text(
                            'Avvio programmato',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${vm.scheduledStartAt!.day.toString().padLeft(2, '0')}/'
                            '${vm.scheduledStartAt!.month.toString().padLeft(2, '0')}/'
                            '${vm.scheduledStartAt!.year} '
                            '${vm.scheduledStartAt!.hour.toString().padLeft(2, '0')}:'
                            '${vm.scheduledStartAt!.minute.toString().padLeft(2, '0')}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Comandi disponibili secondo lo stato.
              if (session.status == GroupPomodoroStatus.ready)
                FilledButton.icon(
                  onPressed: busy || !canControl || !vm.canStartNow
                      ? null
                      : vm.start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Avvia sessione'),
                ),

              if (session.status == GroupPomodoroStatus.running)
                FilledButton.icon(
                  onPressed: busy || !canControl ? null : vm.pause,
                  icon: const Icon(Icons.pause),
                  label: const Text('Pausa'),
                ),

              if (session.status == GroupPomodoroStatus.paused)
                FilledButton.icon(
                  onPressed: busy || !canControl ? null : vm.resume,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Riprendi'),
                ),

              if (!session.isFinished) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: busy || !canControl
                      ? null
                      : () => _confirmCancel(context),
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
