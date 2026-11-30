import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';

import '../../features/group/data/repositories/groups_repository.dart';
import '../../features/group/presentation/screens/groups_screen.dart';
import '../../features/group/presentation/screens/group_workspace_screen.dart';
import '../../features/group/presentation/view_models/groups_view_model.dart';
import '../../features/group/presentation/widgets/group_actions.dart';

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
              create: (context) => GroupsViewModel(
                GroupsRepository(context.read<Dio>()),
              )..load(),
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: AppRoutes.groups,
              builder: (context, state) =>
              const GroupsScreen(),
              routes: [
                GoRoute(
                  path: ':groupId',
                  builder: (context, state) => _GroupPage(
                    state: state,
                    page: GroupWorkspacePage.chat,
                  ),
                  routes: [
                    GoRoute(
                      path: 'dashboard',
                      builder: (context, state) => _GroupPage(
                        state: state,
                        page: GroupWorkspacePage.dashboard,
                      ),
                      routes: [
                        GoRoute(
                          path: 'members',
                          builder: (context, state) =>
                              _GroupPage(
                                state: state,
                                page: GroupWorkspacePage.members,
                              ),
                        ),
                        GoRoute(
                          path: 'settings',
                          builder: (context, state) =>
                              _GroupPage(
                                state: state,
                                page: GroupWorkspacePage.settings,
                              ),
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

  const _GroupPage({
    required this.state,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<GroupsViewModel>();

    final groupId = int.tryParse(
      state.pathParameters['groupId'] ?? '',
    );

    if (groupId == null || groupId <= 0) {
      return const _GroupMessage(
        message: 'Gruppo non disponibile.',
      );
    }

    final group = viewModel.findById(groupId);

    if (group == null) {
      if (viewModel.isLoading) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }

      return _GroupMessage(
        message: viewModel.errorMessage ??
            'Gruppo non disponibile.',
        onRetry: viewModel.errorMessage == null
            ? null
            : viewModel.load,
      );
    }

    return GroupWorkspaceScreen(
      key: ValueKey((group.id, page)),
      group: group,
      page: page,

      onBack: () => _goBack(context, group.id),

      onOpenPage: (newPage) {
        context.go(
          _location(group.id, newPage),
        );
      },

      onEdit: viewModel.isSaving || viewModel.isLoading
          ? null
          : () => GroupActions.save(
        context,
        group: group,
      ),

      onLeave: viewModel.isSaving || viewModel.isLoading
          ? null
          : () async {
        final success = await GroupActions.leave(
          context,
          group,
        );

        if (success && context.mounted) {
          context.go(AppRoutes.groups);
        }
      },
    );
  }

  // Associa ogni schermata alla route corrispondente.
  String _location(
      int groupId,
      GroupWorkspacePage destination,
      ) {
    return switch (destination) {
      GroupWorkspacePage.chat =>
          AppRoutes.group(groupId),

      GroupWorkspacePage.dashboard =>
          AppRoutes.groupDashboard(groupId),

      GroupWorkspacePage.members =>
          AppRoutes.groupMembers(groupId),

      GroupWorkspacePage.settings =>
          AppRoutes.groupSettings(groupId),
    };
  }

  // Ritorna alla pagina precedente nella gerarchia.
  void _goBack(BuildContext context, int groupId) {
    final destination = switch (page) {
      GroupWorkspacePage.chat =>
      AppRoutes.groups,

      GroupWorkspacePage.dashboard =>
          AppRoutes.group(groupId),

      GroupWorkspacePage.members ||
      GroupWorkspacePage.settings =>
          AppRoutes.groupDashboard(groupId),
    };

    context.go(destination);
  }
}

// Gestisce identificativi non validi, gruppi assenti
// ed eventuali errori di caricamento.
class _GroupMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _GroupMessage({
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
                AppRoutes.groups,
              ),
              child: const Text('Torna ai gruppi'),
            ),
          ],
        ),
      ),
    );
  }
}