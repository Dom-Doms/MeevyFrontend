import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/batch_upload_result.dart';
import '../models/group_resource.dart';

/*
 * Descrive un file locale da inviare al server.
 *
 * Non dipende dai Widget o dal selettore Android.
 */
class GroupUploadFile {
  final String path;
  final String filename;

  const GroupUploadFile({required this.path, required this.filename});
}

/*
 * Gestisce le API dei documenti di gruppo.
 *
 * Utilizza il client Dio autenticato già configurato.
 */
class GroupResourcesRepository {
  final Dio _dio;

  GroupResourcesRepository(this._dio);

  /*
   * Recupera i metadati dei file del gruppo.
   */
  Future<List<GroupResource>> getAll(int groupId) async {
    final response = await _dio.get<List<dynamic>>(
      '/groups/$groupId/resources',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta dei documenti non valida.');
    }

    return data.map((item) {
      return GroupResource.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  /*
   * Invia da uno a cinque file con una singola POST.
   *
   * Ogni MultipartFile utilizza la chiave "files",
   * come richiesto dal controller Spring Boot.
   *
   * La concorrenza è gestita dal backend,
   * non da Flutter.
   */
  Future<BatchUploadResult> uploadBatch({
    required int groupId,
    required List<GroupUploadFile> files,
  }) async {
    if (files.isEmpty || files.length > 5) {
      throw ArgumentError('Seleziona da 1 a 5 file per caricamento.');
    }

    final formData = FormData();

    for (final file in files) {
      formData.files.add(
        MapEntry(
          'files',
          await MultipartFile.fromFile(file.path, filename: file.filename),
        ),
      );
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/groups/$groupId/resources/batch',
      data: formData,
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta del caricamento non valida.');
    }

    return BatchUploadResult.fromJson(data);
  }

  /*
   * Scarica il contenuto binario di un documento.
   *
   * Il salvataggio nel dispositivo sarà gestito
   * dalla schermata Flutter.
   */
  Future<Uint8List> download({
    required int groupId,
    required int resourceId,
  }) async {
    final response = await _dio.get<List<int>>(
      '/groups/$groupId/resources/$resourceId/download',
      options: Options(responseType: ResponseType.bytes),
    );

    final data = response.data;

    if (data == null || data.isEmpty) {
      throw const FormatException('Il documento scaricato è vuoto.');
    }

    return data is Uint8List ? data : Uint8List.fromList(data);
  }

  /*
   * Elimina un documento.
   *
   * È il backend a verificare se l'utente
   * dispone dei permessi necessari.
   */
  Future<void> delete({required int groupId, required int resourceId}) async {
    await _dio.delete<void>('/groups/$groupId/resources/$resourceId');
  }
}
