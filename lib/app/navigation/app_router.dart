
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';
import 'main_shell.dart';
import '../session/session_view_model.dart';

import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/view_models/login_view_model.dart';

import '../../features/pomodoro/presentation/screens/guest_pomodoro_screen.dart';
import '../../features/pomodoro/presentation/screens/pomodoro_screen.dart';
import '../../features/pomodoro/presentation/view_models/pomodoro_view_model.dart';
import '../../features/pomodoro/data/repositories/pomodoro_repository.dart';

import '../../features/subject/presentation/screens/subjects_screen.dart';
import '../../features/subject/presentation/view_models/subjects_view_model.dart';
import '../../features/subject/data/repositories/subjects_repository.dart';

import '../../features/group/presentation/screens/groups_screen.dart';
import '../../features/group/presentation/view_models/groups_view_model.dart';
import '../../features/group/data/repositories/groups_repository.dart';

import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/view_models/profile_view_model.dart';
import '../../features/profile/data/repositories/profile_repository.dart';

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
            return location == AppRoutes.loading
                ? null
                : AppRoutes.loading;

          case SessionStatus.error:
            return location == AppRoutes.sessionError
                ? null
                : AppRoutes.sessionError;

          case SessionStatus.unauthenticated:
            return location == AppRoutes.login
                ? null
                : AppRoutes.login;

          case SessionStatus.guest:
            return location == AppRoutes.guest
                ? null
                : AppRoutes.guest;

          case SessionStatus.authenticated:
            // Dopo il login apriamo il Pomodoro personale.
            if (location == AppRoutes.root ||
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
          builder: (context, state) => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          ),
        ),

        GoRoute(
          path: AppRoutes.sessionError,
          builder: (context, state) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Impossibile verificare la sessione.',
                  ),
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
              create: (context) => LoginViewModel(
                context.read<AuthRepository>(),
              ),
              child: const LoginScreen(),
            );
          },
        ),

        // Il Guest accede esclusivamente al Pomodoro locale.
        GoRoute(
          path: AppRoutes.guest,
          builder: (context, state) =>
              const GuestPomodoroScreen(),
        ),

        /*
         * Ogni tab ha un Navigator indipendente.
         * Le pagine restano montate durante il
         * passaggio fra le diverse sezioni.
         */
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShell(
              navigationShell: navigationShell,
            );
          },

          branches: [
            // TAB 0: MATERIE
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.subjects,
                  builder: (context, state) {
                    return ChangeNotifierProvider(
                      create: (context) =>
                          SubjectsViewModel(
                            SubjectsRepository(
                              context.read<Dio>(),
                            ),
                          )..load(),
                      child: const SubjectsScreen(),
                    );
                  },
                ),
              ],
            ),

            // TAB 1: GRUPPI
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.groups,
                  builder: (context, state) {
                    return ChangeNotifierProvider(
                      create: (context) =>
                          GroupsViewModel(
                            GroupsRepository(
                              context.read<Dio>(),
                            ),
                          )..load(),
                      child: const GroupsScreen(),
                    );
                  },
                ),
              ],
            ),

            // TAB 2: POMODORO PERSONALE
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.pomodoro,
                  builder: (context, state) {
                    return ChangeNotifierProvider(
                      create: (context) =>
                          PomodoroViewModel(
                            PomodoroRepository(
                              context.read<Dio>(),
                            ),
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
                      create: (context) =>
                          ProfileViewModel(
                            ProfileRepository(
                              context.read<Dio>(),
                            ),
                          )..loadProfile(),
                      child: const ProfileScreen(),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
