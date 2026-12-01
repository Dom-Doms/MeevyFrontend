import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../group/data/models/study_group.dart';
import '../../data/models/batch_upload_result.dart';
import '../../data/models/group_resource.dart';
import '../view_models/group_resources_view_model.dart';

enum _FileAction { delete }

/*
 * Schermata dei documenti condivisi in un gruppo.
 *
 * Utilizza il ViewModel fornito dalla route.
 * La View gestisce soltanto l'interfaccia,
 * la selezione dei file e il salvataggio locale.
 */
class GroupResourcesScreen extends StatefulWidget {
  final StudyGroup group;

  const GroupResourcesScreen({super.key, required this.group});

  @override
  State<GroupResourcesScreen> createState() => _GroupResourcesScreenState();
}

class _GroupResourcesScreenState extends State<GroupResourcesScreen> {
  String _query = '';

  // Documento attualmente in fase di download.
  int? _activeDownloadId;

  /*
   * Converte la dimensione in un formato leggibile.
   */
  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /*
   * Restituisce una descrizione breve del formato.
   */
  String _fileType(String filename) {
    final dot = filename.lastIndexOf('.');

    if (dot <= 0 || dot == filename.length - 1) {
      return 'FILE';
    }

    final extension = filename.substring(dot + 1).toUpperCase();

    return extension.length <= 7 ? extension : 'FILE';
  }

  /*
   * Icona del documento coerente con lo stile Meevy.
   */
  Widget _fileIcon(GroupResource resource) {
    final filename = resource.originalFilename.toLowerCase();

    final IconData icon;
    final Color color;

    if (filename.endsWith('.pdf')) {
      icon = Icons.picture_as_pdf_outlined;
      color = const Color(0xFFB84942);
    } else if (filename.endsWith('.docx') || filename.endsWith('.doc')) {
      icon = Icons.description_outlined;
      color = const Color(0xFF287DB5);
    } else if (filename.endsWith('.txt')) {
      icon = Icons.article_outlined;
      color = const Color(0xFF4D8B67);
    } else {
      icon = Icons.insert_drive_file_outlined;
      color = Theme.of(context).colorScheme.primary;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 26),
    );
  }

  /*
   * Mostra un messaggio temporaneo.
   */
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /*
   * Apre il selettore Android e invia tutti
   * i file selezionati con una sola richiesta batch.
   */
  Future<void> _pickAndUpload(GroupResourcesViewModel vm) async {
    if (vm.isBusy) return;

    try {
      final picked = await FilePicker.pickFiles(
        allowMultiple: true,
        withData: false,
      );

      if (!mounted || picked == null) return;

      await vm.uploadFiles(picked.files);

      if (!mounted) return;

      final result = vm.lastUpload;

      if (result != null) {
        await _showBatchResult(result);

        // Se il refresh fallisce, conserviamo
        // comunque il risultato del caricamento.
        if (mounted &&
            vm.uploadMessage?.contains('Impossibile aggiornare') == true) {
          _showMessage(vm.uploadMessage!);
        }
      } else if (vm.uploadMessage != null) {
        _showMessage(vm.uploadMessage!);
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage('Impossibile selezionare o caricare i documenti.');
    }
  }

  /*
   * Mostra il risultato dei singoli file.
   *
   * Un errore individuale non annulla
   * i documenti caricati correttamente.
   */
  Future<void> _showBatchResult(BatchUploadResult result) async {
    final colors = Theme.of(context).colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Risultato caricamento',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),

                const SizedBox(height: 8),

                Text(
                  '${result.uploaded} caricati · '
                  '${result.failed} non caricati',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),

                const SizedBox(height: 20),

                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 350),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: result.results.length,
                    separatorBuilder: (_, _) => const Divider(height: 20),
                    itemBuilder: (context, index) {
                      final file = result.results[index];

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            file.uploaded
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                            color: file.uploaded
                                ? colors.primary
                                : colors.error,
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file.filename ?? 'File ${file.index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(
                                  file.uploaded
                                      ? 'Caricato correttamente'
                                      : file.message ??
                                            'Caricamento non riuscito',
                                  style: TextStyle(
                                    color: file.uploaded
                                        ? colors.onSurfaceVariant
                                        : colors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('Chiudi'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /*
   * Scarica i byte dal backend e apre
   * il selettore per salvare il file sul telefono.
   */
  Future<void> _download(
    GroupResource resource,
    GroupResourcesViewModel vm,
  ) async {
    if (vm.isBusy || _activeDownloadId != null) return;

    setState(() {
      _activeDownloadId = resource.id;
    });

    try {
      final bytes = await vm.download(resource);

      if (!mounted) return;

      if (bytes == null) {
        _showMessage(vm.downloadError ?? 'Download non riuscito.');
        return;
      }

      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Salva documento',
        fileName: resource.originalFilename,
        bytes: bytes,
      );

      if (!mounted || savedPath == null) return;

      _showMessage('${resource.originalFilename} salvato correttamente.');
    } catch (_) {
      if (mounted) {
        _showMessage('Impossibile salvare il documento.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _activeDownloadId = null;
        });
      }
    }
  }

  /*
   * Conferma ed esegue l'eliminazione.
   *
   * Il backend determina se l'utente
   * può eliminare il documento.
   */
  Future<void> _delete(
    GroupResource resource,
    GroupResourcesViewModel vm,
  ) async {
    if (vm.isBusy || _activeDownloadId != null) return;

    final colors = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminare il documento?'),
        content: Text(
          'Vuoi eliminare definitivamente '
          '"${resource.originalFilename}"?\n\n'
          'Questa operazione non può essere annullata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await vm.deleteResource(resource);

    if (!mounted) return;

    _showMessage(vm.deleteMessage ?? 'Operazione non completata.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupResourcesViewModel>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final filtered = vm.resources.where((resource) {
      return resource.originalFilename.toLowerCase().contains(
        _query.trim().toLowerCase(),
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Torna alla dashboard',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.groupDashboard(widget.group.id));
            }
          },
        ),

        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Appunti del gruppo'),
            Text(
              widget.group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: 'Aggiorna documenti',
            onPressed: vm.isBusy ? null : vm.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              decoration: const InputDecoration(
                hintText: 'Cerca un file...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),

          if (vm.isUploading) const LinearProgressIndicator(),

          Expanded(child: _buildList(vm, filtered)),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        heroTag: 'group_files_${widget.group.id}',
        tooltip: 'Carica documenti',
        onPressed: vm.isBusy || _activeDownloadId != null
            ? null
            : () => _pickAndUpload(vm),
        child: const Icon(Icons.add),
      ),
    );
  }

  /*
   * Mostra caricamento, eventuali errori,
   * stato vuoto ed elenco dei documenti.
   */
  Widget _buildList(GroupResourcesViewModel vm, List<GroupResource> resources) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (vm.isLoading && vm.resources.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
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
                      onPressed: vm.isBusy ? null : vm.load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Riprova'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],

          if (resources.isEmpty) ...[
            const SizedBox(height: 70),

            Icon(Icons.folder_open_outlined, size: 64, color: colors.primary),

            const SizedBox(height: 16),

            Text(
              vm.resources.isEmpty
                  ? 'Nessun documento condiviso'
                  : 'Nessun file trovato',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),

            const SizedBox(height: 8),

            if (vm.resources.isEmpty)
              Text(
                'I documenti caricati dai membri '
                'del gruppo compariranno qui.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                resources.length == 1
                    ? '1 documento'
                    : '${resources.length} documenti',
                style: theme.textTheme.titleMedium,
              ),
            ),

            for (final resource in resources) ...[
              _buildFileCard(resource, vm),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  /*
   * Card di un documento condiviso.
   */
  Widget _buildFileCard(GroupResource resource, GroupResourcesViewModel vm) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final date = MaterialLocalizations.of(
      context,
    ).formatShortDate(resource.createdAt.toLocal());

    final isBusy = vm.isBusy || _activeDownloadId != null;

    final downloading = _activeDownloadId == resource.id;
    final deleting = vm.deletingResourceId == resource.id;

    return Card(
      key: ValueKey(resource.id),
      elevation: 0,
      color: colors.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),

        leading: _fileIcon(resource),

        title: Text(
          resource.originalFilename,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${_fileType(resource.originalFilename)} · '
            '${_formatSize(resource.sizeBytes)} · $date',
          ),
        ),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Scarica documento',
              onPressed: isBusy ? null : () => _download(resource, vm),
              icon: downloading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.download_outlined, color: colors.primary),
            ),

            if (deleting)
              const SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              PopupMenuButton<_FileAction>(
                tooltip: 'Altre azioni',
                enabled: !isBusy,
                icon: const Icon(Icons.more_vert),
                onSelected: (action) {
                  switch (action) {
                    case _FileAction.delete:
                      _delete(resource, vm);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _FileAction.delete,
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: colors.error),
                        const SizedBox(width: 12),
                        const Text('Elimina'),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
