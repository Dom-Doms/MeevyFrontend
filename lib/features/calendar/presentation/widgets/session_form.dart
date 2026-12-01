import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/calendar_event.dart';
import '../../data/models/create_session_request.dart';
import '../view_models/calendar_view_model.dart';

/*
 * Form per creare una sessione del gruppo.
 *
 * I dati comuni sono condivisi.
 * La configurazione specifica dipende dal tipo scelto.
 *
 * La chiamata HTTP rimane nel Repository,
 * attraverso CalendarViewModel.
 */
class SessionForm extends StatefulWidget {
  const SessionForm({
    super.key,
    required this.initialDay,
    this.initialType = CalendarEventType.inPresence,
    this.pomodoroOnly = false,
  });

  final DateTime initialDay;
  final CalendarEventType initialType;
  final bool pomodoroOnly;

  @override
  State<SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends State<SessionForm> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _limitController = TextEditingController(text: '10');

  late CalendarEventType _type;
  SessionStartMode _startMode = SessionStartMode.scheduled;

  int _studyMinutes = 25;
  int _breakMinutes = 5;
  int _cycleCount = 4;

  late DateTime _start;
  late DateTime _end;

  String? _dateError;

  @override
  void initState() {
    super.initState();

    // Utilizza il tipo scelto dalla schermata chiamante.
    _type = widget.initialType;

    final now = DateTime.now();
    final selected = widget.initialDay;

    final candidate = DateTime(
      selected.year,
      selected.month,
      selected.day,
      now.hour + 1,
    );

    _start = candidate.isAfter(now)
        ? candidate
        : now.add(const Duration(hours: 1));

    _end = _start.add(const Duration(hours: 2));
  }

  String _formatDateTime(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  /*
   * Seleziona data e ora locali.
   * Il DTO convertirà l'istante in UTC per l'API.
   */
  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );

    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );

    if (time == null || !mounted) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Widget _dateButton({
    required String label,
    required DateTime date,
    required bool enabled,
    required ValueChanged<DateTime> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: !enabled
              ? null
              : () async {
                  final selected = await _pickDateTime(date);

                  if (selected == null || !mounted) return;

                  setState(() {
                    _dateError = null;
                    onSelected(selected);
                  });
                },
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(_formatDateTime(date)),
        ),
      ],
    );
  }

  Widget _minutesField({
    required String label,
    required int value,
    required List<int> options,
    required bool enabled,
    required ValueChanged<int> onChanged,
    String unit = 'min',
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options.map((value) {
        return DropdownMenuItem<int>(value: value, child: Text('$value $unit'));
      }).toList(),
      onChanged: enabled
          ? (value) {
              if (value != null) {
                setState(() => onChanged(value));
              }
            }
          : null,
    );
  }

  /*
   * Valida e invia la richiesta.
   *
   * Il backend rimane responsabile delle
   * validazioni definitive e dei permessi.
   */
  Future<void> _submit() async {
    final vm = context.read<CalendarViewModel>();

    if (vm.isSaving || vm.isLoading) return;

    setState(() => _dateError = null);

    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();

    if (_type == CalendarEventType.inPresence) {
      if (!_end.isAfter(_start) || !_end.isAfter(now)) {
        setState(() {
          _dateError =
              'La fine deve essere successiva all’inizio '
              'e non può essere già trascorsa.';
        });
        return;
      }
    }

    if (_type == CalendarEventType.pomodoro &&
        _startMode == SessionStartMode.scheduled &&
        !_start.isAfter(now)) {
      setState(() {
        _dateError = 'Seleziona un orario futuro.';
      });
      return;
    }

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final limit = int.parse(_limitController.text.trim());

    final request = _type == CalendarEventType.inPresence
        ? CreateSessionRequest.inPresence(
            title: title,
            description: description.isEmpty ? null : description,
            location: _locationController.text.trim(),
            start: _start,
            end: _end,
            participantLimit: limit,
          )
        : CreateSessionRequest.pomodoro(
            title: title,
            description: description.isEmpty ? null : description,
            participantLimit: limit,
            studyMinutes: _studyMinutes,
            breakMinutes: _breakMinutes,
            cycleCount: _cycleCount,
            startMode: _startMode,
            scheduledStartAt: _startMode == SessionStartMode.scheduled
                ? _start
                : null,
          );

    final success = await vm.createSession(request);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final busy = vm.isSaving || vm.isLoading;
    final isPomodoro = _type == CalendarEventType.pomodoro;

    final totalMinutes = (_studyMinutes + _breakMinutes) * _cycleCount;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Nuova sessione',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: busy ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                tooltip: 'Chiudi',
              ),
            ],
          ),


          if (!widget.pomodoroOnly) ...[
            const SizedBox(height: 20),

            SegmentedButton<CalendarEventType>(
              segments: const [
                ButtonSegment(
                  value: CalendarEventType.inPresence,
                  label: Text('In presenza'),
                  icon: Icon(Icons.groups_outlined),
                ),
                ButtonSegment(
                  value: CalendarEventType.pomodoro,
                  label: Text('Pomodoro'),
                  icon: Icon(Icons.timer_outlined),
                ),
              ],
              selected: {_type},
              onSelectionChanged: busy
                  ? null
                  : (values) {
                setState(() {
                  _type = values.first;
                  _dateError = null;
                });
              },
            ),
          ],

          const SizedBox(height: 20),


          TextFormField(
            controller: _titleController,
            enabled: !busy,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Titolo',
              prefixIcon: Icon(Icons.edit_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Inserisci un titolo.';
              }
              return null;
            },
          ),

          const SizedBox(height: 12),

          TextFormField(
            controller: _descriptionController,
            enabled: !busy,
            maxLength: 1000,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Descrizione (facoltativa)',
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 12),

          TextFormField(
            controller: _limitController,
            enabled: !busy,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Numero massimo di partecipanti',
              prefixIcon: Icon(Icons.people_outline),
            ),
            validator: (value) {
              final limit = int.tryParse(value?.trim() ?? '');

              if (limit == null || limit <= 0) {
                return 'Inserisci un numero positivo.';
              }

              return null;
            },
          ),

          const SizedBox(height: 20),

          if (!isPomodoro) ...[
            TextFormField(
              controller: _locationController,
              enabled: !busy,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Luogo',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (value) {
                if (_type == CalendarEventType.inPresence &&
                    (value == null || value.trim().isEmpty)) {
                  return 'Il luogo è obbligatorio.';
                }
                return null;
              },
            ),

            const SizedBox(height: 12),

            _dateButton(
              label: 'Inizio',
              date: _start,
              enabled: !busy,
              onSelected: (date) {
                _start = date;

                if (!_end.isAfter(_start)) {
                  _end = _start.add(const Duration(hours: 2));
                }
              },
            ),

            const SizedBox(height: 14),

            _dateButton(
              label: 'Fine',
              date: _end,
              enabled: !busy,
              onSelected: (date) => _end = date,
            ),
          ] else ...[
            Text('Modalità di avvio', style: theme.textTheme.titleMedium),

            const SizedBox(height: 10),

            SegmentedButton<SessionStartMode>(
              segments: const [
                ButtonSegment(
                  value: SessionStartMode.now,
                  label: Text('Subito'),
                ),
                ButtonSegment(
                  value: SessionStartMode.scheduled,
                  label: Text('Programmata'),
                ),
              ],
              selected: {_startMode},
              onSelectionChanged: busy
                  ? null
                  : (values) {
                      setState(() {
                        _startMode = values.first;
                        _dateError = null;
                      });
                    },
            ),

            if (_startMode == SessionStartMode.scheduled) ...[
              const SizedBox(height: 16),
              _dateButton(
                label: 'Data e ora di inizio',
                date: _start,
                enabled: !busy,
                onSelected: (date) => _start = date,
              ),
            ],

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _minutesField(
                    label: 'Studio',
                    value: _studyMinutes,
                    options: const [15, 25, 40, 50],
                    enabled: !busy,
                    onChanged: (value) => _studyMinutes = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _minutesField(
                    label: 'Pausa',
                    value: _breakMinutes,
                    options: const [5, 10, 15],
                    enabled: !busy,
                    onChanged: (value) => _breakMinutes = value,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _minutesField(
              label: 'Numero di cicli',
              value: _cycleCount,
              options: const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
              unit: 'cicli',
              enabled: !busy,
              onChanged: (value) => _cycleCount = value,
            ),

            const SizedBox(height: 16),

            Card(
              color: colors.primaryContainer,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Durata complessiva',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$totalMinutes minuti',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      '$_cycleCount cicli · '
                      '$_studyMinutes min studio · '
                      '$_breakMinutes min pausa',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (_dateError != null) ...[
            const SizedBox(height: 12),
            Text(_dateError!, style: TextStyle(color: colors.error)),
          ],

          if (vm.actionError != null) ...[
            const SizedBox(height: 12),
            Text(vm.actionError!, style: TextStyle(color: colors.error)),
          ],

          const SizedBox(height: 24),

          if (busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
          ],

          FilledButton.icon(
            onPressed: busy ? null : _submit,
            icon: const Icon(Icons.add),
            label: Text(busy ? 'Creazione in corso...' : 'Crea sessione'),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _limitController.dispose();
    super.dispose();
  }
}
