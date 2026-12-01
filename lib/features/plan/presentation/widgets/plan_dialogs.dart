import 'package:flutter/material.dart';

import '../../data/models/plan_item.dart';

/*
 * Dati restituiti dal dialog di un'attività.
 *
 * Il dialog raccoglie i valori ma non effettua
 * richieste HTTP.
 */
typedef PlanItemInput = ({String text, DateTime? dueDate});

/*
 * Dialog per creare o rinominare un piano.
 */
class PlanTitleDialog extends StatefulWidget {
  final String? initialTitle;

  const PlanTitleDialog({super.key, this.initialTitle});

  @override
  State<PlanTitleDialog> createState() => _PlanTitleDialogState();
}

class _PlanTitleDialogState extends State<PlanTitleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.initialTitle ?? '');
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initialTitle != null;

    return AlertDialog(
      title: Text(editing ? 'Rinomina piano' : 'Crea piano di studio'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 150,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Titolo del piano',
            hintText: 'Es. Preparazione esame SQL',
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Inserisci un titolo';
            }

            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(editing ? 'Salva' : 'Crea'),
        ),
      ],
    );
  }
}

/*
 * Dialog per aggiungere o modificare una
 * singola attività del piano condiviso.
 *
 * La scadenza è facoltativa.
 */
class PlanItemDialog extends StatefulWidget {
  final PlanItem? item;

  const PlanItemDialog({super.key, this.item});

  @override
  State<PlanItemDialog> createState() => _PlanItemDialogState();
}

class _PlanItemDialogState extends State<PlanItemDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _controller;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.item?.text ?? '');

    _dueDate = widget.item?.dueDate;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Scadenza attività',
    );

    if (!mounted || picked == null) return;

    setState(() {
      _dueDate = picked;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(
      context,
    ).pop<PlanItemInput>((text: _controller.text.trim(), dueDate: _dueDate));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;

    return AlertDialog(
      title: Text(editing ? 'Modifica attività' : 'Nuova attività'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _controller,
                autofocus: true,
                maxLength: 1000,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Attività',
                  hintText: 'Es. Ripassare il capitolo 3',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Inserisci un’attività';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  _dueDate == null
                      ? 'Aggiungi scadenza'
                      : _formatDate(_dueDate!),
                ),
              ),

              if (_dueDate != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _dueDate = null;
                      });
                    },
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Rimuovi scadenza'),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(editing ? 'Salva' : 'Aggiungi'),
        ),
      ],
    );
  }
}
