import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meevy_app/features/resource/data/models/batch_upload_result.dart';
import 'package:meevy_app/features/resource/data/models/group_resource.dart';
import 'package:meevy_app/features/resource/data/repositories/group_resources_repository.dart';
import 'package:meevy_app/features/resource/presentation/view_models/group_resources_view_model.dart';

/*
 * Repository fittizio usato soltanto nei test.
 * Permette di verificare il ViewModel senza server.
 */
class FakeGroupResourcesRepository extends GroupResourcesRepository {
  FakeGroupResourcesRepository() : super(Dio());

  final List<GroupResource> stored = [];

  BatchUploadResult? batchResult;
  bool denyDelete = false;

  int uploadCalls = 0;
  int loadCalls = 0;

  @override
  Future<List<GroupResource>> getAll(int groupId) async {
    loadCalls++;
    return List.of(stored);
  }

  @override
  Future<BatchUploadResult> uploadBatch({
    required int groupId,
    required List<GroupUploadFile> files,
  }) async {
    uploadCalls++;

    if (batchResult == null) {
      throw StateError('Risultato non configurato.');
    }

    return batchResult!;
  }

  @override
  Future<void> delete({required int groupId, required int resourceId}) async {
    if (denyDelete) {
      final options = RequestOptions(
        path: '/groups/$groupId/resources/$resourceId',
      );

      throw DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 403),
      );
    }

    stored.removeWhere((file) => file.id == resourceId);
  }
}

GroupResource sampleResource() {
  return GroupResource(
    id: 10,
    originalFilename: 'appunti.pdf',
    contentType: 'application/pdf',
    sizeBytes: 120,
    createdAt: DateTime.utc(2026, 12, 1),
  );
}

void main() {
  test('load retrieves group files', () async {
    final repo = FakeGroupResourcesRepository();
    repo.stored.add(sampleResource());

    final vm = GroupResourcesViewModel(repo, 4);

    await vm.load();

    expect(vm.resources.length, 1);
    expect(vm.resources.first.originalFilename, 'appunti.pdf');
    expect(vm.errorMessage, isNull);
    expect(vm.isLoading, isFalse);

    vm.dispose();
  });

  test('batch parses partial success', () {
    final result = BatchUploadResult.fromJson({
      'total': 2,
      'uploaded': 1,
      'failed': 1,
      'results': [
        {
          'index': 0,
          'filename': 'appunti.pdf',
          'uploaded': true,
          'resource': {
            'id': 10,
            'originalFilename': 'appunti.pdf',
            'contentType': 'application/pdf',
            'sizeBytes': 120,
            'subjectId': null,
            'createdAt': '2026-12-01T10:00:00Z',
          },
          'errorCode': null,
          'message': null,
        },
        {
          'index': 1,
          'filename': 'vuoto.pdf',
          'uploaded': false,
          'resource': null,
          'errorCode': 'INVALID_RESOURCE',
          'message': 'File non valido.',
        },
      ],
    });

    expect(result.total, 2);
    expect(result.uploaded, 1);
    expect(result.failed, 1);
    expect(result.results.first.resource?.id, 10);
    expect(result.results.last.uploaded, isFalse);
    expect(result.results.last.errorCode, 'INVALID_RESOURCE');
  });

  test('upload refreshes files after partial success', () async {
    final repo = FakeGroupResourcesRepository();

    repo.stored.add(sampleResource());

    repo.batchResult = BatchUploadResult(
      total: 2,
      uploaded: 1,
      failed: 1,
      results: [
        BatchFileResult(
          index: 0,
          filename: 'appunti.pdf',
          uploaded: true,
          resource: sampleResource(),
          errorCode: null,
          message: null,
        ),
        const BatchFileResult(
          index: 1,
          filename: 'vuoto.pdf',
          uploaded: false,
          resource: null,
          errorCode: 'INVALID_RESOURCE',
          message: 'File non valido.',
        ),
      ],
    );

    final vm = GroupResourcesViewModel(repo, 4);

    await vm.uploadFiles([
      PlatformFile(name: 'appunti.pdf', size: 120, path: 'appunti.pdf'),
      PlatformFile(name: 'vuoto.pdf', size: 100, path: 'vuoto.pdf'),
    ]);

    expect(repo.uploadCalls, 1);
    expect(repo.loadCalls, 1);
    expect(vm.lastUpload?.uploaded, 1);
    expect(vm.lastUpload?.failed, 1);
    expect(vm.resources.length, 1);
    expect(vm.isUploading, isFalse);

    vm.dispose();
  });

  test('upload rejects more than five files', () async {
    final repo = FakeGroupResourcesRepository();
    final vm = GroupResourcesViewModel(repo, 4);

    final files = List.generate(
      6,
      (index) => PlatformFile(
        name: 'file$index.pdf',
        size: 100,
        path: 'file$index.pdf',
      ),
    );

    await vm.uploadFiles(files);

    expect(repo.uploadCalls, 0);
    expect(vm.lastUpload, isNull);
    expect(vm.uploadMessage, contains('1 a 5'));

    vm.dispose();
  });

  test('delete respects forbidden response', () async {
    final repo = FakeGroupResourcesRepository();
    repo.stored.add(sampleResource());
    repo.denyDelete = true;

    final vm = GroupResourcesViewModel(repo, 4);
    await vm.load();

    final result = await vm.deleteResource(sampleResource());

    expect(result, GroupDeleteResult.denied);
    expect(vm.resources.length, 1);
    expect(vm.deleteMessage, contains('permessi'));
    expect(vm.isDeleting, isFalse);

    vm.dispose();
  });

  test('delete removes confirmed document', () async {
    final repo = FakeGroupResourcesRepository();
    repo.stored.add(sampleResource());

    final vm = GroupResourcesViewModel(repo, 4);
    await vm.load();

    final result = await vm.deleteResource(sampleResource());

    expect(result, GroupDeleteResult.deleted);
    expect(vm.resources, isEmpty);
    expect(vm.isDeleting, isFalse);

    vm.dispose();
  });
}
