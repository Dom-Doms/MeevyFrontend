import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/flashcard_content.dart';
import '../view_models/group_flashcards_view_model.dart';

import 'flashcard_review_screen.dart';

/*
 * Prepara il ripasso delle flashcard condivise.
 *
 * Conserva una copia stabile delle flashcard
 * per evitare che un aggiornamento dell'elenco
 * modifichi una sessione già iniziata.
 */
class GroupFlashcardsReviewPage extends StatefulWidget {
  const GroupFlashcardsReviewPage({super.key});

  @override
  State<GroupFlashcardsReviewPage> createState() =>
      _GroupFlashcardsReviewPageState();
}

class _GroupFlashcardsReviewPageState extends State<GroupFlashcardsReviewPage> {
  List<FlashcardContent>? _cards;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final vm = context.watch<GroupFlashcardsViewModel>();

    // Acquisisce i dati una sola volta.
    if (_cards == null && !vm.isLoading && vm.errorMessage == null) {
      _cards = List<FlashcardContent>.unmodifiable(vm.cards);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Riutilizziamo la schermata di ripasso personale.
    if (_cards != null) {
      return FlashcardReviewScreen(
        subjectName: 'Flashcard condivise',
        cards: _cards!,
      );
    }

    final vm = context.watch<GroupFlashcardsViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ripasso flashcard')),
      body: Center(
        child: vm.errorMessage != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(vm.errorMessage!),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: vm.load,
                    child: const Text('Riprova'),
                  ),
                ],
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
