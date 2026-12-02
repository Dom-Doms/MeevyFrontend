import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/calendar_event.dart';
import '../view_models/participants_view_model.dart';

/*
 * Dettaglio di una sessione in presenza.
 *
 * Mostra le informazioni dell'evento e permette
 * agli utenti del gruppo di iscriversi o uscire.
 *
 * Le richieste HTTP sono gestite dal ViewModel.
 */
class PresenceSheet extends StatelessWidget {
  final CalendarEvent event;

  const PresenceSheet({super.key, required this.event});

  String _formatDateTime(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ParticipantsViewModel>();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final start = event.scheduledStartAt?.toLocal();
    final end = event.scheduledEndAt?.toLocal();

    final ended = end != null && !DateTime.now().isBefore(end);

    final limit = event.participantLimit;
    final count = vm.participants.length;

    final full = limit != null && count >= limit;

    final busy = vm.isLoading || vm.isSaving;

    // Non abilitiamo le azioni prima di conoscere
    // l'identità dell'utente e gli iscritti.
    final canAct = vm.isLoaded && !busy;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sessione in presenza',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              event.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),

            if (event.description != null &&
                event.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(event.description!),
            ],

            const SizedBox(height: 20),

            if (start != null) ...[
              Row(
                children: [
                  Icon(Icons.schedule_outlined, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      end == null
                          ? _formatDateTime(start)
                          : '${_formatDateTime(start)}'
                                ' – ${_formatDateTime(end)}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],

            if (event.location != null &&
                event.location!.trim().isNotEmpty) ...[
              Row(
                children: [
                  Icon(Icons.place_outlined, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(event.location!)),
                ],
              ),
              const SizedBox(height: 14),
            ],

            if (ended)
              Text(
                'Sessione conclusa',
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),

            const SizedBox(height: 20),

            Divider(color: colors.outlineVariant),

            const SizedBox(height: 12),

            // Elenco degli utenti attualmente iscritti.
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
                if (vm.isLoaded)
                  Text(
                    limit == null ? '$count iscritti' : '$count / $limit',
                    style: theme.textTheme.bodyMedium,
                  ),
                IconButton(
                  tooltip: 'Aggiorna partecipanti',
                  onPressed: busy ? null : vm.load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),

            if (vm.isLoading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],

            if (vm.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(vm.errorMessage!, style: TextStyle(color: colors.error)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy ? null : vm.load,
                icon: const Icon(Icons.refresh),
                label: const Text('Riprova'),
              ),
            ],

            if (vm.isLoaded) ...[
              const SizedBox(height: 8),

              if (vm.participants.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Nessun partecipante iscritto.'),
                ),

              for (final participant in vm.participants)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      Icons.person_outline,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  title: Text(participant.displayName),
                ),

              const SizedBox(height: 16),

              if (vm.isJoined)
                OutlinedButton.icon(
                  onPressed: canAct
                      ? () async {
                          await vm.leave();
                        }
                      : null,
                  icon: const Icon(Icons.logout),
                  label: const Text('Abbandona sessione'),
                )
              else if (ended)
                const Text(
                  'Non è più possibile iscriversi '
                  'a questa sessione.',
                  textAlign: TextAlign.center,
                )
              else if (full)
                const Text(
                  'La sessione ha raggiunto '
                  'il numero massimo di partecipanti.',
                  textAlign: TextAlign.center,
                )
              else
                FilledButton.icon(
                  onPressed: canAct
                      ? () async {
                          await vm.join();
                        }
                      : null,
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Partecipa'),
                ),
            ],

            if (vm.actionError != null) ...[
              const SizedBox(height: 12),
              Text(
                vm.actionError!,
                style: TextStyle(color: colors.error),
                textAlign: TextAlign.center,
              ),
            ],

            if (vm.isSaving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],

            const SizedBox(height: 24),

            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Chiudi'),
            ),
          ],
        ),
      ),
    );
  }
}
