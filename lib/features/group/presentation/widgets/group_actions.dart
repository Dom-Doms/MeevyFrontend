import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/study_group.dart';
import '../view_models/groups_view_model.dart';
import 'group_form_dialog.dart';

abstract final class GroupActions {
  // Crea o modifica un gruppo utilizzando lo stesso form.
  static Future<StudyGroup?> save(
      BuildContext context, {
        StudyGroup? group,
      }) async {
    final result = await showDialog<
        ({String name, String? description})>(
      context: context,
      builder: (_) => GroupFormDialog(group: group),
    );

    if (result == null || !context.mounted) {
      return null;
    }

    final viewModel = context.read<GroupsViewModel>();

    final saved = await viewModel.save(
      groupId: group?.id,
      name: result.name,
      description: result.description,
    );

    if (saved == null && context.mounted) {
      _showError(context, viewModel.saveError);
    }

    return saved;
  }

  // Richiede conferma e delega l'uscita al ViewModel.
  static Future<bool> leave(
      BuildContext context,
      StudyGroup group,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abbandona gruppo'),
        content: Text(
          'Vuoi abbandonare il gruppo ${group.name}? '
              'Per rientrare avrai bisogno di un nuovo invito.',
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
            onPressed: () => Navigator.pop(
              dialogContext,
              true,
            ),
            child: const Text('Abbandona'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return false;
    }

    final viewModel = context.read<GroupsViewModel>();

    final success = await viewModel.leaveGroup(group.id);

    if (!context.mounted) return success;

    if (!success) {
      _showError(context, viewModel.saveError);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hai abbandonato il gruppo.'),
        ),
      );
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