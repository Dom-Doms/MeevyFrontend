import 'package:flutter/material.dart';
import '../../data/models/group_role.dart';
import '../../data/models/study_group.dart';
import '../../../plan/presentation/widgets/plan_overview.dart';

/*
 * Dashboard dello spazio di studio condiviso.
 * Organizza le funzionalità del gruppo in sezioni.
 */
class GroupDashboard extends StatelessWidget {
  final StudyGroup group;
  final VoidCallback onOpenMembers;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenReports;
  final Future<void> Function() onOpenPlan;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPomodoro;
  final VoidCallback onOpenFlashcards;
  final VoidCallback onOpenResources;

  const GroupDashboard({
    super.key,
    required this.group,
    required this.onOpenMembers,
    required this.onOpenSettings,
    required this.onOpenPlan,
    required this.onOpenCalendar,
    required this.onOpenPomodoro,
    required this.onOpenFlashcards,
    required this.onOpenReports,
    required this.onOpenResources,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final memberLabel = group.memberCount == 1
        ? '1 membro'
        : '${group.memberCount} membri';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Intestazione compatta del gruppo.
        Text(
          '$memberLabel · ${group.myRole.label}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 20),

        // Riepilogo reale del piano e della prossima scadenza.
        GroupPlanOverview(
          key: ValueKey('plan_overview_${group.id}'),
          groupId: group.id,
          onOpenPlan: onOpenPlan,
        ),

        const SizedBox(height: 24),

        Text(
          'Spazio di studio',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 16),

        /*
         * Griglia adattabile alla larghezza dello schermo.
         * Le funzionalità non implementate sono disabilitate.
         */
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth >= 300
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Appunti',
                    description: 'Materiale condiviso',
                    icon: Icons.folder_open_outlined,
                    onTap: onOpenResources,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Flashcard',
                    description: 'Ripassa insieme',
                    icon: Icons.style_outlined,
                    onTap: onOpenFlashcards,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Pomodoro',
                    description: 'Sessioni di gruppo',
                    icon: Icons.timer_outlined,
                    onTap: onOpenPomodoro,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Calendario',
                    description: 'Eventi e scadenze',
                    icon: Icons.calendar_month_outlined,
                    onTap: onOpenCalendar,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Membri',
                    description: memberLabel,
                    icon: Icons.groups_outlined,
                    onTap: onOpenMembers,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _DashboardTile(
                    title: 'Impostazioni',
                    description: 'Gestisci il gruppo',
                    icon: Icons.settings_outlined,
                    onTap: onOpenSettings,
                  ),
                ),
                // Solo proprietari e moderatori vedono le segnalazioni.
                if (group.myRole != GroupRole.member)
                  SizedBox(
                    width: itemWidth,
                    child: _DashboardTile(
                      title: 'Segnalazioni',
                      description: 'Gestisci le segnalazioni del gruppo',
                      icon: Icons.flag_outlined,
                      onTap: onOpenReports,
                    ),
                  ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),
      ],
    );
  }
}

/*
 * Componente grafico riutilizzabile
 * per tutte le funzionalità della dashboard.
 */
class _DashboardTile extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback? onTap;
  //Perché tutte le card della dashboard hanno la stessa struttura e cambiano soltanto icona, titolo, descrizione e operazione associata.
  const _DashboardTile({
    required this.title,
    required this.description,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isAvailable = onTap != null;

    final borderRadius = BorderRadius.circular(20);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 160),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 26, color: colors.onPrimaryContainer),
                ),
                const SizedBox(height: 12),

                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                if (!isAvailable) ...[
                  const SizedBox(height: 8),
                  Text(
                    'In arrivo',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.outline,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
