
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/subject.dart';
import '../widgets/subject_card.dart';
import '../widgets/subject_actions.dart';
import '../view_models/subjects_view_model.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../app/widgets/meevy_page_header.dart';

/*
 * Visualizza le materie personali dell'utente.
 * Permette di cercare, ordinare, creare, modificare
 * ed eliminare le materie e accedere al loro dettaglio.
 */
class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

/*
 * Gestisce ricerca e ordinamento delle materie.
 * La navigazione verso il dettaglio è affidata a GoRouter.
 */
class _SubjectsScreenState extends State<SubjectsScreen> {
  final _searchController = TextEditingController();

  bool _ascending = true;

  // Filtra e ordina una copia dell'elenco originale.
  List<Subject> _visibleSubjects(List<Subject> subjects) {
    final query = _searchController.text
        .trim()
        .toLowerCase();

    final result = subjects.where((subject) {
      return subject.name.toLowerCase().contains(query);
    }).toList();

    result.sort((first, second) {
      final comparison = first.name.toLowerCase().compareTo(
        second.name.toLowerCase(),
      );

      return _ascending ? comparison : -comparison;
    });

    return result;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SubjectsViewModel>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Aggiungi materia',
        onPressed: viewModel.isSaving || viewModel.isLoading
            ? null
            : () => SubjectActions.showForm(context),
        child: const Icon(Icons.add),
      ),

      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),

            if (viewModel.isSaving)
              const LinearProgressIndicator(),

            Expanded(
              child: _buildSubjects(viewModel),
            ),
          ],
        ),
      ),
    );
  }

  // Intestazione con ricerca e ordinamento delle materie.
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20, 12, 20, 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MeevyPageHeader(
            title: 'Le tue materie',
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cerca una materia...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                      tooltip: 'Cancella ricerca',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              PopupMenuButton<bool>(
                tooltip: 'Ordina materie',
                initialValue: _ascending,
                icon: const Icon(Icons.sort),
                onSelected: (value) {
                  setState(() => _ascending = value);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: true,
                    child: Text('Nome A-Z'),
                  ),
                  PopupMenuItem(
                    value: false,
                    child: Text('Nome Z-A'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Gestisce caricamento, errori, elenco vuoto e griglia.
  Widget _buildSubjects(SubjectsViewModel viewModel) {
    if (viewModel.isLoading &&
        viewModel.subjects.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (viewModel.errorMessage != null &&
        viewModel.subjects.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(viewModel.errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: viewModel.load,
              child: const Text('Riprova'),
            ),
          ],
        ),
      );
    }

    final subjects = _visibleSubjects(
      viewModel.subjects,
    );

    if (subjects.isEmpty) {
      return RefreshIndicator(
        onRefresh: viewModel.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            const Icon(
              Icons.menu_book_outlined,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              viewModel.subjects.isEmpty
                  ? 'Non hai ancora creato materie.'
                  : 'Nessuna materia trovata.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    /*
     * La griglia si adatta alla larghezza disponibile.
     * Su uno smartphone normalmente mostra due colonne.
     */
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          16, 0, 16, 96,
        ),
        gridDelegate:
        const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisExtent: 190,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];

          return SubjectCard(
            key: ValueKey(subject.id),
            subject: subject,
            progress: viewModel.progressFor(subject.id),
            isSaving: viewModel.isSaving || viewModel.isLoading,

            // Apre la materia tramite il router centrale.
            onOpen: () => context.go(
              AppRoutes.subject(subject.id),
            ),
          );
        },
      ),
    );
  }
}
