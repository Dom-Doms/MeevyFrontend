import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../plan/data/models/plan_item.dart';
import '../../data/models/calendar_event.dart';
import '../../data/models/group_calendar.dart';
import '../../data/repositories/calendar_repository.dart';
import '../../data/models/create_session_request.dart';

/*
 * Gestisce lo stato del Calendario condiviso.
 *
 * Ogni istanza appartiene a un gruppo.
 * Il Repository gestisce le API, mentre la View
 * osserva i cambiamenti tramite ChangeNotifier.
 */
class CalendarViewModel extends ChangeNotifier {
  final CalendarRepository _repository;
  final int groupId;
  final String zoneId;
  // La lista Pomodoro carica soltanto il giorno corrente.
  final bool todayOnly;

  late DateTime _visibleMonth;
  late DateTime _selectedDay;

  GroupCalendar? _calendar;

  bool _isLoading = false;
  bool _disposed = false;
  String? _errorMessage;
  bool _isSaving = false;
  String? _actionError;

  // Identifica l'ultima richiesta HTTP avviata.
  int _requestId = 0;

  CalendarViewModel(
    this._repository, {
    required this.groupId,
    required this.zoneId,
    this.todayOnly = false,
    DateTime? initialDate,
  }) {
    final today = initialDate ?? DateTime.now();

    _visibleMonth = DateTime(today.year, today.month);
    _selectedDay = DateTime(today.year, today.month, today.day);
  }

  DateTime get visibleMonth => _visibleMonth;
  DateTime get selectedDay => _selectedDay;

  GroupCalendar? get calendar => _calendar;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<CalendarEvent> get events => _calendar?.events ?? const [];

  List<PlanItem> get items => _calendar?.items ?? const [];
  bool get isSaving => _isSaving;
  String? get actionError => _actionError;

  /*
 * Carica gli eventi del calendario.
 *
 * Per la lista Pomodoro recupera soltanto
 * le sessioni del giorno corrente.
 *
 * Per il Calendario normale carica il mese.
 */
  Future<void> load() async {
    if (_disposed) return;

    if (todayOnly) {
      final now = DateTime.now();
      _visibleMonth = DateTime(now.year, now.month);
      _selectedDay = DateTime(now.year, now.month, now.day);
    }

    final requestId = ++_requestId;
    final month = _visibleMonth;

    final from = todayOnly ? _selectedDay : DateTime(month.year, month.month);

    final to = todayOnly
        ? DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day + 1)
        : DateTime(month.year, month.month + 1);

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getCalendar(
        groupId: groupId,
        from: from,
        to: to,
        zoneId: zoneId,
      );

      if (_disposed || requestId != _requestId) return;

      _calendar = result;
    } on DioException catch (error) {
      if (_disposed || requestId != _requestId) return;

      _errorMessage = _handleError(error);
    } on FormatException {
      if (_disposed || requestId != _requestId) return;

      _errorMessage = 'Risposta del calendario non valida.';
    } catch (_) {
      if (_disposed || requestId != _requestId) return;

      _errorMessage = 'Impossibile caricare il calendario.';
    } finally {
      if (!_disposed && requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
 * Crea una sessione del gruppo.
 *
 * Se la creazione riesce, aggiorna il Calendario
 * e seleziona il giorno della nuova sessione.
 *
 * Il caricamento successivo è distinto dalla POST:
 * un eventuale errore della GET non significa
 * che la sessione non sia stata creata.
 */
  Future<bool> createSession(CreateSessionRequest request) async {
    if (_disposed || _isSaving || _isLoading) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    CalendarEvent created;

    try {
      created = await _repository.createSession(
        groupId: groupId,
        request: request,
      );
    } on DioException catch (error) {
      if (!_disposed) {
        final status = error.response?.statusCode;

        if (status == 401) {
          _actionError = 'Sessione di accesso non valida.';
        } else if (status == 403 || status == 404) {
          _actionError = 'Non puoi creare sessioni in questo gruppo.';
        } else if (status == 400 || status == 409) {
          _actionError = 'Configurazione non valida o sessione non consentita.';
        } else if (error.response == null) {
          _actionError = 'Impossibile contattare il server.';
        } else {
          _actionError = 'Impossibile creare la sessione.';
        }
      }

      return false;
    } on FormatException {
      if (!_disposed) {
        _actionError =
            'Sessione inviata, ma risposta del server non valida. '
            'Controlla il calendario prima di riprovare.';
      }
      return false;
    } catch (_) {
      if (!_disposed) {
        _actionError =
            'Esito della creazione incerto. '
            'Controlla il calendario prima di riprovare.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }

    if (_disposed) return false;

    final start = created.scheduledStartAt?.toLocal();

    if (start != null) {
      _visibleMonth = DateTime(start.year, start.month);
      _selectedDay = DateTime(start.year, start.month, start.day);

      _calendar = null;
    }

    // La creazione è già riuscita.
    // Non ripetiamo la POST se il refresh fallisce.
    await load();

    return !_disposed;
  }

  /*
   * Cambia il mese visualizzato.
   *
   * DateTime gestisce automaticamente il passaggio
   * tra dicembre e gennaio.
   */
  Future<void> changeMonth(int offset) {
    final nextMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + offset,
    );

    return goToMonth(nextMonth);
  }

  /*
   * Apre un mese specifico.
   *
   * Rimuoviamo i dati del mese precedente per
   * non mostrare informazioni non più pertinenti.
   */
  Future<void> goToMonth(DateTime month) {
    if (_disposed) return Future.value();

    final normalized = DateTime(month.year, month.month);

    if (_sameMonth(normalized, _visibleMonth)) {
      return Future.value();
    }

    _visibleMonth = normalized;
    _selectedDay = DateTime(normalized.year, normalized.month);
    _calendar = null;
    _errorMessage = null;

    return load();
  }

  /*
   * Seleziona un giorno del mese visualizzato.
   *
   * Non effettuiamo una nuova GET: tutti i dati
   * del mese sono già disponibili in memoria.
   */
  void selectDay(DateTime day) {
    if (_disposed || !_sameMonth(day, _visibleMonth)) {
      return;
    }

    final normalized = DateTime(day.year, day.month, day.day);

    if (_sameDay(normalized, _selectedDay)) return;

    _selectedDay = normalized;
    notifyListeners();
  }

  /*
   * Recupera le attività del Piano con scadenza
   * nel giorno richiesto.
   *
   * PlanItem.dueDate è una LocalDate:
   * confrontiamo anno, mese e giorno senza
   * effettuare conversioni di fuso orario.
   */
  List<PlanItem> itemsForDay(DateTime day) {
    return List.unmodifiable(
      items.where((item) {
        final dueDate = item.dueDate;

        return dueDate != null && _sameDay(dueDate, day);
      }),
    );
  }

  /*
   * Recupera le sessioni che si svolgono nel giorno.
   *
   * Considera anche le sessioni che attraversano
   * la mezzanotte.
   *
   * Gli istanti UTC vengono convertiti nel fuso
   * locale del dispositivo.
   */
  List<CalendarEvent> eventsForDay(DateTime day) {
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = DateTime(day.year, day.month, day.day + 1);

    final result = events.where((event) {
      final start = event.scheduledStartAt?.toLocal();
      final end = event.scheduledEndAt?.toLocal();

      if (start == null) return false;

      // L'evento inizia dopo la fine del giorno.
      if (!start.isBefore(endOfDay)) return false;

      // Una sessione senza fine viene associata
      // al giorno in cui inizia.
      if (end == null) {
        return !start.isBefore(startOfDay);
      }

      // L'inizio è incluso e la fine esclusa.
      return end.isAfter(startOfDay);
    }).toList();

    result.sort((a, b) {
      return a.scheduledStartAt!.compareTo(b.scheduledStartAt!);
    });

    return List.unmodifiable(result);
  }

  // Elementi della data attualmente selezionata.
  List<CalendarEvent> get selectedEvents => eventsForDay(_selectedDay);

  List<PlanItem> get selectedItems => itemsForDay(_selectedDay);

  // Indica se un giorno contiene elementi.
  bool hasEntriesOn(DateTime day) {
    return eventsForDay(day).isNotEmpty || itemsForDay(day).isNotEmpty;
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _sameMonth(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }

  /*
   * Traduce gli errori del backend in messaggi
   * comprensibili per l'utente.
   */
  String _handleError(DioException error) {
    final status = error.response?.statusCode;

    if (status == 401) {
      return 'Sessione non più valida.';
    }

    if (status == 403) {
      return 'Non hai i permessi necessari.';
    }

    if (status == 404) {
      return 'Gruppo non disponibile.';
    }

    if (status == 400) {
      return 'Intervallo del calendario non valido.';
    }

    if (error.response == null) {
      return 'Impossibile contattare il server.';
    }

    return 'Impossibile caricare il calendario.';
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    super.dispose();
  }
}
