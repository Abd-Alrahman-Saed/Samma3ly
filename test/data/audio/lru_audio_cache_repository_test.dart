import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_mobile/data/audio/lru_audio_cache_repository_impl.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/audio_cache_dao.dart';

void main() {
  late AppDatabase db;
  late AudioCacheDao dao;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = AudioCacheDao(db);
    tempDir = await Directory.systemTemp.createTemp('samma3ly_cache_test_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('TS-020: cache hit triggers 0 network calls, cache miss downloads once', () async {
    var urlFetches = 0;
    var httpDownloads = 0;

    final client = MockClient.streaming((req, body) async {
      httpDownloads++;
      final bytes = Uint8List.fromList(List<int>.filled(500, 0x11));
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        contentLength: bytes.length,
      );
    });

    final repo = LruAudioCacheRepositoryImpl(
      audioCacheDao: dao,
      fetchSignedUrl: (id) async {
        urlFetches++;
        return 'https://example.invalid/signed/$id.m4a';
      },
      httpClient: client,
      cacheDirResolver: () async => tempDir,
      maxCacheBytes: 2000,
    );

    final path1 = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-1',
    );
    expect(await File(path1).exists(), isTrue);
    expect(urlFetches, 1);
    expect(httpDownloads, 1);

    // Second call is a 0-egress cache hit!
    final path2 = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-1',
    );
    expect(path2, path1);
    expect(urlFetches, 1);
    expect(httpDownloads, 1);
  });

  test('TS-020: LRU evicts oldest untouched entry and never evicts active playback file', () async {
    final client = MockClient.streaming((req, body) async {
      final bytes = Uint8List.fromList(List<int>.filled(600, 0x22));
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        contentLength: bytes.length,
      );
    });

    final repo = LruAudioCacheRepositoryImpl(
      audioCacheDao: dao,
      fetchSignedUrl: (id) async => 'https://example.invalid/$id.m4a',
      httpClient: client,
      cacheDirResolver: () async => tempDir,
      maxCacheBytes: 1200, // Fits at most 2 entries of 600 bytes.
    );

    final p1 = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-1',
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final p2 = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-2',
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    // Download sub-3 while sub-1 is actively playing -> sub-2 must be evicted instead of sub-1!
    final p3 = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-3',
      activePlaybackSubmissionId: 'sub-1',
    );

    expect(await File(p1).exists(), isTrue);
    expect(await File(p2).exists(), isFalse);
    expect(await File(p3).exists(), isTrue);
    expect(await repo.totalBytesForOwner('user-a'), 1200);
  });

  test('TS-020: cross-account isolation keeps owner-b cache intact when clearing owner-a', () async {
    final client = MockClient.streaming((req, body) async {
      final bytes = Uint8List.fromList(List<int>.filled(300, 0x33));
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        contentLength: bytes.length,
      );
    });

    final repo = LruAudioCacheRepositoryImpl(
      audioCacheDao: dao,
      fetchSignedUrl: (id) async => 'https://example.invalid/$id.m4a',
      httpClient: client,
      cacheDirResolver: () async => tempDir,
    );

    final pathA = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-a',
      submissionId: 'sub-a',
    );
    final pathB = await repo.getOrDownloadAudio(
      ownerCloudUserId: 'user-b',
      submissionId: 'sub-b',
    );

    await repo.clearForOwner('user-a');

    expect(await File(pathA).exists(), isFalse);
    expect(await File(pathB).exists(), isTrue);
    expect(await repo.getCachedPath(ownerCloudUserId: 'user-a', submissionId: 'sub-a'), isNull);
    expect(await repo.getCachedPath(ownerCloudUserId: 'user-b', submissionId: 'sub-b'), pathB);
  });
}
