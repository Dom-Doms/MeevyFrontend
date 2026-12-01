import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/batch_upload_result.dart';
import '../../data/models/group_resource.dart';
import '../../data/repositories/group_resources_repository.dart';

enum GroupDeleteResult { deleted, denied, notDeleted, unknown }

/*
 * Gestisce lo stato dei documenti condivisi in un gruppo.
 *
 * La View osserva questo ViewModel, mentre le richieste
 * HTTP vengono delegate al Repository.
 */
class GroupResourcesViewModel extends ChangeNotifier {
  final GroupResourcesRepository _repository;
  final int groupId;

  GroupResourcesViewModel(this._repository, this.groupId);

  List<GroupResource> _resources = [];

  bool _isLoading = false;
  bool _isUploading = false;
  bool _isDownloading = false;
  bool _isDeleting = false;
  bool _disposed = false;

  int? _deletingResourceId;

  String? _errorMessage;
  String? _uploadMessage;
  String? _downloadError;
  String? _deleteMessage;

  BatchUploadResult? _lastUpload;

  List<GroupResource> get resources => List.unmodifiable(_resources);

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  bool get isDownloading => _isDownloading;
  bool get isDeleting => _isDeleting;

  bool get isBusy =>
      _isLoading || _isUploading || _isDownloading || _isDeleting;

  int? get deletingResourceId => _deletingResourceId;

  String? get errorMessage => _errorMessage;
  String? get uploadMessage => _uploadMessage;
  String? get downloadError => _downloadError;
  String? get deleteMessage => _deleteMessage;

  BatchUploadResult? get lastUpload => _lastUpload;

  /*
   * Recupera tutti i documenti del gruppo.
   */
  Future<void> load() async {
    if (isBusy || _disposed) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getAll(groupId);

      if (_disposed) return;

      _resources = result;
    } on DioException catch (error) {
      if (_disposed) return;

      _errorMessage = _readError(error);
    } catch (_) {
      if (_disposed) return;

      _errorMessage = 'Impossibile caricare i documenti.';
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Carica da uno a cinque documenti con una
   * singola richiesta multipart.
   *
   * I worker concorrenti sono gestiti dal backend.
   */
  Future<void> uploadFiles(List<PlatformFile> files) async {
    if (isBusy || _disposed) return;

    _uploadMessage = null;
    _lastUpload = null;

    if (files.isEmpty || files.length > 5) {
      _uploadMessage = 'Seleziona da 1 a 5 file.';
      notifyListeners();
      return;
    }

    // Verifica che i file possano essere letti.
    final invalid = files.any(
      (file) => file.path == null || file.path!.isEmpty || file.size <= 0,
    );

    if (invalid) {
      _uploadMessage = 'Uno o più file sono vuoti o non disponibili.';
      notifyListeners();
      return;
    }
    // Il backend accetta al massimo 20 MB per file.
    const maxFileSize = 20 * 1024 * 1024;

    if (files.any((file) => file.size > maxFileSize)) {
      _uploadMessage = 'Ogni documento può occupare al massimo 20 MB.';
      notifyListeners();
      return;
    }

    _isUploading = true;
    notifyListeners();

    try {
      final selected = files.map((file) {
        return GroupUploadFile(path: file.path!, filename: file.name);
      }).toList();

      final result = await _repository.uploadBatch(
        groupId: groupId,
        files: selected,
      );

      if (_disposed) return;

      // Conserva l'esito di ogni singolo file.
      _lastUpload = result;

      _uploadMessage = '${result.uploaded} di ${result.total} file caricati.';

      if (result.failed > 0) {
        _uploadMessage =
            '$_uploadMessage '
            '${result.failed} non caricati.';
      }

      /*
       * Anche un successo parziale richiede il refresh.
       * I file caricati sono già presenti sul server.
       */
      if (result.uploaded > 0) {
        try {
          final updated = await _repository.getAll(groupId);

          if (_disposed) return;

          _resources = updated;
          _errorMessage = null;
        } catch (_) {
          if (_disposed) return;

          _uploadMessage =
              '$_uploadMessage '
              'Impossibile aggiornare l’elenco.';
        }
      }
    } on DioException catch (error) {
      if (_disposed) return;

      final status = error.response?.statusCode;

      if (status == 413) {
        _uploadMessage = 'Uno o più file sono troppo grandi.';
      } else if (status == 400) {
        _uploadMessage = 'Caricamento non valido. Controlla i file.';
      } else if (status == 401) {
        _uploadMessage = 'Sessione non più valida.';
      } else if (status == 403 || status == 404) {
        _uploadMessage = 'Non hai accesso ai documenti del gruppo.';
      } else if (error.response == null) {
        _uploadMessage = 'Impossibile contattare il server.';
      } else {
        _uploadMessage = 'Caricamento non riuscito.';
      }
    } catch (_) {
      if (_disposed) return;

      _uploadMessage = 'Errore durante il caricamento dei documenti.';
    } finally {
      if (!_disposed) {
        _isUploading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Scarica un documento e verifica che la
   * dimensione corrisponda ai metadati.
   *
   * Il salvataggio fisico rimane nella View.
   */
  Future<Uint8List?> download(GroupResource resource) async {
    if (isBusy || _disposed) return null;

    _isDownloading = true;
    _downloadError = null;
    notifyListeners();

    try {
      final bytes = await _repository.download(
        groupId: groupId,
        resourceId: resource.id,
      );

      if (_disposed) return null;

      if (bytes.lengthInBytes != resource.sizeBytes) {
        _downloadError = 'Il file scaricato è incompleto.';
        return null;
      }

      return bytes;
    } on DioException catch (error) {
      if (_disposed) return null;

      _downloadError = _readError(error);
      return null;
    } catch (_) {
      if (!_disposed) {
        _downloadError = 'Download non riuscito.';
      }

      return null;
    } finally {
      if (!_disposed) {
        _isDownloading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Elimina un documento e verifica lo stato reale
   * tramite un nuovo recupero dell'elenco.
   *
   * Il backend controlla i permessi dell'utente.
   */
  Future<GroupDeleteResult> deleteResource(GroupResource resource) async {
    if (isBusy || _disposed) {
      return GroupDeleteResult.unknown;
    }

    _isDeleting = true;
    _deletingResourceId = resource.id;
    _deleteMessage = null;
    notifyListeners();

    bool confirmed = false;

    try {
      try {
        await _repository.delete(groupId: groupId, resourceId: resource.id);

        confirmed = true;
      } on DioException catch (error) {
        if (_disposed) return GroupDeleteResult.unknown;

        if (error.response?.statusCode == 403) {
          _deleteMessage = 'Non hai i permessi per eliminare questo file.';
          return GroupDeleteResult.denied;
        }

        // L'esito potrebbe essere incerto:
        // verifichiamo se il file esiste ancora.
      } catch (_) {
        // Verifichiamo lo stato effettivo del server.
      }

      if (_disposed) return GroupDeleteResult.unknown;

      try {
        final updated = await _repository.getAll(groupId);

        if (_disposed) return GroupDeleteResult.unknown;

        _resources = updated;
        _errorMessage = null;

        final exists = updated.any((item) => item.id == resource.id);

        if (!exists) {
          _deleteMessage = 'Documento eliminato.';
          return GroupDeleteResult.deleted;
        }

        if (confirmed) {
          _deleteMessage =
              'Il server ha confermato l’eliminazione, '
              'ma il documento risulta ancora presente.';
          return GroupDeleteResult.unknown;
        }

        _deleteMessage = 'Non è stato possibile eliminare il documento.';
        return GroupDeleteResult.notDeleted;
      } catch (_) {
        if (_disposed) return GroupDeleteResult.unknown;

        if (confirmed) {
          // DELETE è riuscita: aggiorniamo la copia locale.
          _resources = _resources
              .where((item) => item.id != resource.id)
              .toList();

          _deleteMessage =
              'Documento eliminato. '
              'Impossibile aggiornare l’elenco completo.';

          return GroupDeleteResult.deleted;
        }

        _deleteMessage =
            'Impossibile verificare l’eliminazione. '
            'Aggiorna l’elenco prima di riprovare.';

        return GroupDeleteResult.unknown;
      }
    } finally {
      if (!_disposed) {
        _isDeleting = false;
        _deletingResourceId = null;
        notifyListeners();
      }
    }
  }

  /*
   * Traduce gli errori HTTP più comuni
   * in messaggi comprensibili per l'utente.
   */
  String _readError(DioException error) {
    final status = error.response?.statusCode;

    if (status == 401) {
      return 'Sessione non più valida.';
    }

    if (status == 403 || status == 404) {
      return 'Documento o gruppo non disponibile.';
    }

    if (error.response == null) {
      return 'Impossibile contattare il server.';
    }

    return 'Operazione non riuscita.';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
