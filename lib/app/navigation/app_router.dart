import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';
import 'main_shell.dart';
import '../session/session_view_model.dart';
import '../../features/profile/data/models/user_profile.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/view_models/login_view_model.dart';
import '../../features/admin/data/repositories/admin_repository.dart';
import '../../features/admin/presentation/screens/admin_screen.dart';
import '../../features/admin/presentation/view_models/admin_view_model.dart';
import '../../features/report/data/models/report_types.dart';
import '../../features/report/data/repositories/report_repository.dart';
import '../../features/report/presentation/view_models/reports_view_model.dart';
import '../../features/report/presentation/view_models/report_form_view_model.dart';
import '../../features/report/presentation/view_models/report_detail_view_model.dart';
import '../../features/report/presentation/screens/reports_screen.dart';
import '../../features/report/presentation/screens/report_form_screen.dart';
import '../../features/report/presentation/screens/report_detail_screen.dart';
import '../../features/pomodoro/presentation/screens/guest_pomodoro_screen.dart';
import '../../features/pomodoro/presentation/screens/pomodoro_screen.dart';
import '../../features/pomodoro/presentation/view_models/pomodoro_view_model.dart';
import '../../features/pomodoro/data/repositories/pomodoro_repository.dart';

import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/view_models/profile_view_model.dart';
import '../../features/profile/data/repositories/profile_repository.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/view_models/register_view_model.dart';
import 'subject_routes.dart';
import 'group_routes.dart';

/*
 * Configura il routing dell'applicazione.
 *
 * Separa:
 * - Percorsi pubblici e autenticazione.
 * - Navigazione principale autenticata.
 * - Stack indipendenti delle quattro tab.
 */
abstract final class AppRouter {
  static GoRouter create(SessionViewModel session) {
    return GoRouter(
      initialLocation: AppRoutes.loading,

      // Quando cambia la sessione, rivaluta i redirect.
      refreshListenable: session,

      redirect: (context, state) {
        final location = state.uri.path;

        switch (session.status) {
          case SessionStatus.loading:
            return location == AppRoutes.loading ? null : AppRoutes.loading;

          case SessionStatus.error:
            return location == AppRoutes.sessionError
                ? null
                : AppRoutes.sessionError;

          case SessionStatus.unauthenticated:
            return location == AppRoutes.login || location == AppRoutes.register
                ? null
                : AppRoutes.login;

          case SessionStatus.guest:
            return location == AppRoutes.guest ? null : AppRoutes.guest;

          case SessionStatus.authenticated:
            // Dopo il login apriamo il Pomodoro personale.
            if (location == AppRoutes.register ||
                location == AppRoutes.root ||
                location == AppRoutes.loading ||
                location == AppRoutes.sessionError ||
                location == AppRoutes.login ||
                location == AppRoutes.guest) {
              return AppRoutes.pomodoro;
            }

            return null;
        }
      },

      routes: [
        GoRoute(
          path: AppRoutes.root,
          redirect: (context, state) => AppRoutes.pomodoro,
        ),

        GoRoute(
          path: AppRoutes.loading,
          builder: (context, state) =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),

        GoRoute(
          path: AppRoutes.sessionError,
          builder: (context, state) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossibile verificare la sessione.'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: session.initialize,
                    child: const Text('Riprova'),
                  ),
                ],
              ),
            ),
          ),
        ),

        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) {
            return ChangeNotifierProvider(
              create: (context) =>
                  LoginViewModel(context.read<AuthRepository>()),
              child: const LoginScreen(),
            );
          },
        ),

        //registrazione
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) {
            return ChangeNotifierProvider(
              create: (context) =>
                  RegisterViewModel(context.read<AuthRepository>()),
              child: const RegisterScreen(),
            );
          },
        ),

        // Il Guest accede esclusivamente al Pomodoro locale.
        GoRoute(
          path: AppRoutes.guest,
          builder: (context, state) => const GuestPomodoroScreen(),
        ),

        /*
         * Ogni tab ha un Navigator indipendente.
         * Le pagine restano montate durante il
         * passaggio fra le diverse sezioni.
         */
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShell(navigationShell: navigationShell);
          },

          branches: [
            // TAB 0: MATERIE
            SubjectRoutes.create(),

            // TAB 1: GRUPPI
            GroupRoutes.create(),

            // TAB 2: POMODORO PERSONALE
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.pomodoro,
                  builder: (context, state) {
                    return ChangeNotifierProvider(
                      create: (context) => PomodoroViewModel(
                        PomodoroRepository(context.read<Dio>()),
                      )..loadCurrentSession(),
                      child: const PomodoroScreen(),
                    );
                  },
                ),
              ],
            ),

            // TAB 3: PROFILO
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (context, state) {
                    return ChangeNotifierProvider(
                      create: (context) => ProfileViewModel(
                        ProfileRepository(context.read<Dio>()),
                      )..loadProfile(),
                      child: const ProfileScreen(),
                    );
                  },
                  routes: [
                    GoRoute(
                      path: 'admin',
                      builder: (context, state) {
                        return ChangeNotifierProvider(
                          create: (context) => AdminViewModel(
                            AdminRepository(context.read<Dio>()),
                          )..load(),
                          child: const AdminScreen(),
                        );
                      },

                      routes: [
                        // Coda amministrativa delle segnalazioni.
                        GoRoute(
                          path: 'reports',
                          builder: (context, state) {
                            return ChangeNotifierProvider(
                              create: (context) => ReportsViewModel(
                                ReportRepository(context.read<Dio>()),
                                scope: ReportListScope.admin,
                              )..load(),
                              child: ReportsScreen(
                                onOpenReport: (report) {
                                  context.push(
                                    AppRoutes.adminReport(report.id),
                                  );
                                },
                              ),
                            );
                          },
                          routes: [
                            // Dettaglio e gestione della segnalazione.
                            GoRoute(
                              path: ':reportId',
                              builder: (context, state) {
                                final reportId = int.tryParse(
                                  state.pathParameters['reportId'] ?? '',
                                );

                                if (reportId == null || reportId <= 0) {
                                  return const Scaffold(
                                    body: Center(
                                      child: Text('Segnalazione non valida.'),
                                    ),
                                  );
                                }

                                // Recupera l'identità dell'amministratore.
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
                                                            'Impossibile caricare '
                                                                'il profilo.',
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

                                      if (profile.platformRole !=
                                          PlatformRole.admin) {
                                        return const Scaffold(
                                          body: Center(
                                            child: Text(
                                              'Accesso riservato '
                                              'agli amministratori.',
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

                    GoRoute(
                      path: 'reports',
                      builder: (context, state) {
                        return ChangeNotifierProvider(
                          create: (context) => ReportsViewModel(
                            ReportRepository(context.read<Dio>()),
                            scope: ReportListScope.mine,
                          )..load(),
                          child: ReportsScreen(
                            onOpenReport: (report) {
                              context.push(AppRoutes.myReport(report.id));
                            },
                          ),
                        );
                      },
                      routes: [
                        // Form per una segnalazione generale.
                        GoRoute(
                          path: 'new',
                          builder: (context, state) {
                            return ChangeNotifierProvider(
                              create: (context) => ReportFormViewModel(
                                ReportRepository(context.read<Dio>()),
                                targetType: ReportTargetType.other,
                              ),
                              child: const ReportFormScreen(
                                targetLabel: 'Problema generale',
                              ),
                            );
                          },
                        ),

                        // Dettaglio di una segnalazione personale.
                        GoRoute(
                          path: ':reportId',
                          builder: (context, state) {
                            final reportId = int.tryParse(
                              state.pathParameters['reportId'] ?? '',
                            );

                            if (reportId == null || reportId <= 0) {
                              return const Scaffold(
                                body: Center(
                                  child: Text('Segnalazione non valida.'),
                                ),
                              );
                            }

                            return ChangeNotifierProvider(
                              create: (context) => ReportDetailViewModel(
                                ReportRepository(context.read<Dio>()),
                                reportId: reportId,
                              )..load(),
                              child: const ReportDetailScreen(),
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
