import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../group/data/repositories/groups_repository.dart';
import '../../data/repositories/flashcard_shares_repository.dart';
import '../view_models/flashcard_editors_view_model.dart';

/*
 * Pannello per gestire i permessi Editor
 * di una flashcard condivisa.
 */
class FlashcardEditorsSheet extends StatelessWidget {
  final String groupName;

  const FlashcardEditorsSheet({super.key, required this.groupName});

  /*
   * Apre il pannello per uno specifico gruppo.
   * Il ViewModel vive soltanto finché il pannello
   * rimane aperto.
   */
  static Future<void> open(
    BuildContext context, {
    required int cardId,
    required int groupId,
    required int ownerId,
    required String groupName,
  }) {
    final dio = context.read<Dio>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ChangeNotifierProvider(
          create: (_) => FlashcardEditorsViewModel(
            FlashcardSharesRepository(dio),
            GroupsRepository(dio),
            cardId: cardId,
            groupId: groupId,
            ownerId: ownerId,
          )..load(),
          child: FlashcardEditorsSheet(groupName: groupName),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FlashcardEditorsViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.65,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gestisci Editor', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(groupName, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'Scegli quali membri possono '
                  'modificare questa flashcard.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          if (vm.isLoading || vm.isSaving) const LinearProgressIndicator(),

          if (vm.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(vm.errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: vm.isLoading ? null : vm.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Riprova'),
                  ),
                ],
              ),
            ),

          Expanded(
            child: vm.isLoading || vm.errorMessage != null
                ? const SizedBox.shrink()
                : vm.members.isEmpty
                ? const Center(
                    child: Text(
                      'Non ci sono altri membri '
                      'a cui assegnare il permesso.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: vm.members.length,
                    itemBuilder: (context, index) {
                      final member = vm.members[index];
                      final enabled = vm.isEditor(member.userId);

                      return SwitchListTile(
                        secondary: const Icon(Icons.person_outline),
                        title: Text(member.fullName),
                        subtitle: Text(
                          enabled ? 'Può modificare' : 'Solo lettura',
                        ),
                        value: enabled,
                        onChanged: vm.isSaving
                            ? null
                            : (checked) async {
                                final success = await vm.setEditor(
                                  userId: member.userId,
                                  enabled: checked,
                                );

                                if (!context.mounted) return;

                                if (!success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        vm.actionError ??
                                            'Operazione non riuscita.',
                                      ),
                                    ),
                                  );
                                }
                              },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
