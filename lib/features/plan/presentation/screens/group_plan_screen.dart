import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../group/data/models/group_role.dart';
import '../../../group/data/models/study_group.dart';
import '../../data/models/plan_item.dart';
import '../view_models/plan_view_model.dart';
import '../widgets/plan_dialogs.dart';

enum _PlanAction { rename, delete }

enum _ItemAction { edit, delete }

/*
 * Schermata del piano di studio condiviso.
 *
 * La logica applicativa rimane nel PlanViewModel.
 * La schermata gestisce presentazione, dialog e navigazione.
 */
class GroupPlanScreen extends StatelessWidget {
  final StudyGroup group;

  const GroupPlanScreen({super.key, required this.group});

  /*
   * OWNER e MODERATOR possono modificare i contenuti.
   * Un MEMBER può modificare quelli creati da lui.
   */
  bool _canEdit(int creatorId, int? userId) {
    return group.myRole == GroupRole.owner ||
        group.myRole == GroupRole.moderator ||
        userId == creatorId;
  }

  // Crea il piano dopo la conferma del dialog.
  Future<void> _createPlan(BuildContext context, PlanViewModel vm) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const PlanTitleDialog(),
    );

    if (!context.mounted || title == null) return;

    await vm.createPlan(title);
  }

  // Rinomina il piano esistente.
  Future<void> _renamePlan(BuildContext context, PlanViewModel vm) async {
    final plan = vm.plan;
    if (plan == null) return;

    final title = await showDialog<String>(
      context: context,
      builder: (_) => PlanTitleDialog(initialTitle: plan.title),
    );

    if (!context.mounted || title == null) return;

    await vm.updatePlan(title);
  }

  // Conferma prima di eliminare il piano intero.
  Future<void> _deletePlan(BuildContext context, PlanViewModel vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare il piano?'),
        content: const Text(
          'Verranno eliminate anche tutte le attività '
          'del piano di studio. '
          'Questa operazione non può essere annullata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) return;

    await vm.deletePlan();
  }

  // Aggiunge una nuova attività.
  Future<void> _addItem(BuildContext context, PlanViewModel vm) async {
    final input = await showDialog<PlanItemInput>(
      context: context,
      builder: (_) => const PlanItemDialog(),
    );

    if (!context.mounted || input == null) return;

    await vm.addItem(text: input.text, dueDate: input.dueDate);
  }

  // Modifica un'attività esistente.
  Future<void> _editItem(
    BuildContext context,
    PlanViewModel vm,
    PlanItem item,
  ) async {
    final input = await showDialog<PlanItemInput>(
      context: context,
      builder: (_) => PlanItemDialog(item: item),
    );

    if (!context.mounted || input == null) return;

    await vm.updateItem(
      itemId: item.id,
      text: input.text,
      dueDate: input.dueDate,
    );
  }

  // Conferma l'eliminazione di una singola attività.
  Future<void> _deleteItem(
    BuildContext context,
    PlanViewModel vm,
    PlanItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare attività?'),
        content: const Text('L’attività verrà rimossa dal piano condiviso.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) return;

    await vm.deleteItem(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlanViewModel>();
    final plan = vm.plan;

    final canRename =
        plan != null && _canEdit(plan.createdByUserId, vm.currentUserId);

    final canDelete = plan != null && group.myRole == GroupRole.owner;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Torna alla dashboard',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Torna alla Dashboard precedente quando possibile.
            if (context.canPop()) {
              context.pop();
            } else {
              // Supporta anche l'apertura diretta della route.
              context.go(AppRoutes.groupDashboard(group.id));
            }
          },
        ),
        title: const Text('Piano di studio'),
        actions: [
          if (!vm.isLoading && (canRename || canDelete))
            PopupMenuButton<_PlanAction>(
              tooltip: 'Opzioni del piano',
              enabled: !vm.isSaving,
              onSelected: (action) async {
                if (action == _PlanAction.rename) {
                  await _renamePlan(context, vm);
                } else {
                  await _deletePlan(context, vm);
                }
              },
              itemBuilder: (_) => [
                if (canRename)
                  const PopupMenuItem(
                    value: _PlanAction.rename,
                    child: Text('Rinomina piano'),
                  ),
                if (canDelete)
                  const PopupMenuItem(
                    value: _PlanAction.delete,
                    child: Text('Elimina piano'),
                  ),
              ],
            ),
        ],
      ),

      body: _buildBody(context, vm),

      // La creazione delle attività è disponibile
      // soltanto quando il piano esiste.
      floatingActionButton:
          plan == null || vm.isLoading || vm.errorMessage != null
          ? null
          : FloatingActionButton.extended(
              onPressed: vm.isSaving ? null : () => _addItem(context, vm),
              icon: const Icon(Icons.add),
              label: const Text('Attività'),
            ),
    );
  }

  Widget _buildBody(BuildContext context, PlanViewModel vm) {
    if (vm.isLoading && vm.plan == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.errorMessage != null) {
      return _buildMessage(
        context,
        icon: Icons.error_outline,
        title: 'Piano non disponibile',
        message: vm.errorMessage!,
        buttonLabel: 'Riprova',
        onPressed: vm.load,
      );
    }

    // Il gruppo non ha ancora creato un piano.
    if (vm.plan == null) {
      return _buildMessage(
        context,
        icon: Icons.assignment_outlined,
        title: 'Organizziamo lo studio',
        message:
            'Crea un piano condiviso e aggiungi '
            'le attività da completare insieme.',
        buttonLabel: 'Crea piano',
        onPressed: vm.isSaving ? null : () => _createPlan(context, vm),
      );
    }

    return _buildPlan(context, vm);
  }

  /*
   * Stato vuoto o di errore.
   */
  Widget _buildMessage(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String buttonLabel,
    required VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }

  /*
   * Mostra il piano, l'avanzamento e le attività.
   *
   * RefreshIndicator consente di recuperare
   * modifiche effettuate da altri membri.
   */
  Widget _buildPlan(BuildContext context, PlanViewModel vm) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final plan = vm.plan!;

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Card(
            margin: EdgeInsets.zero,
            color: colors.primaryContainer,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    '${vm.completedCount} di '
                    '${vm.items.length} attività completate',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: 12),

                  LinearProgressIndicator(
                    value: vm.progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    '${(vm.progress * 100).round()}%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          if (vm.saveError != null) ...[
            Card(
              color: colors.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  vm.saveError!,
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (vm.isSaving) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
          ],

          Row(
            children: [
              Expanded(
                child: Text(
                  'Attività condivise',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${vm.pendingCount} da fare',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (vm.items.isEmpty)
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Non ci sono ancora attività. '
                  'Aggiungi la prima per iniziare.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),

          for (final item in vm.items) ...[
            _buildItemTile(context, vm, item),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  /*
   * Card di una singola attività condivisa.
   */
  Widget _buildItemTile(BuildContext context, PlanViewModel vm, PlanItem item) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final canEdit = _canEdit(item.createdByUserId, vm.currentUserId);

    final dueDate = item.dueDate;

    final overdue =
        dueDate != null &&
        !item.completed &&
        DateUtils.dateOnly(
          dueDate,
        ).isBefore(DateUtils.dateOnly(DateTime.now()));

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

        leading: Checkbox(
          value: item.completed,
          onChanged: vm.isSaving
              ? null
              : (value) {
                  if (value == null) return;

                  vm.setCompleted(itemId: item.id, completed: value);
                },
        ),

        title: Text(
          item.text,
          style: theme.textTheme.bodyLarge?.copyWith(
            decoration: item.completed ? TextDecoration.lineThrough : null,
            color: item.completed ? colors.onSurfaceVariant : colors.onSurface,
          ),
        ),

        subtitle: dueDate == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Scadenza: '
                  '${dueDate.day.toString().padLeft(2, '0')}/'
                  '${dueDate.month.toString().padLeft(2, '0')}/'
                  '${dueDate.year}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: overdue ? colors.error : colors.onSurfaceVariant,
                  ),
                ),
              ),

        trailing: canEdit
            ? PopupMenuButton<_ItemAction>(
                tooltip: 'Opzioni attività',
                enabled: !vm.isSaving,
                onSelected: (action) async {
                  if (action == _ItemAction.edit) {
                    await _editItem(context, vm, item);
                  } else {
                    await _deleteItem(context, vm, item);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _ItemAction.edit,
                    child: Text('Modifica'),
                  ),
                  PopupMenuItem(
                    value: _ItemAction.delete,
                    child: Text('Elimina'),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
