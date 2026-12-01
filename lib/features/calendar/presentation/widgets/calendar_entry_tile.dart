import 'package:flutter/material.dart';

import '../../../plan/data/models/plan_item.dart';
import '../../data/models/calendar_event.dart';

/*
 * Card di una sessione del calendario.
 */
class CalendarEventTile extends StatelessWidget {
  final CalendarEvent event;
  final VoidCallback? onTap;

  const CalendarEventTile({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isPresence = event.type == CalendarEventType.inPresence;

    final color = isPresence
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFFD8A63A);

    return _EntryCard(
      icon: isPresence ? Icons.groups_outlined : Icons.timer_outlined,
      color: color,
      label: isPresence ? 'In presenza' : 'Pomodoro',
      title: event.title,
      subtitle: _subtitle(),
      onTap: onTap,
    );
  }

  String _subtitle() {
    final start = event.scheduledStartAt?.toLocal();
    final end = event.scheduledEndAt?.toLocal();

    final parts = <String>[];

    if (start != null) {
      final time = _formatTime(start);

      if (end != null) {
        parts.add('$time – ${_formatTime(end)}');
      } else {
        parts.add(time);
      }
    }

    final location = event.location?.trim();

    if (location != null && location.isNotEmpty) {
      parts.add(location);
    }

    if (parts.isEmpty) return 'Orario da definire';

    return parts.join(' · ');
  }

  String _formatTime(DateTime date) {
    final hours = date.hour.toString().padLeft(2, '0');
    final minutes = date.minute.toString().padLeft(2, '0');

    return '$hours:$minutes';
  }
}

/*
 * Card di un'attività del Piano con scadenza.
 *
 * Il completamento rimane gestito dal Piano:
 * qui non duplichiamo la logica di modifica.
 */
class CalendarPlanTile extends StatelessWidget {
  final PlanItem item;
  final VoidCallback? onTap;

  const CalendarPlanTile({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    return _EntryCard(
      icon: item.completed ? Icons.task_alt : Icons.check_box_outline_blank,
      color: const Color(0xFFD97982),
      label: 'Scadenza',
      title: item.text,
      subtitle: item.completed
          ? 'Attività completata'
          : 'Attività da completare',
      completed: item.completed,
      onTap: onTap,
    );
  }
}

/*
 * Aspetto condiviso delle card.
 *
 * Utilizza la tipografia e i colori del tema Meevy.
 */
class _EntryCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String title;
  final String subtitle;
  final bool completed;
  final VoidCallback? onTap;

  const _EntryCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.title,
    required this.subtitle,
    this.completed = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
