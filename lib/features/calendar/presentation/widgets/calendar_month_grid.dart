import 'package:flutter/material.dart';

import '../../data/models/calendar_event.dart';
import '../view_models/calendar_view_model.dart';

/*
 * Griglia mensile del calendario.
 *
 * Mostra gli indicatori delle sessioni in presenza,
 * dei Pomodori e delle scadenze del Piano.
 */
class CalendarMonthGrid extends StatelessWidget {
  final CalendarViewModel viewModel;

  const CalendarMonthGrid({super.key, required this.viewModel});

  static const _months = [
    'Gennaio',
    'Febbraio',
    'Marzo',
    'Aprile',
    'Maggio',
    'Giugno',
    'Luglio',
    'Agosto',
    'Settembre',
    'Ottobre',
    'Novembre',
    'Dicembre',
  ];

  static const _weekdays = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final month = viewModel.visibleMonth;

    final firstDay = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    // Flutter considera lunedì = 1.
    final initialOffset = firstDay.weekday - 1;

    // Completiamo sempre l'ultima settimana.
    final cellCount = ((initialOffset + daysInMonth + 6) ~/ 7) * 7;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Navigazione tra i mesi.
            Row(
              children: [
                IconButton(
                  tooltip: 'Mese precedente',
                  onPressed: () {
                    viewModel.changeMonth(-1);
                  },
                  icon: const Icon(Icons.chevron_left),
                ),

                Expanded(
                  child: Text(
                    '${_months[month.month - 1]} ${month.year}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Mese successivo',
                  onPressed: () {
                    viewModel.changeMonth(1);
                  },
                  icon: const Icon(Icons.chevron_right),
                ),

                TextButton(
                  onPressed: () {
                    final today = DateTime.now();
                    viewModel.goToMonth(today);
                    viewModel.selectDay(today);
                  },
                  child: const Text('Oggi'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Intestazione dei giorni della settimana.
            Row(
              children: [
                for (final day in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 3,
                mainAxisSpacing: 3,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, index) {
                final number = index - initialOffset + 1;

                // Celle vuote prima e dopo il mese.
                if (number < 1 || number > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final day = DateTime(month.year, month.month, number);

                return _buildDay(context, day);
              },
            ),

            const SizedBox(height: 14),

            // Legenda degli indicatori.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 8,
              children: [
                _legend('In presenza', colors.primary),
                _legend('Pomodoro', const Color(0xFFD8A63A)),
                _legend('Scadenza', const Color(0xFFD97982)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDay(BuildContext context, DateTime day) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final selected = _sameDay(day, viewModel.selectedDay);
    final today = _sameDay(day, DateTime.now());

    final events = viewModel.eventsForDay(day);
    final items = viewModel.itemsForDay(day);

    final hasPresence = events.any(
      (event) => event.type == CalendarEventType.inPresence,
    );

    final hasPomodoro = events.any(
      (event) => event.type == CalendarEventType.pomodoro,
    );

    final hasDeadline = items.isNotEmpty;

    return Material(
      color: selected
          ? colors.primary
          : today
          ? colors.primaryContainer
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => viewModel.selectDay(day),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: selected || today
                    ? FontWeight.w700
                    : FontWeight.normal,
                color: selected ? colors.onPrimary : colors.onSurface,
              ),
            ),

            const SizedBox(height: 4),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasPresence) _dot(selected ? Colors.white : colors.primary),
                if (hasPomodoro)
                  _dot(selected ? Colors.white : const Color(0xFFD8A63A)),
                if (hasDeadline)
                  _dot(selected ? Colors.white : const Color(0xFFD97982)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _legend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
