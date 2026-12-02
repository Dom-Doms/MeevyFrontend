import 'package:flutter/material.dart';

import '../../data/models/study_group.dart';

import 'package:dio/dio.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/groups_repository.dart';
import '../view_models/group_members_view_model.dart';
import '../widgets/group_dashboard.dart';
import '../widgets/group_members_view.dart';
import '../widgets/group_settings.dart';

import '../view_models/groups_view_model.dart';

//chat reale

import '../../../../app/config/app_config.dart';

import '../../../auth/data/repositories/auth_repository.dart';
import '../../../profile/data/repositories/profile_repository.dart';

import '../../../chat/data/repositories/group_chat_repository.dart';
import '../../../chat/data/service/group_chat_socket_service.dart';
import '../../../chat/presentation/view_models/group_chat_view_model.dart';
import '../../../chat/presentation/widgets/group_chat_view.dart';

// Schermate disponibili all'interno del gruppo.
enum GroupWorkspacePage { chat, dashboard, members, settings }

/*
 * Contenitore delle funzionalità di un gruppo.
 * Mostra inizialmente la chat e permette di
 * accedere alla dashboard dalla barra superiore.
 */
class GroupWorkspaceScreen extends StatelessWidget {
  final StudyGroup group;
  final GroupWorkspacePage page;

  final VoidCallback onBack;
  final ValueChanged<GroupWorkspacePage> onOpenPage;
  //plan
  final Future<void> Function() onOpenPlan;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPomodoro;
  final VoidCallback? onEdit;
  final VoidCallback? onLeave;
  final VoidCallback onOpenFlashcards;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenResources;

  const GroupWorkspaceScreen({
    super.key,
    required this.group,
    required this.page,
    required this.onBack,
    required this.onOpenPage,
    required this.onEdit,
    required this.onLeave,
    required this.onOpenPlan,
    required this.onOpenCalendar,
    required this.onOpenPomodoro,
    required this.onOpenFlashcards,
    required this.onOpenReports,
    required this.onOpenResources,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onBack,
        ),

        title: _buildTitle(context),

        actions: [
          // Dalla chat si accede alla dashboard.
          if (page == GroupWorkspacePage.chat)
            IconButton(
              tooltip: 'Dashboard del gruppo',
              onPressed: () {
                onOpenPage(GroupWorkspacePage.dashboard);
              },
              icon: const Icon(Icons.dashboard_outlined),
            ),

          // Accesso rapido alle impostazioni.
          if (page == GroupWorkspacePage.dashboard)
            IconButton(
              tooltip: 'Impostazioni',
              onPressed: () {
                onOpenPage(GroupWorkspacePage.settings);
              },
              icon: const Icon(Icons.settings_outlined),
            ),
        ],
      ),

      body: _buildPage(),
    );
  }

  /*
   * Struttura della chat.

  Widget _buildChat(BuildContext context) {
    return Column(
      children: [
        const Expanded(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 56,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Chat non ancora disponibile.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),

        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Expanded(
                  child: TextField(
                    enabled: false,
                    decoration: InputDecoration(
                      hintText: 'Scrivi un messaggio...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: null,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
   */

  // Costruisce il titolo in base alla schermata aperta.
  Widget _buildTitle(BuildContext context) {
    switch (page) {
      case GroupWorkspacePage.chat:
        final memberLabel = group.memberCount == 1
            ? '1 membro'
            : '${group.memberCount} membri';

        return InkWell(
          onTap: () {
            onOpenPage(GroupWorkspacePage.dashboard);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(group.name, overflow: TextOverflow.ellipsis),
              Text(
                '$memberLabel · Informazioni gruppo',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );

      case GroupWorkspacePage.dashboard:
        return Text(group.name);

      case GroupWorkspacePage.members:
        return const Text('Membri');

      case GroupWorkspacePage.settings:
        return const Text('Impostazioni');
    }
  }

  // Seleziona il contenuto della schermata.
  Widget _buildPage() {
    switch (page) {
      case GroupWorkspacePage.chat:
        return ChangeNotifierProvider(
          key: ValueKey('chat_${group.id}'),
          create: (context) => GroupChatViewModel(
            GroupChatRepository(context.read<Dio>()),
            GroupChatSocketService(
              authRepository: context.read<AuthRepository>(),
              apiBaseUrl: AppConfig.apiBaseUrl,
            ),
            ProfileRepository(context.read<Dio>()),
            group.id,
          )..initialize(),
          child: const GroupChatView(),
        );

      case GroupWorkspacePage.dashboard:
        return GroupDashboard(
          group: group,
          onOpenPlan: onOpenPlan,
          onOpenCalendar: onOpenCalendar,
          onOpenPomodoro: onOpenPomodoro,
          onOpenFlashcards: onOpenFlashcards,
          onOpenResources: onOpenResources,
          onOpenMembers: () {
            onOpenPage(GroupWorkspacePage.members);
          },
          onOpenSettings: () {
            onOpenPage(GroupWorkspacePage.settings);
          },
          onOpenReports: onOpenReports,
        );

      case GroupWorkspacePage.members:
        return ChangeNotifierProvider(
          key: ValueKey(group.id),
          create: (context) => GroupMembersViewModel(
            GroupsRepository(context.read<Dio>()),
            group,
            context.read<GroupsViewModel>().syncGroup,
            profileRepository: ProfileRepository(context.read<Dio>()),
          )..load(),
          child: const GroupMembersView(),
        );

      case GroupWorkspacePage.settings:
        return GroupSettings(group: group, onEdit: onEdit, onLeave: onLeave);
    }
  }
}
