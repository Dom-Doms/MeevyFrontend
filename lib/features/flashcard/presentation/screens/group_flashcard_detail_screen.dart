import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/group_flashcards_view_model.dart';
import '../widgets/subject_picker.dart';
import 'package:dio/dio.dart';

import '../../data/repositories/lease_repository.dart';
import '../widgets/flashcard_editor.dart';

/*
 * Dettaglio di una flashcard condivisa.
 *
 * Legge i dati dal ViewModel comune alla sezione.
 * Le operazioni di modifica verranno aggiunte
 * insieme alla gestione dei lease.
 */
class GroupFlashcardDetailScreen extends StatelessWidget {
  final int cardId;

  const GroupFlashcardDetailScreen({super.key, required this.cardId});

  /*
 * Duplica la flashcard condivisa nella materia
 * personale selezionata dall'utente.
 *
 * Non modifica la flashcard originale.
 */
  Future<void> _duplicate(
    BuildContext context,
    GroupFlashcardsViewModel vm,
  ) async {
    final subjectId = await SubjectPicker.pick(context);

    if (!context.mounted || subjectId == null) {
      return;
    }

    final success = await vm.duplicate(cardId: cardId, subjectId: subjectId);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Flashcard copiata nella materia personale.'
              : (vm.actionError ?? 'Impossibile duplicare la flashcard.'),
        ),
      ),
    );
  }


/*
 * Apre l'editor protetto dal lease.
 *
 * Il backend controlla che l'utente sia
 * proprietario o Editor autorizzato.
 */
  Future<void> _edit(
      BuildContext context,
      GroupFlashcardsViewModel vm,
      ) async {
    final dio = context.read<Dio>();
    final leaseRepository = LeaseRepository(dio);

    await FlashcardEditor.open(
      context: context,
      cardId: cardId,
      leaseRepository: leaseRepository,

      // Richiede l'accesso esclusivo alla flashcard.
      acquire: () => leaseRepository.acquireGroup(
        groupId: vm.groupId,
        cardId: cardId,
      ),

      // Recupera i dati aggiornati dopo
      // aver acquisito il lease.
      load: () async {
        final card = await vm.getById(cardId);

        return (
        question: card.question,
        answer: card.answer,
        version: card.version,
        );
      },

      // Invia la modifica al backend.
      save: (question, answer, version, token) =>
          vm.update(
            cardId: cardId,
            question: question,
            answer: answer,
            version: version,
            token: token,
          ),

      errorText: () => vm.actionError,
    );

    // Aggiorna il dettaglio dopo la chiusura dell'editor.
    if (context.mounted) {
      await vm.load();
    }
  }


  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupFlashcardsViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final matches = vm.cards.where((card) => card.id == cardId);

    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dettaglio flashcard')),
        body: Center(
          child: vm.isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      vm.errorMessage ?? 'Flashcard non disponibile.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: vm.isLoading ? null : vm.load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Riprova'),
                    ),
                  ],
                ),
        ),
      );
    }

    final card = matches.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Dettaglio flashcard')),

      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.style_outlined,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    card.isOwner
                        ? 'La tua flashcard condivisa'
                        : 'Flashcard del gruppo',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _DetailSection(
              title: 'Domanda',
              content: card.question,
              icon: Icons.help_outline,
            ),

            const SizedBox(height: 16),

            _DetailSection(
              title: 'Risposta',
              content: card.answer,
              icon: Icons.menu_book_outlined,
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Icon(
                  card.canEdit
                      ? Icons.edit_outlined
                      : Icons.visibility_outlined,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    card.canEdit
                        ? 'Hai il permesso di modifica.'
                        : 'Puoi consultare questa flashcard.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),


            // Il pulsante è visibile soltanto agli utenti
            // autorizzati a modificare la flashcard.
            if (card.canEdit) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: vm.isLoading || vm.isSaving
                      ? null
                      : () => _edit(context, vm),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifica flashcard'),
                ),
              ),

              const SizedBox(height: 12),
            ],


            // Pulsante su una riga separata.
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: vm.isLoading || vm.isSaving
                    ? null
                    : () => _duplicate(context, vm),
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Duplica in una materia'),
              ),
            ),

            if (vm.isSaving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

/*
 * Sezione grafica per domanda e risposta.
 * Riprende le card del dettaglio personale.
 */
class _DetailSection extends StatelessWidget {
  final String title;
  final String content;
  final IconData icon;

  const _DetailSection({
    required this.title,
    required this.content,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(content, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
