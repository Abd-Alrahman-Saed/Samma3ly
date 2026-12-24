import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/online_recitation_drafts_table.dart';

part 'recitation_draft_dao.g.dart';

@DriftAccessor(tables: [OnlineRecitationDrafts])
class RecitationDraftDao extends DatabaseAccessor<AppDatabase>
    with _$RecitationDraftDaoMixin {
  RecitationDraftDao(super.db);

  Future<List<OnlineRecitationDraft>> listForOwner(String owner) =>
      (select(onlineRecitationDrafts)
            ..where((t) => t.ownerCloudUserId.equals(owner))
            ..orderBy([
              (t) => OrderingTerm.desc(t.updatedAt),
              (t) => OrderingTerm.asc(t.clientSubmissionId)
            ]))
          .get();

  Future<OnlineRecitationDraft?> getById(String owner, String id) =>
      (select(onlineRecitationDrafts)
            ..where((t) =>
                t.ownerCloudUserId.equals(owner) &
                t.clientSubmissionId.equals(id)))
          .getSingleOrNull();

  // Check both the incoming row and the stored owner in the same upsert.
  Future<bool> save(String owner, OnlineRecitationDraft row) async {
    if (owner.trim().isEmpty || row.ownerCloudUserId != owner) return false;
    final written = await into(onlineRecitationDrafts).insertReturningOrNull(
      row,
      onConflict: DoUpdate(
        (_) => row.toCompanion(false),
        where: (old) => old.ownerCloudUserId.equals(owner),
      ),
    );
    return written != null;
  }

  Future<int> deleteById(String owner, String id) => (delete(
          onlineRecitationDrafts)
        ..where((t) =>
            t.ownerCloudUserId.equals(owner) & t.clientSubmissionId.equals(id)))
      .go();

  Future<int> clearForOwner(String owner) => (delete(onlineRecitationDrafts)
        ..where((t) => t.ownerCloudUserId.equals(owner)))
      .go();
}
