
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_routes.dart';

import '../../data/models/personal_flashcard.dart';
import '../view_models/subject_flashcards_view_model.dart';

import 'flashcard_actions.dart';

/*
 * Visualizza le flashcard personali della materia.
 * L'utente può crearle, aprirne il dettaglio
 * e avviare una sessione di ripasso.
 */
class SubjectFlashcardsTab extends StatelessWidget {
  const SubjectFlashcardsTab({super.key});

  // Apre il dettaglio della flashcard tramite GoRouter.
  void _openDetail(
      BuildContext context,
      SubjectFlashcardsViewModel viewModel,
      PersonalFlashcard card,
      ) {
    context.go(
      AppRoutes.flashcard(
        viewModel.subjectId,
        card.id,
      ),
    );
  }

  /*
   * Avvia una sessione di ripasso.
   * SubjectRoutes si occupa di creare una copia stabile
   * delle flashcard utilizzate durante la sessione.
   */
  void _startReview(
      BuildContext context,
      SubjectFlashcardsViewModel viewModel,
      ) {
    if (viewModel.isLoading ||
        viewModel.isSaving ||
        viewModel.cards.isEmpty) {
      return;
    }

    context.go(
      AppRoutes.review(viewModel.subjectId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel =
    context.watch<SubjectFlashcardsViewModel>();

    if (viewModel.isLoading && viewModel.cards.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (viewModel.errorMessage != null) {
      return Center(
        child: FilledButton(
          onPressed: viewModel.load,
          child: const Text(
            'Errore di caricamento · Riprova',
          ),
        ),
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            // Mostra il ripasso solo se ci sono flashcard.
            if (viewModel.cards.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  16, 12, 16, 4,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: viewModel.isLoading ||
                        viewModel.isSaving
                        ? null
                        : () => _startReview(
                      context,
                      viewModel,
                    ),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Avvia ripasso'),
                  ),
                ),
              ),

            if (viewModel.isSaving)
              const LinearProgressIndicator(),

            Expanded(
              child: RefreshIndicator(
                onRefresh: viewModel.load,
                child: ListView.builder(
                  physics:
                  const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    12, 12, 12, 96,
                  ),
                  itemCount: viewModel.cards.length,
                  itemBuilder: (context, index) {
                    final card = viewModel.cards[index];

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        leading:
                        const Icon(Icons.style_outlined),
                        title: Text(
                          card.question,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Visualizza la flashcard',
                          ),
                        ),
                        trailing:
                        const Icon(Icons.chevron_right),
                        onTap: () => _openDetail(
                          context,
                          viewModel,
                          card,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),

        // Crea una flashcard nella materia corrente.
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: 'add_personal_flashcard',
            tooltip: 'Crea flashcard',
            onPressed: viewModel.isSaving
                ? null
                : () => FlashcardActions.showForm(
              context,
              viewModel,
            ),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
