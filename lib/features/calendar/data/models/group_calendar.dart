import '../../../plan/data/models/plan_item.dart';
import 'calendar_event.dart';

/*
 * Contenuto aggregato del calendario di gruppo.
 *
 * Contiene:
 * - sessioni in presenza e Pomodoro;
 * - attività del Piano con scadenza.
 *
 * Riutilizziamo PlanItem, senza duplicarne il modello.
 */
class GroupCalendar {
  final List<CalendarEvent> events;
  final List<PlanItem> items;

  GroupCalendar({
    required List<CalendarEvent> events,
    required List<PlanItem> items,
  }) : events = List.unmodifiable(events),
       items = List.unmodifiable(items);

  factory GroupCalendar.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'];
    final rawItems = json['items'];

    if (rawEvents is! List || rawItems is! List) {
      throw const FormatException('Risposta del calendario non valida.');
    }

    return GroupCalendar(
      events: rawEvents.map((value) {
        return CalendarEvent.fromJson(Map<String, dynamic>.from(value as Map));
      }).toList(),
      items: rawItems.map((value) {
        return PlanItem.fromJson(Map<String, dynamic>.from(value as Map));
      }).toList(),
    );
  }
}
