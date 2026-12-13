import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/audio_cache_entries_table.dart';

part 'audio_cache_dao.g.dart';

@DriftAccessor(tables: [AudioCacheEntries])
class AudioCacheDao extends DatabaseAccessor<AppDatabase>
    with _$AudioCacheDaoMixin {
  AudioCacheDao(super.db);

  Future<List<AudioCacheEntry>> listForOwner(String owner) =>
      (select(audioCacheEntries)
            ..where((t) => t.ownerCloudUserId.equals(owner))
            ..orderBy([
              (t) => OrderingTerm.asc(t.lastAccessedAt),
              (t) => OrderingTerm.asc(t.submissionId)
            ]))
          .get();

  Future<AudioCacheEntry?> getById(String owner, String id) =>
      (select(audioCacheEntries)
            ..where((t) =>
                t.ownerCloudUserId.equals(owner) & t.submissionId.equals(id)))
          .getSingleOrNull();

  // Check both the incoming row and the stored owner in the same upsert.
  Future<bool> save(String owner, AudioCacheEntry row) async {
    if (owner.trim().isEmpty || row.ownerCloudUserId != owner) return false;
    final written = await into(audioCacheEntries).insertReturningOrNull(
      row,
      onConflict: DoUpdate(
        (_) => row.toCompanion(false),
        where: (old) => old.ownerCloudUserId.equals(owner),
      ),
    );
    return written != null;
  }

  Future<int> deleteById(String owner, String id) => (delete(audioCacheEntries)
        ..where((t) =>
            t.ownerCloudUserId.equals(owner) & t.submissionId.equals(id)))
      .go();

  Future<int> clearForOwner(String owner) => (delete(audioCacheEntries)
        ..where((t) => t.ownerCloudUserId.equals(owner)))
      .go();
}
