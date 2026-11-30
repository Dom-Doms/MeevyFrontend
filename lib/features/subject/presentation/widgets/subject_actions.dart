import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/subject.dart';
import '../view_models/subjects_view_model.dart';

abstract final class SubjectActions {
  // Crea o rinomina una materia.
  static Future<void> showForm(
      BuildContext context, {
        Subject? subject,
      }) async {
    final formKey = GlobalKey<FormState>();
    String name = subject?.name ?? '';

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          subject == null
              ? 'Nuova materia'
              : 'Rinomina materia',
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 150,
            decoration: const InputDecoration(
              labelText: 'Nome della materia',
            ),
            onChanged: (value) => name = value,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Inserisci un nome.';
              }

              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, name.trim());
              }
            },
            child: Text(
              subject == null ? 'Crea' : 'Salva',
            ),
          ),
        ],
      ),
    );

    if (result == null || !context.mounted) return;

    final viewModel = context.read<SubjectsViewModel>();

    final success = subject == null
        ? await viewModel.create(result)
        : await viewModel.update(subject.id, result);

    if (!success && context.mounted) {
      _showError(context, viewModel.saveError);
    }
  }

  // Restituisce true soltanto se l'eliminazione riesce.
  static Future<bool> delete(
      BuildContext context,
      Subject subject,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Elimina materia?'),
        content: Text(
          'Vuoi eliminare "${subject.name}"?\n\n'
              'Gli appunti e le flashcard rimarranno salvati, '
              'ma non saranno più associati a questa materia. '
              'La checklist verrà eliminata.\n\n'
              'L’operazione non può essere annullata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              false,
            ),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
              Theme.of(context).colorScheme.error,
              foregroundColor:
              Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(
              dialogContext,
              true,
            ),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return false;
    }

    final viewModel = context.read<SubjectsViewModel>();
    final success = await viewModel.delete(subject.id);

    if (!success && context.mounted) {
      _showError(context, viewModel.saveError);
    }

    return success;
  }

  static void _showError(
      BuildContext context,
      String? message,
      ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message ?? 'Operazione non completata.',
        ),
      ),
    );
  }
}