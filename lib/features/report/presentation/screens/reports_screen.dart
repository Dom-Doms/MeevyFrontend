import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/report.dart';
import '../../data/models/report_types.dart';
import '../view_models/reports_view_model.dart';

/*
 * Schermata riutilizzabile per gli elenchi delle segnalazioni.
 *
 * Il ViewModel determina quale elenco recuperare:
 * personale, del gruppo oppure amministrativo.
 *
 * L'apertura del dettaglio viene gestita dal router.
 */
class ReportsScreen extends StatelessWidget {
  final ValueChanged<Report> onOpenReport;

  const ReportsScreen({super.key, required this.onOpenReport});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportsViewModel>();

    final title = switch (vm.scope) {
      ReportListScope.mine => 'Le mie segnalazioni',
      ReportListScope.group => 'Segnalazioni del gruppo',
      ReportListScope.admin => 'Segnalazioni amministrative',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Aggiorna',
            onPressed: vm.isLoading ? null : vm.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtro condiviso tra i tre tipi di elenco.
          Padding(
            padding: const EdgeInsets.all(16),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Filtra per stato',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<ReportStatus?>(
                  value: vm.status,
                  isExpanded: true,
                  onChanged: (status) {
                    vm.setStatus(status);
                  },
                  items: [
                    const DropdownMenuItem<ReportStatus?>(
                      value: null,
                      child: Text('Tutte'),
                    ),
                    for (final status in ReportStatus.values)
                      DropdownMenuItem<ReportStatus?>(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: vm.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  if (vm.isLoading) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 16),
                  ],

                  if (vm.errorMessage != null) ...[
                    _ErrorMessage(
                      message: vm.errorMessage!,
                      onRetry: vm.refresh,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Stato vuoto mostrato solo dopo un caricamento.
                  if (!vm.isLoading &&
                      vm.errorMessage == null &&
                      vm.reports.isEmpty)
                    const _EmptyReports(),

                  // Ogni scheda apre il dettaglio corrispondente.
                  for (final report in vm.reports)
                    _ReportCard(
                      report: report,
                      onTap: () => onOpenReport(report),
                    ),

                  if (vm.reportsPage != null) ...[
                    const SizedBox(height: 16),
                    _Pagination(vm: vm),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/*
 * Scheda riassuntiva di una segnalazione.
 *
 * Mostra il contenuto segnalato, la motivazione,
 * lo stato, la destinazione e la data di creazione.
 */
class _ReportCard extends StatelessWidget {
  final Report report;
  final VoidCallback onTap;

  const _ReportCard({required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${report.targetType.label} #${report.id}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(report.status.label),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                report.targetSummary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 8),

              Text(report.reason, maxLines: 3, overflow: TextOverflow.ellipsis),

              const SizedBox(height: 12),

              Text(report.route.label, style: theme.textTheme.bodySmall),

              const SizedBox(height: 4),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatDate(report.createdAt),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),

                  if (report.priority == ReportPriority.high)
                    Text(
                      'Priorità alta',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),

                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Formatta la data locale senza dipendenze aggiuntive.
  String _formatDate(DateTime date) {
    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }
}

// Messaggio quando non ci sono segnalazioni.
class _EmptyReports extends StatelessWidget {
  const _EmptyReports();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 56),
          SizedBox(height: 16),
          Text('Nessuna segnalazione trovata.', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// Mostra un errore e permette di ripetere il caricamento.
class _ErrorMessage extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorMessage({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }
}

/*
 * Controlli di navigazione tra pagine.
 *
 * Il numero di pagina restituito dal backend
 * parte da zero, mentre la UI parte da uno.
 */
class _Pagination extends StatelessWidget {
  final ReportsViewModel vm;

  const _Pagination({required this.vm});

  @override
  Widget build(BuildContext context) {
    final page = vm.reportsPage!;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Pagina precedente',
          onPressed: vm.isLoading || !vm.hasPreviousPage
              ? null
              : vm.previousPage,
          icon: const Icon(Icons.chevron_left),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            page.totalPages == 0
                ? '0 di 0'
                : '${page.page + 1} di ${page.totalPages}',
          ),
        ),

        IconButton(
          tooltip: 'Pagina successiva',
          onPressed: vm.isLoading || !vm.hasNextPage ? null : vm.nextPage,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
