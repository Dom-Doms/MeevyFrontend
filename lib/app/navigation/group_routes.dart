import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';
import '../../features/calendar/data/repositories/calendar_repository.dart';
import '../../features/calendar/presentation/view_models/calendar_view_model.dart';
import '../../features/calendar/presentation/screens/group_calendar_screen.dart';
import '../../features/group/data/repositories/groups_repository.dart';
import '../../features/group/presentation/screens/groups_screen.dart';
import '../../features/group/presentation/screens/group_workspace_screen.dart';
import '../../features/group/presentation/view_models/groups_view_model.dart';
import '../../features/group/presentation/widgets/group_actions.dart';
import '../../features/pomodoro/presentation/screens/group_pomodoro_list_screen.dart';
// Segnalazioni dei messaggi del gruppo.
import '../../features/report/data/models/report_types.dart';
import '../../features/report/data/repositories/report_repository.dart';
import '../../features/report/presentation/view_models/report_form_view_model.dart';
import '../../features/report/presentation/screens/report_form_screen.dart';
//PLAN
import '../../features/plan/data/repositories/plan_repository.dart';
import '../../features/plan/presentation/view_models/plan_view_model.dart';
import '../../features/plan/presentation/screens/group_plan_screen.dart';
import '../../features/profile/data/repositories/profile_repository.dart';

//Pomodoro
import '../../features/pomodoro/data/repositories/group_pomodoro_repository.dart';
import '../../features/pomodoro/presentation/view_models/group_pomodoro_view_model.dart';
import '../../features/pomodoro/presentation/screens/group_pomodoro_screen.dart';

//socket e partecipanti alle sessioni
import '../config/app_config.dart';
import '../../features/auth/data/repositories/auth_repository.dart';

import '../../features/calendar/data/repositories/participants_repository.dart';
import '../../features/calendar/presentation/view_models/participants_view_model.dart';

import '../../features/pomodoro/data/service/pomodoro_socket_service.dart';

import '../../features/group/data/models/group_role.dart';
import '../../features/profile/presentation/view_models/profile_view_model.dart';
import '../../features/report/presentation/view_models/reports_view_model.dart';
import '../../features/report/presentation/view_models/report_detail_view_model.dart';
import '../../features/report/presentation/screens/reports_screen.dart';
import '../../features/report/presentation/screens/report_detail_screen.dart';
// Flashcard condivise.
import '../../features/flashcard/data/repositories/group_flashcards_repository.dart';
import '../../features/flashcard/presentation/view_models/group_flashcards_view_model.dart';
import '../../features/flashcard/presentation/screens/group_flashcards_screen.dart';
import '../../features/flashcard/presentation/screens/group_flashcard_detail_screen.dart';
import '../../features/flashcard/presentation/screens/group_flashcards_review_page.dart';

// Documenti condivisi.
import '../../features/resource/data/repositories/group_resources_repository.dart';
import '../../features/resource/presentation/view_models/group_resources_view_model.dart';
import '../../features/resource/presentation/screens/group_resources_screen.dart';

abstract final class GroupRoutes {
  static StatefulShellBranch create() {
    return StatefulShellBranch(
      initialLocation: AppRoutes.groups,
      routes: [
        ShellRoute(
          // Condivide i dati dei gruppi tra elenco,
          // chat, dashboard, membri e impostazioni.
          builder: (context, state, child) {
            return ChangeNotifierProvider(
              create: (context) =>
                  GroupsViewModel(GroupsRepository(context.read<Dio>()))
                    ..load(),
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: AppRoutes.groups,
              builder: (context, state) => const GroupsScreen(),
              routes: [
                GoRoute(
                  path: ':groupId',
                  builder: (context, state) =>
                      _GroupPage(state: state, page: GroupWorkspacePage.chat),
                  routes: [
                    // Segnalazione di un messaggio della chat.
                    GoRoute(
                      path: 'report/message/:messageId',
                      builder: (context, state) {
                        final groupId = int.tryParse(
                          state.pathParameters['groupId'] ?? '',
                        );

                        final messageId = int.tryParse(
                          state.pathParameters['messageId'] ?? '',
                        );

                        if (groupId == null ||
                            groupId <= 0 ||
                            messageId == null ||
                            messageId <= 0) {
                          return const _GroupMessage(
                            message: 'Messaggio non valido.',
                          );
                        }

                        return ChangeNotifierProvider(
                          create: (context) => ReportFormViewModel(
                            ReportRepository(context.read<Dio>()),
                            targetType: ReportTargetType.message,
                            groupId: groupId,
                            targetId: messageId,
                          ),
                          child: const ReportFormScreen(
                            targetLabel: 'Messaggio della chat',
                          ),
                        );
                      },
                    ),

                    // Segnalazione di un membro del gruppo.
                    GoRoute(
                      path: 'report/user/:userId',
                      builder: (context, state) {
                        final groupId = int.tryParse(
                          state.pathParameters['groupId'] ?? '',
                        );

                        final userId = int.tryParse(
                          state.pathParameters['userId'] ?? '',
                        );

                        if (groupId == null ||
                            groupId <= 0 ||
                            userId == null ||
                            userId <= 0) {
                          return const _GroupMessage(
                            message: 'Utente non valido.',
                          );
                        }

                        return ChangeNotifierProvider(
                          create: (context) => ReportFormViewModel(
                            ReportRepository(context.read<Dio>()),
                            targetType: ReportTargetType.user,
                            groupId: groupId,
                            targetId: userId,
                          ),
                          child: const ReportFormScreen(
                            targetLabel: 'Membro del gruppo',
                          ),
                        );
                      },
                    ),

                    // Segnalazione di un gruppo.
                    GoRoute(
                      path: 'report/group',
                      builder: (context, state) {
                        final groupId = int.tryParse(
                          state.pathParameters['groupId'] ?? '',
                        );

                        if (groupId == null || groupId <= 0) {
                          return const _GroupMessage(
                            message: 'Gruppo non valido.',
                          );
                        }

                        return ChangeNotifierProvider(
                          create: (context) => ReportFormViewModel(
                            ReportRepository(context.read<Dio>()),
                            targetType: ReportTargetType.group,
                            groupId: groupId,
                            targetId: groupId,
                          ),
                          child: const ReportFormScreen(
                            targetLabel: 'Gruppo di studio',
                          ),
                        );
                      },
                    ),

                    GoRoute(
                      path: 'dashboard',
                      builder: (context, state) => _GroupPage(
                        state: state,
                        page: GroupWorkspacePage.dashboard,
                      ),
                      routes: [
                        /*
                       * Condivide il ViewModel delle flashcard tra
                       * elenco e dettaglio.
                       *
                       * Il ViewModel viene creato per il gruppo selezionato.
                       */
                        ShellRoute(
                          builder: (context, state, child) {
                            final groupId = int.tryParse(
                              state.pathParameters['groupId'] ?? '',
                            );

                            if (groupId == null || groupId <= 0) {
                              return const _GroupMessage(
                                message: 'Gruppo non disponibile.',
                              );
                            }

                            return ChangeNotifierProvider(
                              key: ValueKey('group_flashcards_$groupId'),
                              create: (context) => GroupFlashcardsViewModel(
                                GroupFlashcardsRepository(context.read<Dio>()),
                                groupId: groupId,
                              )..load(),
                              child: child,
                            );
                          },

                          routes: [
                            // Elenco delle flashcard del gruppo.
                            GoRoute(
                              path: 'flashcards',
                              builder: (context, state) {
                                final groupId = int.tryParse(
                                  state.pathParameters['groupId'] ?? '',
                                );

                                if (groupId == null || groupId <= 0) {
                                  return const _GroupMessage(
                                    message: 'Gruppo non disponibile.',
                                  );
                                }

                                final groups = context.watch<GroupsViewModel>();
                                final group = groups.findById(groupId);

                                if (group == null) {
                                  return const _GroupMessage(
                                    message: 'Gruppo non disponibile.',
                                  );
                                }

                                return GroupFlashcardsScreen(
                                  groupId: group.id,
                                  groupName: group.name,
                                );
                              },

                              routes: [
                                // Ripasso delle flashcard condivise.
                                GoRoute(
                                  path: 'review',
                                  builder: (context, state) =>
                                      const GroupFlashcardsReviewPage(),
                                ),
                                // Dettaglio della singola flashcard.
                                GoRoute(
                                  path: ':flashcardId',
                                  builder: (context, state) {
                                    final cardId = int.tryParse(
                                      state.pathParameters['flashcardId'] ?? '',
                                    );

                                    if (cardId == null || cardId <= 0) {
                                      return const _GroupMessage(
                                        message: 'Flashcard non valida.',
                                      );
                                    }

                                    return GroupFlashcardDetailScreen(
                                      cardId: cardId,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Piano di studio condiviso.
                        GoRoute(
                          path: 'plan',
                          builder: (context, state) =>
                              _GroupPlanPage(state: state),
                        ),

                        // Documenti condivisi del gruppo.
                        GoRoute(
                          path: 'resources',
                          builder: (context, state) =>
                              _GroupResourcesPage(state: state),
                        ),

                        // Elenco autonomo delle sessioni Pomodoro di oggi.
                        GoRoute(
                          path: 'pomodoros',
                          builder: (context, state) => _GroupSessionsPage(
                            state: state,
                            pomodoroList: true,
                          ),
                        ),

                        // Calendario condiviso.
                        GoRoute(
                          path: 'calendar',
                          builder: (context, state) =>
                              _GroupSessionsPage(state: state),

                          routes: [
                            /*
                             * Il timer è una schermata figlia del Calendario.
                             *
                             * groupId identifica il gruppo.
                             * eventId identifica l'evento e il Pomodoro.
                             */
                            GoRoute(
                              path: 'pomodoro/:eventId',
                              builder: (context, state) {
                                final groupId = int.tryParse(
                                  state.pathParameters['groupId'] ?? '',
                                );

                                final eventId = int.tryParse(
                                  state.pathParameters['eventId'] ?? '',
                                );

                                if (groupId == null ||
                                    groupId <= 0 ||
                                    eventId == null ||
                                    eventId <= 0) {
                                  return const _GroupMessage(
                                    message: 'Sessione Pomodoro non valida.',
                                  );
                                }

                                return MultiProvider(
                                  providers: [
                                    //Stato e sincronizzazione del timer.
                                    ChangeNotifierProvider(
                                      create: (context) =>
                                          GroupPomodoroViewModel(
                                            GroupPomodoroRepository(
                                              context.read<Dio>(),
                                            ),
                                            PomodoroSocketService(
                                              authRepository: context
                                                  .read<AuthRepository>(),
                                              apiBaseUrl: AppConfig.apiBaseUrl,
                                            ),
                                            CalendarRepository(
                                              context.read<Dio>(),
                                            ),
                                            groupId: groupId,
                                            eventId: eventId,
                                          )..initialize(),
                                    ),

                                    //Iscrizioni e lista partecipanti. Riutilizza le API del Calendario.
                                    ChangeNotifierProvider(
                                      create: (context) =>
                                          ParticipantsViewModel(
                                            ParticipantsRepository(
                                              context.read<Dio>(),
                                            ),
                                            ProfileRepository(
                                              context.read<Dio>(),
                                            ),
                                            groupId: groupId,
                                            eventId: eventId,
                                          )..initialize(),
                                    ),
                                  ],
                                  child: const GroupPomodoroScreen(),
                                );
                              },
                            ),
                          ],
                        ),
                        GoRoute(
                          path: 'members',
                          builder: (context, state) => _GroupPage(
                            state: state,
                            page: GroupWorkspacePage.members,
                          ),
                        ),
                        GoRoute(
                          path: 'settings',
                          builder: (context, state) => _GroupPage(
                            state: state,
                            page: GroupWorkspacePage.settings,
                          ),
                        ),

                        // Coda di moderazione del gruppo.
                        GoRoute(
                          path: 'reports',
                          builder: (context, state) {
                            final groupId = int.tryParse(
                              state.pathParameters['groupId'] ?? '',
                            );

                            if (groupId == null || groupId <= 0) {
                              return const _GroupMessage(
                                message: 'Gruppo non valido.',
                              );
                            }

                            final groups = context.watch<GroupsViewModel>();
                            final group = groups.findById(groupId);

                            if (group == null) {
                              if (groups.isLoading) {
                                return const Scaffold(
                                  body: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              return const _GroupMessage(
                                message: 'Gruppo non disponibile.',
                              );
                            }

                            // La coda è riservata a Owner e Moderator.
                            if (group.myRole == GroupRole.member) {
                              return const _GroupMessage(
                                message:
                                    'Non hai i permessi per moderare '
                                    'le segnalazioni.',
                              );
                            }

                            return ChangeNotifierProvider(
                              create: (context) => ReportsViewModel(
                                ReportRepository(context.read<Dio>()),
                                scope: ReportListScope.group,
                                groupId: groupId,
                              )..load(),
                              child: ReportsScreen(
                                onOpenReport: (report) {
                                  context.push(
                                    AppRoutes.groupReport(groupId, report.id),
                                  );
                                },
                              ),
                            );
                          },
                          routes: [
                            // Dettaglio e operazioni di moderazione.
                            GoRoute(
                              path: ':reportId',
                              builder: (context, state) {
                                final groupId = int.tryParse(
                                  state.pathParameters['groupId'] ?? '',
                                );

                                final reportId = int.tryParse(
                                  state.pathParameters['reportId'] ?? '',
                                );

                                if (groupId == null ||
                                    groupId <= 0 ||
                                    reportId == null ||
                                    reportId <= 0) {
                                  return const _GroupMessage(
                                    message: 'Segnalazione non valida.',
                                  );
                                }

                                final groups = context.watch<GroupsViewModel>();
                                final group = groups.findById(groupId);

                                if (group == null) {
                                  if (groups.isLoading) {
                                    return const Scaffold(
                                      body: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }

                                  return const _GroupMessage(
                                    message: 'Gruppo non disponibile.',
                                  );
                                }

                                if (group.myRole == GroupRole.member) {
                                  return const _GroupMessage(
                                    message:
                                        'Non hai i permessi '
                                        'per questa operazione.',
                                  );
                                }

                                /*
                                 * Recupera l'utente autenticato
                                 * prima di abilitare la moderazione.
                                 */
                                return ChangeNotifierProvider(
                                  create: (context) => ProfileViewModel(
                                    ProfileRepository(context.read<Dio>()),
                                  )..loadProfile(),
                                  child: Consumer<ProfileViewModel>(
                                    builder: (context, profileVm, _) {
                                      final profile = profileVm.profile;

                                      if (profile == null) {
                                        return Scaffold(
                                          appBar: AppBar(
                                            title: const Text(
                                              'Dettaglio segnalazione',
                                            ),
                                          ),
                                          body: Center(
                                            child: profileVm.isLoading
                                                ? const CircularProgressIndicator()
                                                : Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        profileVm
                                                                .errorMessage ??
                                                            'Impossibile identificare '
                                                                'il moderatore.',
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      FilledButton(
                                                        onPressed: profileVm
                                                            .loadProfile,
                                                        child: const Text(
                                                          'Riprova',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        );
                                      }

                                      return ChangeNotifierProvider(
                                        create: (context) =>
                                            ReportDetailViewModel(
                                              ReportRepository(
                                                context.read<Dio>(),
                                              ),
                                              reportId: reportId,
                                              moderation: true,
                                            )..load(),
                                        child: ReportDetailScreen(
                                          currentUserId: profile.id,
                                        ),
                                      );
                                    },
                                  ),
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
        ),
      ],
    );
  }
}

// Recupera il gruppo dal ViewModel utilizzando
// l'identificativo contenuto nella route.
class _GroupPage extends StatelessWidget {
  final GoRouterState state;
  final GroupWorkspacePage page;

  const _GroupPage({required this.state, required this.page});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<GroupsViewModel>();

    final groupId = int.tryParse(state.pathParameters['groupId'] ?? '');

    if (groupId == null || groupId <= 0) {
      return const _GroupMessage(message: 'Gruppo non disponibile.');
    }

    final group = viewModel.findById(groupId);

    if (group == null) {
      if (viewModel.isLoading) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }

      return _GroupMessage(
        message: viewModel.errorMessage ?? 'Gruppo non disponibile.',
        onRetry: viewModel.errorMessage == null ? null : viewModel.load,
      );
    }

    return GroupWorkspaceScreen(
      key: ValueKey((group.id, page)),
      group: group,
      page: page,

      onBack: () => _goBack(context, group.id),

      onOpenPage: (newPage) {
        context.go(_location(group.id, newPage));
      },
      onOpenPlan: () async {
        // push permette di attendere il ritorno dal Piano.
        // Il riepilogo della Dashboard potrà così ricaricarsi.
        await context.push<void>(AppRoutes.groupPlan(group.id));
      },

      onOpenCalendar: () {
        context.push<void>(AppRoutes.groupCalendar(group.id));
      },

      onOpenPomodoro: () {
        context.push<void>(AppRoutes.groupPomodoros(group.id));
      },

      onOpenFlashcards: () {
        context.push<void>(AppRoutes.groupFlashcards(group.id));
      },

      onOpenReports: () {
        context.push<void>(AppRoutes.groupReports(group.id));
      },
      onOpenResources: () {
        context.push<void>(AppRoutes.groupResources(group.id));
      },

      onEdit: viewModel.isSaving || viewModel.isLoading
          ? null
          : () => GroupActions.save(context, group: group),

      onLeave: viewModel.isSaving || viewModel.isLoading
          ? null
          : () async {
              final success = await GroupActions.leave(context, group);

              if (success && context.mounted) {
                context.go(AppRoutes.groups);
              }
            },
    );
  }

  // Associa ogni schermata alla route corrispondente.
  String _location(int groupId, GroupWorkspacePage destination) {
    return switch (destination) {
      GroupWorkspacePage.chat => AppRoutes.group(groupId),

      GroupWorkspacePage.dashboard => AppRoutes.groupDashboard(groupId),

      GroupWorkspacePage.members => AppRoutes.groupMembers(groupId),

      GroupWorkspacePage.settings => AppRoutes.groupSettings(groupId),
    };
  }

  // Ritorna alla pagina precedente nella gerarchia.
  void _goBack(BuildContext context, int groupId) {
    final destination = switch (page) {
      GroupWorkspacePage.chat => AppRoutes.groups,

      GroupWorkspacePage.dashboard => AppRoutes.group(groupId),

      GroupWorkspacePage.members ||
      GroupWorkspacePage.settings => AppRoutes.groupDashboard(groupId),
    };

    context.go(destination);
  }
}

/*
 * Costruisce la schermata del Piano di studio.
 *
 * Riutilizza il GroupsViewModel della ShellRoute.
 * Ogni gruppo dispone di un proprio PlanViewModel.
 */
class _GroupPlanPage extends StatelessWidget {
  final GoRouterState state;

  const _GroupPlanPage({required this.state});

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsViewModel>();

    final groupId = int.tryParse(state.pathParameters['groupId'] ?? '');

    // Verifica l'identificativo ricevuto dalla route.
    if (groupId == null || groupId <= 0) {
      return const _GroupMessage(message: 'Gruppo non disponibile.');
    }

    final group = groups.findById(groupId);

    if (group == null) {
      if (groups.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      return _GroupMessage(
        message: groups.errorMessage ?? 'Gruppo non disponibile.',
        onRetry: groups.errorMessage == null ? null : groups.load,
      );
    }

    // Il ViewModel viene creato per il gruppo selezionato.
    return ChangeNotifierProvider(
      key: ValueKey('plan_${group.id}'),
      create: (context) => PlanViewModel(
        PlanRepository(context.read<Dio>()),
        ProfileRepository(context.read<Dio>()),
        groupId: group.id,
      )..load(),
      child: GroupPlanScreen(group: group),
    );
  }
}

class _GroupSessionsPage extends StatelessWidget {
  final GoRouterState state;
  final bool pomodoroList;

  const _GroupSessionsPage({required this.state, this.pomodoroList = false});

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsViewModel>();

    final groupId = int.tryParse(state.pathParameters['groupId'] ?? '');

    if (groupId == null || groupId <= 0) {
      return const _GroupMessage(message: 'Gruppo non disponibile.');
    }

    final group = groups.findById(groupId);

    if (group == null) {
      if (groups.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      return _GroupMessage(
        message: groups.errorMessage ?? 'Gruppo non disponibile.',
        onRetry: groups.errorMessage == null ? null : groups.load,
      );
    }

    return ChangeNotifierProvider(
      key: ValueKey('${pomodoroList ? 'pomodoros' : 'calendar'}_${group.id}'),
      create: (context) => CalendarViewModel(
        CalendarRepository(context.read<Dio>()),
        groupId: group.id,
        zoneId: 'Europe/Rome',
        todayOnly: pomodoroList,
      )..load(),
      child: pomodoroList
          ? GroupPomodoroListScreen(group: group)
          : GroupCalendarScreen(group: group),
    );
  }
}

/*
 * Costruisce la schermata dei documenti di gruppo.
 *
 * Recupera il gruppo dal GroupsViewModel condiviso
 * e crea un ViewModel dedicato ai suoi documenti.
 */
class _GroupResourcesPage extends StatelessWidget {
  final GoRouterState state;

  const _GroupResourcesPage({required this.state});

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<GroupsViewModel>();

    final groupId = int.tryParse(state.pathParameters['groupId'] ?? '');

    if (groupId == null || groupId <= 0) {
      return const _GroupMessage(message: 'Gruppo non disponibile.');
    }

    final group = groups.findById(groupId);

    if (group == null) {
      if (groups.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      return _GroupMessage(
        message: groups.errorMessage ?? 'Gruppo non disponibile.',
        onRetry: groups.errorMessage == null ? null : groups.load,
      );
    }

    // Ogni gruppo dispone del proprio ViewModel.
    return ChangeNotifierProvider(
      key: ValueKey('group_resources_${group.id}'),
      create: (context) => GroupResourcesViewModel(
        GroupResourcesRepository(context.read<Dio>()),
        group.id,
      )..load(),
      child: GroupResourcesScreen(group: group),
    );
  }
}

// Gestisce identificativi non validi, gruppi assenti
// ed eventuali errori di caricamento.
class _GroupMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _GroupMessage({required this.message, this.onRetry});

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
              FilledButton(onPressed: onRetry, child: const Text('Riprova')),
            ],
            TextButton(
              onPressed: () => context.go(AppRoutes.groups),
              child: const Text('Torna ai gruppi'),
            ),
          ],
        ),
      ),
    );
  }
}
