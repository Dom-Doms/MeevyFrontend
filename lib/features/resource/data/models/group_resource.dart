/*
 * Metadati di un documento caricato in un gruppo.
 *
 * Il backend restituisce ResourceResponse anche
 * per i documenti di gruppo.
 */
class GroupResource {
  final int id;
  final String originalFilename;
  final String? contentType;
  final int sizeBytes;
  final DateTime createdAt;

  const GroupResource({
    required this.id,
    required this.originalFilename,
    required this.contentType,
    required this.sizeBytes,
    required this.createdAt,
  });

  factory GroupResource.fromJson(Map<String, dynamic> json) {
    return GroupResource(
      id: json['id'] as int,
      originalFilename: json['originalFilename'] as String,
      contentType: json['contentType'] as String?,
      sizeBytes: json['sizeBytes'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
