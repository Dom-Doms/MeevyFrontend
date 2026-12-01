import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../view_models/group_flashcards_view_model.dart';

/*
 * Mostra le flashcard condivise con un gruppo.
 *
 * Utilizza il ViewModel fornito dalla route.
 * Non esegue direttamente richieste HTTP.
 */
class GroupFlashcardsScreen extends StatelessWidget {
  final int groupId;
  final String groupName;

  const GroupFlashcardsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupFlashcardsViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcard condivise'),
        actions: [
          IconButton(
            tooltip: 'Aggiorna flashcard',
            onPressed: vm.isLoading || vm.isSaving ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Row(
              children: [
                Icon(Icons.style_outlined, color: colors.primary, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    groupName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              'Ripassa e consulta le flashcard '
              'condivise dai membri del gruppo.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 24),

            // Avvia il ripasso soltanto se esistono flashcard.
            if (vm.cards.isNotEmpty &&
                !vm.isLoading &&
                vm.errorMessage == null) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    context.push<void>(
                      AppRoutes.groupFlashcardsReview(groupId),
                    );
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Avvia ripasso'),
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (vm.isLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],

            // Mantiene gli eventuali dati già caricati
            // anche quando un aggiornamento fallisce.
            if (vm.errorMessage != null) ...[
              Card(
                color: colors.errorContainer,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        vm.errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: vm.isLoading ? null : vm.load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Riprova'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (!vm.isLoading && vm.errorMessage == null)
              Text(
                vm.cards.length == 1
                    ? '1 flashcard condivisa'
                    : '${vm.cards.length} flashcard condivise',
                style: theme.textTheme.titleMedium,
              ),

            const SizedBox(height: 12),

            if (!vm.isLoading && vm.errorMessage == null && vm.cards.isEmpty)
              Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.style_outlined,
                        size: 56,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Nessuna flashcard condivisa',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Le flashcard condivise dai membri '
                        'compariranno qui.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

            // Elenco delle flashcard recuperate dal backend.
            for (final card in vm.cards)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.style_outlined,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    card.question,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      card.isOwner
                          ? 'La tua flashcard'
                          : card.canEdit
                          ? 'Puoi modificarla'
                          : 'Condivisa con il gruppo',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    context.push<void>(
                      AppRoutes.groupFlashcard(groupId, card.id),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
