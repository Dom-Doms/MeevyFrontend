import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';

import '../../features/subject/data/models/subject.dart';
import '../../features/subject/data/repositories/subjects_repository.dart';
import '../../features/subject/presentation/screens/subjects_screen.dart';
import '../../features/subject/presentation/screens/subject_detail_screen.dart';
import '../../features/subject/presentation/view_models/subjects_view_model.dart';
import '../../features/subject/presentation/widgets/subject_actions.dart';

import '../../features/flashcard/data/models/personal_flashcard.dart';
import '../../features/flashcard/data/repositories/flashcards_repository.dart';
import '../../features/flashcard/presentation/screens/flashcard_detail_screen.dart';
import '../../features/flashcard/presentation/screens/flashcard_review_screen.dart';
import '../../features/flashcard/presentation/view_models/subject_flashcards_view_model.dart';
import '../../features/flashcard/presentation/widgets/flashcard_actions.dart';

abstract final class SubjectRoutes {
  static StatefulShellBranch create() {
    return StatefulShellBranch(
      initialLocation: AppRoutes.subjects,
      routes: [
        ShellRoute(
          // Condivide l'elenco delle materie tra tutte
          // le schermate del ramo.
          builder: (context, state, child) {
            return ChangeNotifierProvider(
              create: (context) => SubjectsViewModel(
                SubjectsRepository(context.read<Dio>()),
              )..load(),
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: AppRoutes.subjects,
              builder: (context, state) =>
              const SubjectsScreen(),
              routes: [
                ShellRoute(
                  // Condivide le flashcard della materia
                  // tra dettaglio, elenco e ripasso.
                  builder: (context, state, child) {
                    final subjectId = int.tryParse(
                      state.pathParameters['subjectId'] ?? '',
                    );

                    if (subjectId == null || subjectId <= 0) {
                      return child;
                    }

                    return _SubjectScope(
                      key: ValueKey(subjectId),
                      subjectId: subjectId,
                      child: child,
                    );
                  },
                  routes: [
                    GoRoute(
                      path: ':subjectId',
                      builder: (context, state) {
                        return _SubjectPage(
                          state: state,
                          builder: (context, subject) {
                            final vm = context.watch<
                                SubjectsViewModel>();

                            return SubjectDetailScreen(
                              key: ValueKey(subject.id),
                              subject: subject,
                              onBack: () => context.go(
                                AppRoutes.subjects,
                              ),
                              onRename: vm.isSaving ||
                                  vm.isLoading
                                  ? null
                                  : () => SubjectActions.showForm(
                                context,
                                subject: subject,
                              ),
                              onDelete: vm.isSaving ||
                                  vm.isLoading
                                  ? null
                                  : () async {
                                final deleted =
                                await SubjectActions.delete(
                                  context,
                                  subject,
                                );

                                if (deleted &&
                                    context.mounted) {
                                  context.go(
                                    AppRoutes.subjects,
                                  );
                                }
                              },
                            );
                          },
                        );
                      },
                      routes: [
                        GoRoute(
                          path: 'flashcards/:flashcardId',
                          builder: (context, state) {
                            return _SubjectPage(
                              state: state,
                              builder: (context, subject) {
                                final cardId = int.tryParse(
                                  state.pathParameters[
                                  'flashcardId'] ??
                                      '',
                                );

                                if (cardId == null ||
                                    cardId <= 0) {
                                  return const _RouteMessage(
                                    message:
                                    'Flashcard non disponibile.',
                                  );
                                }

                                final vm = context.read<
                                    SubjectFlashcardsViewModel>();

                                return FlashcardDetailScreen(
                                  flashcardId: cardId,
                                  subjectName: subject.name,
                                  onEdit: (card) =>
                                      FlashcardActions.showForm(
                                        context,
                                        vm,
                                        card,
                                      ),
                                  onDelete: (card) =>
                                      FlashcardActions.delete(
                                        context,
                                        vm,
                                        card,
                                      ),
                                );
                              },
                            );
                          },
                        ),
                        GoRoute(
                          path: 'review',
                          builder: (context, state) {
                            return _SubjectPage(
                              state: state,
                              builder: (context, subject) {
                                return _ReviewPage(
                                  key: ValueKey(subject.id),
                                  subjectName: subject.name,
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// Mantiene il ViewModel delle flashcard finché
// l'utente rimane nella stessa materia.
class _SubjectScope extends StatefulWidget {
  final int subjectId;
  final Widget child;

  const _SubjectScope({
    super.key,
    required this.subjectId,
    required this.child,
  });

  @override
  State<_SubjectScope> createState() =>
      _SubjectScopeState();
}

class _SubjectScopeState extends State<_SubjectScope> {
  late final SubjectsViewModel _subjects;

  @override
  void initState() {
    super.initState();
    _subjects = context.read<SubjectsViewModel>();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SubjectFlashcardsViewModel(
        FlashcardsRepository(context.read<Dio>()),
        widget.subjectId,
      )..load(),
      child: widget.child,
    );
  }

  @override
  void dispose() {
    // Aggiorna i progressi quando si abbandona la materia.
    // La notifica avviene dopo il frame corrente.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _subjects.load();
    });

    super.dispose();
  }
}

// Recupera la materia tramite il suo identificativo,
// gestendo anche caricamento ed errori.
class _SubjectPage extends StatelessWidget {
  final GoRouterState state;

  final Widget Function(
      BuildContext context,
      Subject subject,
      ) builder;

  const _SubjectPage({
    required this.state,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SubjectsViewModel>();

    final subjectId = int.tryParse(
      state.pathParameters['subjectId'] ?? '',
    );

    if (subjectId == null || subjectId <= 0) {
      return const _RouteMessage(
        message: 'Materia non disponibile.',
      );
    }

    final subject = vm.findById(subjectId);

    if (subject != null) {
      return builder(context, subject);
    }

    if (vm.isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return _RouteMessage(
      message: vm.errorMessage ?? 'Materia non disponibile.',
      onRetry: vm.errorMessage == null ? null : vm.load,
    );
  }
}

// Conserva una copia stabile delle flashcard utilizzate
// durante la sessione di ripasso.
class _ReviewPage extends StatefulWidget {
  final String subjectName;

  const _ReviewPage({
    super.key,
    required this.subjectName,
  });

  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  List<PersonalFlashcard>? _cards;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final vm = Provider.of<SubjectFlashcardsViewModel>(
      context,
    );

    if (_cards == null &&
        !vm.isLoading &&
        vm.errorMessage == null) {
      _cards = List<PersonalFlashcard>.of(vm.cards);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cards != null) {
      return FlashcardReviewScreen(
        subjectName: widget.subjectName,
        cards: _cards!,
      );
    }

    final vm = context.watch<SubjectFlashcardsViewModel>();

    if (vm.errorMessage != null) {
      return _RouteMessage(
        message: vm.errorMessage!,
        onRetry: vm.load,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ripasso flashcard'),
      ),
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _RouteMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _RouteMessage({
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Riprova'),
              ),
            ],
            TextButton(
              onPressed: () => context.go(
                AppRoutes.subjects,
              ),
              child: const Text('Torna alle materie'),
            ),
          ],
        ),
      ),
    );
  }
}