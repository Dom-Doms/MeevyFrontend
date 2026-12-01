
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../calendar/data/models/calendar_event.dart';
import '../../../calendar/presentation/view_models/calendar_view_model.dart';
import '../../../calendar/presentation/widgets/calendar_entry_tile.dart';
import '../../../calendar/presentation/widgets/session_form.dart';
import '../../../group/data/models/study_group.dart';

/*
 * Elenco delle sessioni Pomodoro del gruppo.
 *
 * Mostra soltanto le sessioni del giorno corrente.
 * Non contiene il calendario mensile.
 *
 * Riutilizza CalendarViewModel e le API esistenti,
 * senza duplicare la gestione delle sessioni.
 */
class GroupPomodoroListScreen extends StatelessWidget {
  final StudyGroup group;

  const GroupPomodoroListScreen({
    super.key,
    required this.group,
  });

  /*
   * Apre il form impostato esclusivamente
   * sulla creazione di sessioni Pomodoro.
   */
  Future<void> _openCreateForm(
      BuildContext context,
      CalendarViewModel vm,
      ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ChangeNotifierProvider.value(
          value: vm,
          child: Padding(
            padding: EdgeInsets.only(
              bottom:
              MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SessionForm(
                initialDay: DateTime.now(),
                initialType: CalendarEventType.pomodoro,
                pomodoroOnly: true,
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDay(DateTime day) {
    final date = day.day.toString().padLeft(2, '0');
    final month = day.month.toString().padLeft(2, '0');

    return '$date/$month/${day.year}';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final today = DateTime.now();

    // Le sessioni vengono ordinate dal ViewModel
    // e filtrate sul tipo Pomodoro.
    final sessions = vm
        .eventsForDay(today)
        .where(
          (event) =>
      event.type == CalendarEventType.pomodoro,
    )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro di gruppo'),
        actions: [
          IconButton(
            tooltip: 'Aggiorna sessioni',
            onPressed:
            vm.isLoading || vm.isSaving ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.isLoading || vm.isSaving
            ? null
            : () => _openCreateForm(context, vm),
        icon: const Icon(Icons.add),
        label: const Text('Nuovo Pomodoro'),
      ),

      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  color: colors.primary,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sessioni Pomodoro',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              group.name,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                const Icon(Icons.today_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Oggi · ${_formatDay(today)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (vm.isLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],

            if (vm.errorMessage != null) ...[
              Card(
                elevation: 0,
                color: colors.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        vm.errorMessage!,
                        style: TextStyle(
                          color: colors.onErrorContainer,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: vm.isLoading
                            ? null
                            : vm.load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Riprova'),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (vm.calendar != null) ...[
              Text(
                sessions.length == 1
                    ? '1 sessione oggi'
                    : '${sessions.length} sessioni oggi',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 12),

              if (sessions.isEmpty)
                Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.timer_off_outlined,
                          color: colors.primary,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Nessuna sessione Pomodoro '
                              'prevista per oggi.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Puoi crearne una usando '
                              'il pulsante Nuovo Pomodoro.',
                          textAlign: TextAlign.center,
                          style:
                          theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),

              for (final event in sessions)
                CalendarEventTile(
                  event: event,
                  onTap: () async {
                    // Apre il timer condiviso esistente.
                    await context.push<void>(
                      AppRoutes.groupPomodoro(
                        group.id,
                        event.id,
                      ),
                    );

                    // Lo stato potrebbe essere cambiato
                    // mentre il timer era aperto.
                    if (context.mounted) {
                      await vm.load();
                    }
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}
