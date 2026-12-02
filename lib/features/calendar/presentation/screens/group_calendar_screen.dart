import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../group/data/models/study_group.dart';
import '../../data/models/calendar_event.dart';
import '../view_models/calendar_view_model.dart';
import '../widgets/calendar_entry_tile.dart';
import '../widgets/calendar_month_grid.dart';
import '../widgets/session_form.dart';

import 'package:dio/dio.dart';

import '../../../profile/data/repositories/profile_repository.dart';
import '../../data/repositories/participants_repository.dart';
import '../view_models/participants_view_model.dart';
import '../widgets/presence_sheet.dart';

/*
 * Calendario del gruppo.
 *
 * Mostra sessioni e scadenze recuperate dal backend.
 * Utilizza il CalendarViewModel per i dati e lo stato.
 */
class GroupCalendarScreen extends StatelessWidget {
  final StudyGroup group;
  final bool pomodoroOnly;

  const GroupCalendarScreen({
    super.key,
    required this.group,
    this.pomodoroOnly = false,
  });

  static const _months = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];

  static const _weekdays = [
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
    'Domenica',
  ];

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final day = vm.selectedDay;

    final dayLabel =
        '${_weekdays[day.weekday - 1]} '
        '${day.day} ${_months[day.month - 1]}';

    final events = pomodoroOnly
        ? vm.selectedEvents
              .where((event) => event.type == CalendarEventType.pomodoro)
              .toList()
        : vm.selectedEvents;

    final items = vm.selectedItems;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.isSaving ? null : () => _openCreateSession(context, vm),
        icon: const Icon(Icons.add),
        label: const Text('Nuova sessione'),
      ),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pomodoroOnly ? 'Pomodoro di gruppo' : 'Calendario'),
            Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),

      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: colors.primary,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pomodoroOnly
                        ? 'Sessioni Pomodoro'
                        : 'Calendario del gruppo',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            Text(
              pomodoroOnly
                  ? 'Organizza le sessioni Pomodoro del gruppo.'
                  : '',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 20),

            CalendarMonthGrid(viewModel: vm),

            const SizedBox(height: 20),

            // Aggiornamento del mese.
            if (vm.isLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],

            // Errore di rete o di caricamento.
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
                        onPressed: vm.load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Riprova'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (vm.calendar != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dayLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  Text(
                    '${events.length + (pomodoroOnly ? 0 : items.length)} elementi',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              if (events.isEmpty && (pomodoroOnly || items.isEmpty))
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.event_available_outlined, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          pomodoroOnly
                              ? 'Nessuna sessione Pomodoro per questo giorno.'
                              : 'Nessuna sessione o scadenza per questo giorno.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

              // Sessioni programmate nel giorno selezionato.
              for (final event in events)
                CalendarEventTile(
                  event: event,
                  onTap: () async {
                    if (event.type == CalendarEventType.pomodoro) {
                      // Apre il timer associato all'evento.
                      await context.push<void>(
                        AppRoutes.groupPomodoro(group.id, event.id),
                      );

                      // Riconcilia lo stato del Calendario al ritorno.
                      if (context.mounted) {
                        await vm.load();
                      }
                    } else {
                      // Per ora conserva il dettaglio delle
                      // sessioni in presenza già esistente.
                      _showEventInfo(context, event);
                    }
                  },
                ),

              // Attività provenienti dal Piano condiviso.
              if (!pomodoroOnly)
                for (final item in items)
                  CalendarPlanTile(
                    item: item,
                    onTap: () async {
                      await context.push<void>(AppRoutes.groupPlan(group.id));

                      // Il Piano potrebbe essere stato modificato.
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

  /*
 * Apre il form di creazione.
 *
 * Il ViewModel del Calendario è condiviso con
 * la modale, senza crearne una seconda istanza.
 */
  Future<void> _openCreateSession(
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
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SessionForm(
                initialDay: vm.selectedDay,
                initialType: pomodoroOnly
                    ? CalendarEventType.pomodoro
                    : CalendarEventType.inPresence,
              ),
            ),
          ),
        );
      },
    );
  }

  /*
 * Apre il dettaglio di una sessione in presenza.
 *
 * Crea il ViewModel dei partecipanti soltanto
 * quando viene aperta la sessione selezionata.
 */
  void _showEventInfo(BuildContext context, CalendarEvent event) {
    final dio = context.read<Dio>();

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (_) {
        return ChangeNotifierProvider(
          create: (_) => ParticipantsViewModel(
            ParticipantsRepository(dio),
            ProfileRepository(dio),
            groupId: event.groupId,
            eventId: event.id,
          )..initialize(),
          child: PresenceSheet(event: event),
        );
      },
    );
  }
}
