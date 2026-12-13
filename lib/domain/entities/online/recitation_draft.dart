import 'package:freezed_annotation/freezed_annotation.dart';
import 'quran_portion.dart';

part 'recitation_draft.freezed.dart';
part 'recitation_draft.g.dart';

enum DraftSyncStatus {
  @JsonValue('draft_local')
  draftLocal,
  @JsonValue('uploading')
  uploading,
  @JsonValue('upload_failed')
  uploadFailed,
}

@freezed
abstract class RecitationDraft with _$RecitationDraft {
  const factory RecitationDraft({
    required String clientSubmissionId,
    required String ownerCloudUserId,
    String? linkId,
    String? assignmentId,
    String? parentSubmissionId,
    required QuranPortion portion,
    String? studentNotes,
    required String localAudioPath,
    required int audioDurationSec,
    required int audioSizeBytes,
    @Default(DraftSyncStatus.draftLocal) DraftSyncStatus syncStatus,
    String? lastError,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _RecitationDraft;

  factory RecitationDraft.fromJson(Map<String, dynamic> json) =>
      _$RecitationDraftFromJson(json);
}
