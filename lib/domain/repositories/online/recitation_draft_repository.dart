import '../../entities/online/recitation_draft.dart';

abstract interface class RecitationDraftRepository {
  Future<List<RecitationDraft>> listForOwner(String ownerCloudUserId);
  Stream<List<RecitationDraft>> watchForOwner(String ownerCloudUserId);
  Future<RecitationDraft?> getById({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  });
  Future<void> save(RecitationDraft draft);
  Future<void> updateSyncStatus({
    required String clientSubmissionId,
    required String ownerCloudUserId,
    required DraftSyncStatus syncStatus,
    String? lastError,
  });
  Future<void> delete({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  });
  Future<void> deleteAllForOwner(String ownerCloudUserId);
}
