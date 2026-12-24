import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/errors/app_error.dart';
import '../../domain/repositories/online/audio_cache_repository.dart';
import '../local/database/app_database.dart';
import '../local/database/daos/audio_cache_dao.dart';

typedef SignedUrlFetcher = Future<String> Function(String submissionId);
typedef CacheDirResolver = Future<Directory> Function();

class LruAudioCacheRepositoryImpl implements AudioCacheRepository {
  LruAudioCacheRepositoryImpl({
    required AudioCacheDao audioCacheDao,
    required SignedUrlFetcher fetchSignedUrl,
    http.Client? httpClient,
    CacheDirResolver? cacheDirResolver,
    this.maxCacheBytes = defaultMaxCacheBytes,
  })  : _dao = audioCacheDao,
        _fetchSignedUrl = fetchSignedUrl,
        _httpClient = httpClient ?? http.Client(),
        _cacheDirResolver = cacheDirResolver ?? _defaultCacheDir;

  static const int defaultMaxCacheBytes = 150 * 1024 * 1024; // 157,286,400 bytes

  final AudioCacheDao _dao;
  final SignedUrlFetcher _fetchSignedUrl;
  final http.Client _httpClient;
  final CacheDirResolver _cacheDirResolver;
  final int maxCacheBytes;

  static Future<Directory> _defaultCacheDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'audio_cache'));
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String?> getCachedPath({
    required String ownerCloudUserId,
    required String submissionId,
  }) async {
    final entry = await _dao.getById(ownerCloudUserId, submissionId);
    if (entry == null) return null;
    final file = File(entry.filePath);
    if (!await file.exists()) {
      await _dao.deleteById(ownerCloudUserId, submissionId);
      return null;
    }
    // Touch LRU timestamp on cache hit.
    await _dao.save(
      ownerCloudUserId,
      entry.copyWith(lastAccessedAt: DateTime.now().toUtc()),
    );
    return entry.filePath;
  }

  @override
  Future<String> getOrDownloadAudio({
    required String ownerCloudUserId,
    required String submissionId,
    String? activePlaybackSubmissionId,
    void Function(double progress)? onProgress,
  }) async {
    final existing = await getCachedPath(
      ownerCloudUserId: ownerCloudUserId,
      submissionId: submissionId,
    );
    if (existing != null) {
      onProgress?.call(1.0);
      return existing;
    }

    // Cache miss: fetch short-lived signed URL in memory only (never logged or persisted).
    final signedUrl = await _fetchSignedUrl(submissionId);
    final dir = await _cacheDirResolver();
    final ownerDir = Directory(p.join(dir.path, ownerCloudUserId));
    await ownerDir.create(recursive: true);

    final finalPath = p.join(ownerDir.path, '$submissionId.m4a');
    final partPath = '$finalPath.part';
    final partFile = File(partPath);
    if (await partFile.exists()) {
      await partFile.delete();
    }

    try {
      final request = http.Request('GET', Uri.parse(signedUrl));
      final streamed = await _httpClient.send(request);
      if (streamed.statusCode == 410) {
        throw const AppError.audioExpired();
      }
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw const AppError.network(
          message: 'تعذر تحميل التسجيل الصوتي. تحقق من الاتصال وحاول مجدداً.',
        );
      }

      final total = streamed.contentLength ?? 0;
      var received = 0;
      final sink = partFile.openWrite();
      try {
        await for (final chunk in streamed.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            onProgress?.call((received / total).clamp(0.0, 1.0));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      final sizeBytes = await partFile.length();
      await _evictIfNeeded(
        ownerCloudUserId: ownerCloudUserId,
        incomingBytes: sizeBytes,
        protectedSubmissionId: activePlaybackSubmissionId ?? submissionId,
      );

      final destFile = File(finalPath);
      if (await destFile.exists()) {
        await destFile.delete();
      }
      await partFile.rename(finalPath);

      final now = DateTime.now().toUtc();
      await _dao.save(
        ownerCloudUserId,
        AudioCacheEntry(
          submissionId: submissionId,
          ownerCloudUserId: ownerCloudUserId,
          filePath: finalPath,
          sizeBytes: sizeBytes,
          lastAccessedAt: now,
          createdAt: now,
        ),
      );
      onProgress?.call(1.0);
      return finalPath;
    } catch (e) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      if (e is AppError) rethrow;
      if (e is SocketException) {
        throw const AppError.network(
          message: 'التسجيل غير محفوظ محلياً ويتطلب اتصالاً بالإنترنت لتحميله.',
        );
      }
      throw const AppError.audio(
        message: 'تعذر حفظ التسجيل الصوتي محلياً. حاول مرة أخرى.',
      );
    }
  }

  @override
  Future<void> promoteLocalFile({
    required String ownerCloudUserId,
    required String submissionId,
    required String sourceFilePath,
    String? activePlaybackSubmissionId,
  }) async {
    final source = File(sourceFilePath);
    if (!await source.exists()) return;
    final sizeBytes = await source.length();

    final dir = await _cacheDirResolver();
    final ownerDir = Directory(p.join(dir.path, ownerCloudUserId));
    await ownerDir.create(recursive: true);
    final destPath = p.join(ownerDir.path, '$submissionId.m4a');

    await _evictIfNeeded(
      ownerCloudUserId: ownerCloudUserId,
      incomingBytes: sizeBytes,
      protectedSubmissionId: activePlaybackSubmissionId ?? submissionId,
    );

    final dest = File(destPath);
    if (await dest.exists()) {
      await dest.delete();
    }
    await source.copy(destPath);

    final now = DateTime.now().toUtc();
    await _dao.save(
      ownerCloudUserId,
      AudioCacheEntry(
        submissionId: submissionId,
        ownerCloudUserId: ownerCloudUserId,
        filePath: destPath,
        sizeBytes: sizeBytes,
        lastAccessedAt: now,
        createdAt: now,
      ),
    );
  }

  Future<void> _evictIfNeeded({
    required String ownerCloudUserId,
    required int incomingBytes,
    String? protectedSubmissionId,
  }) async {
    // listForOwner returns entries ordered oldest lastAccessedAt first.
    final entries = await _dao.listForOwner(ownerCloudUserId);
    var total = entries.fold<int>(0, (sum, e) => sum + e.sizeBytes);

    for (final entry in entries) {
      if (total + incomingBytes <= maxCacheBytes) break;
      if (entry.submissionId == protectedSubmissionId) continue;

      final file = File(entry.filePath);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      await _dao.deleteById(ownerCloudUserId, entry.submissionId);
      total -= entry.sizeBytes;
    }
  }

  @override
  Future<void> removeEntry({
    required String ownerCloudUserId,
    required String submissionId,
  }) async {
    final entry = await _dao.getById(ownerCloudUserId, submissionId);
    if (entry != null) {
      final f = File(entry.filePath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
      await _dao.deleteById(ownerCloudUserId, submissionId);
    }
  }

  @override
  Future<void> clearForOwner(String ownerCloudUserId) async {
    final entries = await _dao.listForOwner(ownerCloudUserId);
    for (final entry in entries) {
      final f = File(entry.filePath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    await _dao.clearForOwner(ownerCloudUserId);
  }

  @override
  Future<int> totalBytesForOwner(String ownerCloudUserId) async {
    final entries = await _dao.listForOwner(ownerCloudUserId);
    return entries.fold<int>(0, (sum, e) => sum + e.sizeBytes);
  }
}
