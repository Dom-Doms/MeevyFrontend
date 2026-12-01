import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../profile/data/repositories/profile_repository.dart';
import '../../data/models/plan_item.dart';
import '../../data/repositories/plan_repository.dart';
import '../view_models/plan_view_model.dart';

/*
 * Riepilogo del piano nella Dashboard del gruppo.
 *
 * Riutilizza il ViewModel del Piano e ricarica
 * i dati quando si ritorna dalla schermata completa.
 */
class GroupPlanOverview extends StatefulWidget {
  final int groupId;
  final Future<void> Function() onOpenPlan;

  const GroupPlanOverview({
    super.key,
    required this.groupId,
    required this.onOpenPlan,
  });

  @override
  State<GroupPlanOverview> createState() => _GroupPlanOverviewState();
}

class _GroupPlanOverviewState extends State<GroupPlanOverview> {
  late final PlanViewModel _vm;
  bool _opening = false;

  @override
  void initState() {
    super.initState();

    _vm = PlanViewModel(
      PlanRepository(context.read<Dio>()),
      ProfileRepository(context.read<Dio>()),
      groupId: widget.groupId,
    );

    unawaited(_vm.load(includeIdentity: false));
  }

  /*
   * Apre il piano e aggiorna il riepilogo
   * quando l'utente ritorna alla Dashboard.
   */
  Future<void> _openPlan() async {
    if (_opening) return;

    _opening = true;

    try {
      await widget.onOpenPlan();
    } finally {
      _opening = false;

      if (mounted) {
        await _vm.load(includeIdentity: false);
      }
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _vm,
      builder: (context, _) {
        return Column(
          children: [
            _buildPlanCard(context),
            const SizedBox(height: 16),
            _buildDueCard(context),
          ],
        );
      },
    );
  }

  Widget _buildPlanCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final plan = _vm.plan;
    final error = _vm.errorMessage;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colors.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: _openPlan,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    color: colors.onPrimaryContainer,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Piano di studio',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onPrimaryContainer),
                ],
              ),

              const SizedBox(height: 16),

              if (error != null) ...[
                Text(
                  error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                TextButton.icon(
                  onPressed: _vm.isLoading
                      ? null
                      : () => unawaited(_vm.load(includeIdentity: false)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Riprova'),
                ),
              ] else if (_vm.isLoading && plan == null) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                const Text('Caricamento del piano...'),
              ] else if (plan == null) ...[
                Text(
                  'Crea un piano per organizzare '
                  'le attività insieme al gruppo.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ] else ...[
                Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  '${_vm.completedCount} di ${_vm.items.length} '
                  'attività completate',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(height: 12),

                LinearProgressIndicator(
                  value: _vm.progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: colors.onPrimaryContainer.withValues(
                    alpha: 0.12,
                  ),
                  color: colors.primary,
                ),

                const SizedBox(height: 8),

                Text(
                  '${(_vm.progress * 100).round()}% completato',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDueCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final PlanItem? item = _vm.nextDueItem;
    final date = item?.dueDate;

    final overdue =
        date != null &&
        DateUtils.dateOnly(date).isBefore(DateUtils.dateOnly(DateTime.now()));

    final String description;

    if (_vm.errorMessage != null) {
      description = 'Impossibile recuperare le scadenze.';
    } else if (_vm.isLoading && _vm.plan == null) {
      description = 'Caricamento scadenze...';
    } else if (_vm.plan == null) {
      description = 'Crea un piano per aggiungere le scadenze.';
    } else if (item == null || date == null) {
      description = 'Nessuna scadenza da completare.';
    } else {
      description = item.text;
    }

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: _openPlan,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.event_available_outlined,
                size: 32,
                color: colors.primary,
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prossima scadenza',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),

                    if (date != null &&
                        item != null &&
                        _vm.errorMessage == null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${overdue ? 'Scaduta il' : 'Entro il'} '
                        '${_formatDate(date)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: overdue ? colors.error : colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 4),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }
}
