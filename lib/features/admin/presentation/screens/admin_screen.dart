import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../profile/data/models/user_profile.dart';
import '../../data/models/admin_stats.dart';
import '../../data/models/admin_user.dart';
import '../../data/models/admin_users_page.dart';
import '../view_models/admin_view_model.dart';

/*
 * Schermata riservata agli amministratori.
 *
 * Visualizza statistiche e utenti della piattaforma.
 * La logica applicativa è delegata ad AdminViewModel.
 */
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /*
   * Richiede conferma prima di bannare
   * oppure riammettere un utente.
   */
  Future<void> _changeStatus(AdminViewModel vm, AdminUser user) async {
    final banning = user.accountStatus == AccountStatus.active;
    final newStatus = banning ? AccountStatus.banned : AccountStatus.active;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(banning ? 'Bannare utente?' : 'Riammettere utente?'),
        content: Text(
          banning
              ? 'Vuoi impedire a ${user.displayName} '
                    'di accedere alla piattaforma?'
              : 'Vuoi riattivare l’account '
                    'di ${user.displayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(banning ? 'Conferma ban' : 'Riattiva'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final success = await vm.updateStatus(userId: user.id, status: newStatus);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? banning
                    ? 'Utente bannato.'
                    : 'Account riattivato.'
              : vm.actionError ?? 'Operazione non riuscita.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Torna al profilo',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.profile);
            }
          },
        ),
        title: const Text('Amministrazione'),
        actions: [
          IconButton(
            tooltip: 'Aggiorna dati',
            onPressed: vm.isUpdating ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.isUpdating ? () async {} : vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              Text(
                'Panoramica della piattaforma',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 16),

              _buildStats(vm),

              const SizedBox(height: 30),

              // Accesso alla coda delle segnalazioni amministrative.
              Text(
                'Segnalazioni',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 12),

              Card(
                elevation: 0,
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Segnalazioni amministrative'),
                  subtitle: const Text(
                    'Consulta e gestisci le segnalazioni della piattaforma',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.adminReports),
                ),
              ),

              const SizedBox(height: 30),

              Text(
                'Gestione utenti',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 12),

              _buildSearch(vm),

              const SizedBox(height: 16),

              _buildUsers(vm),
            ],
          ),
        ),
      ),
    );
  }

  // Mostra le statistiche ottenute dal backend.
  Widget _buildStats(AdminViewModel vm) {
    final stats = vm.stats;

    if (stats == null && vm.isLoadingStats) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (stats == null) {
      return _errorCard(
        vm.statsError ?? 'Statistiche non disponibili.',
        vm.loadStats,
      );
    }

    return Column(
      children: [
        if (vm.isLoadingStats) const LinearProgressIndicator(),

        if (vm.statsError != null) _errorCard(vm.statsError!, vm.loadStats),

        _statsGrid(stats),
      ],
    );
  }

  /*
   * Le statistiche si dispongono su due colonne
   * negli schermi piccoli e quattro in quelli larghi.
   */
  Widget _statsGrid(AdminStats stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final columns = constraints.maxWidth >= 700 ? 4 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: width,
              child: _statCard(
                'Registrati',
                stats.registeredUsers,
                Icons.people_outline,
              ),
            ),
            SizedBox(
              width: width,
              child: _statCard(
                'Attivi',
                stats.activeUsers,
                Icons.check_circle_outline,
              ),
            ),
            SizedBox(
              width: width,
              child: _statCard(
                'Bannati',
                stats.bannedUsers,
                Icons.block_outlined,
              ),
            ),
            SizedBox(
              width: width,
              child: _statCard(
                'Sospesi',
                stats.suspendedUsers,
                Icons.pause_circle_outline,
              ),
            ),
          ],
        );
      },
    );
  }

  // Singola statistica della dashboard.
  Widget _statCard(String label, int value, IconData icon) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 12),
            Text('$value', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  /*
   * La ricerca viene inviata alla conferma
   * o premendo il pulsante Cerca.
   *
   * Non effettuiamo una chiamata per ogni carattere.
   */
  Widget _buildSearch(AdminViewModel vm) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            enabled: !vm.isUpdating,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: vm.isUpdating ? null : vm.search,
            decoration: InputDecoration(
              hintText: 'Cerca un utente...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Cancella ricerca',
                      onPressed: vm.isUpdating
                          ? null
                          : () {
                              _searchController.clear();
                              setState(() {});
                              vm.search('');
                            },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        FilledButton(
          onPressed: vm.isUpdating
              ? null
              : () => vm.search(_searchController.text),
          child: const Text('Cerca'),
        ),
      ],
    );
  }

  // Visualizza la pagina corrente degli utenti.
  Widget _buildUsers(AdminViewModel vm) {
    final result = vm.usersPage;

    if (result == null && vm.isLoadingUsers) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (result == null) {
      return _errorCard(
        vm.usersError ?? 'Utenti non disponibili.',
        () => vm.loadUsers(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vm.isLoadingUsers) const LinearProgressIndicator(),

        if (vm.usersError != null)
          _errorCard(vm.usersError!, () => vm.loadUsers(page: result.page)),

        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            '${result.totalElements} utenti trovati',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),

        if (result.users.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Nessun utente trovato.')),
            ),
          ),

        for (final user in result.users) _userCard(vm, user),

        const SizedBox(height: 16),

        _buildPagination(vm, result),
      ],
    );
  }

  // Scheda con informazioni e azioni dell'utente.
  Widget _userCard(AdminViewModel vm, AdminUser user) {
    final colors = Theme.of(context).colorScheme;

    final isActive = user.accountStatus == AccountStatus.active;
    final isBanned = user.accountStatus == AccountStatus.banned;
    final canChangeStatus = isActive || isBanned;
    final isSaving = vm.updatingUserId == user.id;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.person_outline,
                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        user.email,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (user.createdAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Registrato il ${_formatDate(user.createdAt!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],

            const SizedBox(height: 12),

            Row(
              children: [
                _statusChip(user),

                const Spacer(),

                if (isSaving)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (canChangeStatus)
                  TextButton.icon(
                    onPressed: vm.isUpdating || vm.isLoadingUsers
                        ? null
                        : () => _changeStatus(vm, user),
                    icon: Icon(isActive ? Icons.block : Icons.restore),
                    label: Text(isActive ? 'Banna' : 'Riattiva'),
                    style: isActive
                        ? TextButton.styleFrom(foregroundColor: colors.error)
                        : null,
                  )
                else
                  Text(
                    'Non modificabile',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Etichetta dello stato dell'account.
  Widget _statusChip(AdminUser user) {
    final colors = Theme.of(context).colorScheme;

    final background = switch (user.accountStatus) {
      AccountStatus.active => colors.primaryContainer,
      AccountStatus.banned => colors.errorContainer,
      AccountStatus.suspended => colors.surfaceContainerHighest,
    };

    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: background,
      label: Text(user.statusLabel),
    );
  }

  // Navigazione tra le pagine restituite dal backend.
  Widget _buildPagination(AdminViewModel vm, AdminUsersPage result) {
    if (result.totalPages <= 1) {
      return const SizedBox.shrink();
    }

    final disabled = vm.isLoadingUsers || vm.isUpdating;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Pagina precedente',
          onPressed: disabled || !result.hasPreviousPage
              ? null
              : vm.previousPage,
          icon: const Icon(Icons.chevron_left),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('${result.page + 1} di ${result.totalPages}'),
        ),

        IconButton(
          tooltip: 'Pagina successiva',
          onPressed: disabled || !result.hasNextPage ? null : vm.nextPage,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  // Messaggio di errore con possibilità di riprovare.
  Widget _errorCard(String message, VoidCallback retry) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: retry, child: const Text('Riprova')),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month/${local.year}';
  }
}
