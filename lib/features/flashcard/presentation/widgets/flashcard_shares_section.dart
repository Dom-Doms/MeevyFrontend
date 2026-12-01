import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../group/data/repositories/groups_repository.dart';
import '../../data/repositories/flashcard_shares_repository.dart';
import '../view_models/flashcard_shares_view_model.dart';

import 'flashcard_editors_sheet.dart';

/*
 * Sezione di condivisione della flashcard personale.
 *
 * Crea un ViewModel dedicato alla flashcard selezionata.
 */
class FlashcardSharesSection extends StatelessWidget {
  final int cardId;

  const FlashcardSharesSection({super.key, required this.cardId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      key: ValueKey('shares_$cardId'),
      create: (context) {
        final dio = context.read<Dio>();

        return FlashcardSharesViewModel(
          FlashcardSharesRepository(dio),
          GroupsRepository(dio),
          cardId: cardId,
        )..load();
      },
      child: const _SharesContent(),
    );
  }
}

class _SharesContent extends StatelessWidget {
  const _SharesContent();

  /*
   * Permette di selezionare più gruppi.
   *
   * Le selezioni sono locali al dialog;
   * il ViewModel esegue il salvataggio.
   */
  Future<void> _openShareDialog(
    BuildContext context,
    FlashcardSharesViewModel vm,
  ) async {
    final selected = <int>{};
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Condividi flashcard'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final group in vm.availableGroups)
                        CheckboxListTile(
                          title: Text(group.name),
                          value: selected.contains(group.id),
                          onChanged: saving
                              ? null
                              : (checked) {
                                  setDialogState(() {
                                    if (checked == true) {
                                      selected.add(group.id);
                                    } else {
                                      selected.remove(group.id);
                                    }
                                  });
                                },
                        ),

                      if (vm.actionError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          vm.actionError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Annulla'),
                ),

                FilledButton(
                  onPressed: saving || selected.isEmpty
                      ? null
                      : () async {
                          setDialogState(() => saving = true);

                          final success = await vm.share(selected.toList());

                          if (!dialogContext.mounted) return;

                          if (success) {
                            Navigator.pop(dialogContext);

                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Flashcard condivisa.'),
                                ),
                              );
                            }
                          } else {
                            setDialogState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Condivisione...' : 'Condividi'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _removeShare(
    BuildContext context,
    FlashcardSharesViewModel vm,
    int groupId,
    String groupName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rimuovi condivisione'),
        content: Text(
          'Vuoi rimuovere la flashcard dal gruppo '
          '"$groupName"? La flashcard personale '
          'non verrà eliminata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Rimuovi'),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) return;

    final success = await vm.removeShare(groupId);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Condivisione rimossa.'
              : (vm.actionError ?? 'Impossibile rimuovere la condivisione.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FlashcardSharesViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Condivisa con', style: theme.textTheme.titleMedium),

            const SizedBox(height: 12),

            if (vm.isLoading) const LinearProgressIndicator(),

            if (vm.errorMessage != null) ...[
              Text(vm.errorMessage!),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: vm.load, child: const Text('Riprova')),
            ],

            if (!vm.isLoading && vm.errorMessage == null) ...[
              if (vm.shares.isEmpty)
                const Text(
                  'Questa flashcard non è ancora '
                  'condivisa con nessun gruppo.',
                ),

              for (final share in vm.shares)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.groups_outlined, color: colors.primary),
                  title: Text(share.groupName),
                  subtitle: const Text('Condivisa'),
                  trailing: IconButton(
                    tooltip: 'Revoca condivisione',
                    onPressed: vm.isLoading || vm.isSaving
                        ? null
                        : () => _removeShare(
                            context,
                            vm,
                            share.groupId,
                            share.groupName,
                          ),
                    icon: const Icon(Icons.link_off_outlined),
                  ),
                ),

              const SizedBox(height: 12),

              // Il proprietario gestisce i permessi
              // separatamente per ciascun gruppo.
              if (vm.shares.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final share in vm.shares)
                      ActionChip(
                        avatar: const Icon(
                          Icons.manage_accounts_outlined,
                          size: 18,
                        ),
                        label: Text('Editor · ${share.groupName}'),
                        onPressed: vm.isLoading || vm.isSaving
                            ? null
                            : () => FlashcardEditorsSheet.open(
                                context,
                                cardId: vm.cardId,
                                groupId: share.groupId,
                                ownerId: share.sharedByUserId,
                                groupName: share.groupName,
                              ),
                      ),
                  ],
                ),

              const SizedBox(height: 12),

              if (vm.availableGroups.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: vm.isSaving
                      ? null
                      : () => _openShareDialog(context, vm),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Condividi con un gruppo'),
                )
              else
                Text(
                  vm.groups.isEmpty
                      ? 'Non appartieni ancora a nessun gruppo.'
                      : 'Già condivisa con tutti i tuoi gruppi.',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
