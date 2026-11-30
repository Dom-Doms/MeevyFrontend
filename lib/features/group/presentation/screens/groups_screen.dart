
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/study_group.dart';
import '../view_models/groups_view_model.dart';
import '../widgets/join_group_dialog.dart';
import '../widgets/group_actions.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../app/widgets/meevy_page_header.dart';

/*
 * Visualizza i gruppi dell'utente.
 * La navigazione verso chat, dashboard, membri
 * e impostazioni è affidata a GoRouter.
 */
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {

  // Apre il gruppo mostrando inizialmente la chat.
  void _openGroup(StudyGroup group) {
    context.go(
      AppRoutes.group(group.id),
    );
  }

  // Mostra il form e delega la creazione a GroupActions.
  Future<void> _showGroupForm() async {
    final saved = await GroupActions.save(context);

    if (saved != null && mounted) {
      _openGroup(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<GroupsViewModel>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20, 12, 20, 12,
              ),
              child: MeevyPageHeader(
                title: 'I miei gruppi',
                actions: [
                  IconButton(
                    tooltip: 'Unisciti a un gruppo',
                    onPressed:
                    viewModel.isLoading || viewModel.isSaving
                        ? null
                        : _joinGroup,
                    icon: const Icon(Icons.group_add_outlined),
                  ),
                  IconButton(
                    tooltip: 'Aggiorna',
                    onPressed:
                    viewModel.isLoading || viewModel.isSaving
                        ? null
                        : viewModel.load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _buildGroupList(viewModel),
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: viewModel.isSaving ||
            viewModel.isLoading
            ? null
            : () => _showGroupForm(),
        icon: const Icon(Icons.add),
        label: const Text('Crea gruppo'),
      ),
    );
  }

  Widget _buildGroupList(GroupsViewModel viewModel) {
    if (viewModel.isLoading && viewModel.groups.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (viewModel.errorMessage != null &&
        viewModel.groups.isEmpty) {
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

    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          16, 16, 16, 96,
        ),
        children: [
          if (viewModel.isSaving)
            const LinearProgressIndicator(),

          if (viewModel.errorMessage != null)
            Text(viewModel.errorMessage!),

          if (viewModel.groups.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  Icon(
                    Icons.groups_outlined,
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Text('Non fai ancora parte di gruppi.'),
                  SizedBox(height: 8),
                  Text('Crea il tuo primo gruppo di studio!'),
                ],
              ),
            ),

          ...viewModel.groups.map(
                (group) => Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const CircleAvatar(
                  child: Icon(Icons.groups_outlined),
                ),
                title: Text(group.name),
                subtitle: Text(
                  '${group.memberCount} membri'
                      ' · ${group.myRole.label}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openGroup(group),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Accetta il codice e apre il gruppo appena raggiunto.
  Future<void> _joinGroup() async {
    final token = await showDialog<String>(
      context: context,
      builder: (_) => const JoinGroupDialog(),
    );

    if (token == null || !mounted) return;

    final viewModel = context.read<GroupsViewModel>();

    final group = await viewModel.acceptInvitation(
      token,
    );

    if (!mounted) return;

    if (group == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.saveError ??
                'Impossibile unirsi al gruppo.',
          ),
        ),
      );

      return;
    }

    _openGroup(group);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Ti sei unito a ${group.name}!',
        ),
      ),
    );
  }
}
