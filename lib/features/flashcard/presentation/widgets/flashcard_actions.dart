import 'package:flutter/material.dart';

import '../../data/models/personal_flashcard.dart';
import '../view_models/subject_flashcards_view_model.dart';

import 'package:dio/dio.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/flashcards_repository.dart';
import '../../data/repositories/lease_repository.dart';
import 'flashcard_editor.dart';

abstract final class FlashcardActions {
  // Dialog condiviso per creazione e modifica.
  static Future<void> showForm(
    BuildContext context,
    SubjectFlashcardsViewModel viewModel, [
    PersonalFlashcard? card,
  ]) async {
    // Per una flashcard esistente utilizziamo
    // l'editor protetto dal lease.
    if (card != null) {
      final dio = context.read<Dio>();

      final leaseRepository = LeaseRepository(dio);
      final cardsRepository = FlashcardsRepository(dio);

      await FlashcardEditor.open(
        context: context,
        cardId: card.id,
        leaseRepository: leaseRepository,

        acquire: () => leaseRepository.acquireOwner(card.id),

        // Recupera la versione più recente dal server.
        load: () async {
          final latest = await cardsRepository.getById(card.id);

          if (latest.version == null) {
            throw const FormatException('Versione della flashcard mancante.');
          }

          return (
            question: latest.question,
            answer: latest.answer,
            version: latest.version!,
          );
        },

        save: (question, answer, version, token) => viewModel.update(
          card,
          question,
          answer,
          version: version,
          token: token,
        ),

        errorText: () => viewModel.actionError,
      );

      return;
    }

    String question = card?.question ?? '';
    String answer = card?.answer ?? '';

    final key = GlobalKey<FormState>();

    final result = await showDialog<({String question, String answer})>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(card == null ? 'Nuova flashcard' : 'Modifica flashcard'),
        content: Form(
          key: key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: question,
                  maxLines: 3,
                  onChanged: (value) => question = value,
                  decoration: const InputDecoration(labelText: 'Domanda'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Inserisci una domanda.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: answer,
                  maxLines: 4,
                  onChanged: (value) => answer = value,
                  decoration: const InputDecoration(labelText: 'Risposta'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Inserisci una risposta.'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(dialogContext, (
                  question: question.trim(),
                  answer: answer.trim(),
                ));
              }
            },
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    if (result == null || !context.mounted) return;

    // La creazione non richiede un lease.
    final success = await viewModel.create(result.question, result.answer);

    if (!success && context.mounted) {
      _showError(context, viewModel);
    }
  }

  // Richiede conferma prima di eliminare una flashcard.
  static Future<void> delete(
    BuildContext context,
    SubjectFlashcardsViewModel viewModel,
    PersonalFlashcard card,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Elimina flashcard?'),
        content: Text(card.question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    if (!await viewModel.delete(card) && context.mounted) {
      _showError(context, viewModel);
    }
  }

  static void _showError(
    BuildContext context,
    SubjectFlashcardsViewModel viewModel,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(viewModel.actionError ?? 'Operazione non completata.'),
      ),
    );
  }
}
