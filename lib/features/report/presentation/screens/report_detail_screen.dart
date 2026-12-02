import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/report.dart';
import '../../data/models/report_types.dart';
import '../view_models/report_detail_view_model.dart';

/*
 * Mostra il dettaglio di una segnalazione.
 *
 * In modalità moderazione permette di intervenire
 * sulla segnalazione, rispettando stato e assegnazione.
 *
 * currentUserId sarà fornito dal routing tramite
 * l'identità dell'utente autenticato.
 */
class ReportDetailScreen extends StatefulWidget {
  final int? currentUserId;

  const ReportDetailScreen({super.key, this.currentUserId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  // Mostra il risultato di un'operazione.
  Future<void> _run(
    ReportDetailViewModel vm,
    Future<bool> Function() action,
    String successMessage,
  ) async {
    final success = await action();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? successMessage
              : vm.actionError ?? 'Operazione non riuscita.',
        ),
      ),
    );
  }

  // Richiede conferma prima della presa in carico.
  Future<void> _take(ReportDetailViewModel vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Prendere in carico?'),
        content: const Text('Diventerai il responsabile della segnalazione.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await _run(vm, vm.take, 'Segnalazione presa in carico.');
  }

  // Richiede una motivazione per le azioni di moderazione.
  Future<String?> _askNote(String title, {String? warning}) {
    return showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(title: title, warning: warning),
    );
  }

  // Inoltra la segnalazione all'amministrazione.
  Future<void> _escalate(ReportDetailViewModel vm) async {
    final note = await _askNote('Inoltra all’amministrazione');

    if (!mounted || note == null) return;

    await _run(vm, () => vm.escalate(note), 'Segnalazione inoltrata.');
  }

  /*
   * Permette di risolvere senza sanzione oppure
   * con espulsione, quando applicabile.
   */

  Future<void> _resolve(ReportDetailViewModel vm, Report report) async {
    // Nei gruppi è possibile espellere un membro.
    final canRemove =
        report.route != ReportRoute.admin &&
        report.groupId != null &&
        report.targetUserId != null &&
        report.targetUserId != widget.currentUserId;

    // Nelle segnalazioni amministrative è possibile
    // bannare l'utente responsabile o l'autore del messaggio.
    final canBan =
        report.route == ReportRoute.admin &&
        (report.targetType == ReportTargetType.user ||
            report.targetType == ReportTargetType.message) &&
        report.targetUserId != null &&
        report.targetUserId != widget.currentUserId;

    ReportResolutionAction? action;

    if (canRemove || canBan) {
      action = await showDialog<ReportResolutionAction>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Come vuoi risolvere?'),
          children: [
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(dialogContext, ReportResolutionAction.none),
              child: const Text('Risolvi senza sanzione'),
            ),

            if (canRemove)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  ReportResolutionAction.removeMember,
                ),
                child: const Text('Risolvi ed espelli il membro'),
              ),

            if (canBan)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  ReportResolutionAction.banUser,
                ),
                child: const Text('Risolvi e banna utente'),
              ),
          ],
        ),
      );
    } else {
      // Segnalazioni generali o contro un gruppo:
      // nessuna sanzione applicabile.
      action = ReportResolutionAction.none;
    }

    if (!mounted || action == null) return;

    String? warning;

    if (action == ReportResolutionAction.removeMember) {
      warning =
          'Attenzione: il membro verrà espulso '
          'dal gruppo se il backend autorizza '
          'questa operazione.';
    } else if (action == ReportResolutionAction.banUser) {
      warning =
          'Attenzione: l\'account verrà bannato '
          'dall\'intera piattaforma Meevy. '
          'L\'utente non potrà più accedere.';
    }

    final note = await _askNote('Risolvi segnalazione', warning: warning);

    if (!mounted || note == null) return;

    await _run(
      vm,
      () => vm.resolve(action: action!, note: note),
      'Segnalazione risolta.',
    );
  }

  // Rifiuta una segnalazione con motivazione.
  Future<void> _reject(ReportDetailViewModel vm) async {
    final note = await _askNote('Rifiuta segnalazione');

    if (!mounted || note == null) return;

    await _run(vm, () => vm.reject(note), 'Segnalazione rifiutata.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportDetailViewModel>();
    final report = vm.report;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio segnalazione'),
        actions: [
          IconButton(
            tooltip: 'Aggiorna',
            onPressed: vm.isLoading || vm.isSaving ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: report == null
          ? _buildUnavailable(vm)
          : RefreshIndicator(
              onRefresh: vm.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (vm.isLoading || vm.isSaving) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 16),
                  ],

                  if (vm.errorMessage != null) _messageCard(vm.errorMessage!),

                  _buildInfo(report),

                  const SizedBox(height: 24),

                  if (vm.moderation) ...[
                    _buildModeration(vm, report),
                    const SizedBox(height: 24),
                    _buildHistory(vm),
                  ],
                ],
              ),
            ),
    );
  }

  // Stato iniziale, errore o segnalazione assente.
  Widget _buildUnavailable(ReportDetailViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              vm.errorMessage ?? 'Segnalazione non disponibile.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: vm.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }

  // Dati principali della segnalazione.
  Widget _buildInfo(Report report) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Segnalazione #${report.id}',
              style: theme.textTheme.titleLarge,
            ),

            const SizedBox(height: 20),

            _info('Tipo', report.targetType.label),
            _info('Stato', report.status.label),
            _info('Destinazione', report.route.label),
            _info('Priorità', report.priority.label),

            if (report.groupName != null) _info('Gruppo', report.groupName!),

            _info('Contenuto', report.targetSummary),

            if (report.assignedToUserId != null)
              _info('Responsabile', 'Utente #${report.assignedToUserId}'),

            _info('Creata il', _formatDate(report.createdAt)),

            if (report.closedAt != null)
              _info('Chiusa il', _formatDate(report.closedAt!)),

            const Divider(height: 32),

            Text('Motivazione', style: theme.textTheme.titleMedium),

            const SizedBox(height: 8),

            Text(report.reason),
          ],
        ),
      ),
    );
  }

  // Singolo campo informativo.
  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 3),
          Text(value),
        ],
      ),
    );
  }

  /*
   * Mostra le operazioni compatibili con lo stato.
   *
   * Per risolvere o rifiutare, l'utente corrente
   * deve essere l'assegnatario della segnalazione.
   *
   * Il backend verifica nuovamente tutti i permessi.
   */
  Widget _buildModeration(ReportDetailViewModel vm, Report report) {
    final canAct =
        !vm.isLoading && !vm.isSaving && widget.currentUserId != null;

    final assignedToMe =
        widget.currentUserId != null &&
        report.assignedToUserId == widget.currentUserId;

    final canTake =
        canAct &&
        (report.status == ReportStatus.open ||
            report.status == ReportStatus.escalated);

    final canClose =
        canAct && report.status == ReportStatus.inProgress && assignedToMe;

    final canEscalate =
        canAct &&
        report.route != ReportRoute.admin &&
        (report.status == ReportStatus.open || canClose);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Moderazione', style: Theme.of(context).textTheme.titleLarge),

        const SizedBox(height: 12),

        if (widget.currentUserId == null)
          _messageCard(
            'Identità del moderatore non disponibile. '
            'Le operazioni sono disabilitate.',
          ),

        if (vm.actionError != null) _messageCard(vm.actionError!),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (canTake)
              FilledButton.icon(
                onPressed: () => _take(vm),
                icon: const Icon(Icons.assignment_ind_outlined),
                label: const Text('Prendi in carico'),
              ),

            if (canEscalate)
              OutlinedButton.icon(
                onPressed: () => _escalate(vm),
                icon: const Icon(Icons.forward_to_inbox_outlined),
                label: const Text('Inoltra'),
              ),

            if (canClose) ...[
              FilledButton.icon(
                onPressed: () => _resolve(vm, report),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Risolvi'),
              ),
              OutlinedButton.icon(
                onPressed: () => _reject(vm),
                icon: const Icon(Icons.close),
                label: const Text('Rifiuta'),
              ),
            ],
          ],
        ),

        if (!canTake &&
            !canClose &&
            !canEscalate &&
            widget.currentUserId != null)
          const Text(
            'Nessuna operazione disponibile '
            'per lo stato o l’assegnazione attuale.',
          ),
      ],
    );
  }

  // Storico interno degli interventi di moderazione.
  Widget _buildHistory(ReportDetailViewModel vm) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Storico degli interventi', style: theme.textTheme.titleLarge),

        const SizedBox(height: 12),

        if (vm.historyError != null) _messageCard(vm.historyError!),

        if (vm.history.isEmpty && vm.historyError == null)
          const Text('Nessun intervento disponibile.'),

        for (final entry in vm.history)
          Card(
            elevation: 0,
            child: ListTile(
              title: Text(entry.action.label),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    'Utente #${entry.actorUserId} · '
                    '${_formatDate(entry.createdAt)}',
                  ),
                  if (entry.note != null && entry.note!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(entry.note!),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${entry.previousStatus?.label ?? "—"} '
                    '→ ${entry.newStatus.label}',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _messageCard(String message) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }

  // Visualizza le date nel fuso locale del dispositivo.
  String _formatDate(DateTime date) {
    final value = date.toLocal();

    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(value.day)}/${two(value.month)}/${value.year} '
        '${two(value.hour)}:${two(value.minute)}';
  }
}

/*
 * Dialog per le motivazioni di moderazione.
 *
 * Accetta soltanto un testo non vuoto
 * con lunghezza massima di 500 caratteri.
 */
class _NoteDialog extends StatefulWidget {
  final String title;
  final String? warning;

  const _NoteDialog({required this.title, this.warning});

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = _controller.text.trim();

    final valid = note.isNotEmpty && note.length <= 500;

    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.warning != null) ...[
              Text(widget.warning!),
              const SizedBox(height: 16),
            ],

            TextField(
              controller: _controller,
              maxLength: 500,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Motivazione',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, note) : null,
          child: const Text('Conferma'),
        ),
      ],
    );
  }
}
