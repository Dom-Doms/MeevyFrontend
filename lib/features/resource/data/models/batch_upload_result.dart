import 'group_resource.dart';

/*
 * Risultato individuale di un file inviato
 * attraverso l'upload batch.
 */
class BatchFileResult {
  final int index;
  final String? filename;
  final bool uploaded;
  final GroupResource? resource;
  final String? errorCode;
  final String? message;

  const BatchFileResult({
    required this.index,
    required this.filename,
    required this.uploaded,
    required this.resource,
    required this.errorCode,
    required this.message,
  });

  factory BatchFileResult.fromJson(Map<String, dynamic> json) {
    final resourceJson = json['resource'];

    return BatchFileResult(
      index: json['index'] as int,
      filename: json['filename'] as String?,
      uploaded: json['uploaded'] as bool,
      resource: resourceJson == null
          ? null
          : GroupResource.fromJson(
              Map<String, dynamic>.from(resourceJson as Map),
            ),
      errorCode: json['errorCode'] as String?,
      message: json['message'] as String?,
    );
  }
}

/*
 * Riepilogo dell'operazione batch.
 *
 * Mantiene anche gli errori individuali:
 * un file fallito non annulla quelli già caricati.
 */
class BatchUploadResult {
  final int total;
  final int uploaded;
  final int failed;
  final List<BatchFileResult> results;

  const BatchUploadResult({
    required this.total,
    required this.uploaded,
    required this.failed,
    required this.results,
  });

  factory BatchUploadResult.fromJson(Map<String, dynamic> json) {
    final items = json['results'] as List<dynamic>;

    return BatchUploadResult(
      total: json['total'] as int,
      uploaded: json['uploaded'] as int,
      failed: json['failed'] as int,
      results: List.unmodifiable(
        items.map(
          (item) =>
              BatchFileResult.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      ),
    );
  }
}
