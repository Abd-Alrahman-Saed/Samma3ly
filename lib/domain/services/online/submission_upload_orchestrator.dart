import '../../../core/errors/app_error.dart';
import '../../entities/online/recitation_draft.dart';
import '../../repositories/online/audio_cache_repository.dart';
import '../../repositories/online/recitation_draft_repository.dart';
import '../../repositories/online/submission_repository.dart';

class UploadCancelledException implements Exception {
  const UploadCancelledException();
}

class UploadCancelToken {
  bool _cancelled = false;
  final _callbacks = <void Function()>[];

  bool get isCancelled => _cancelled;

  void onCancel(void Function() cb) {
    if (_cancelled) {
      cb();
    } else {
      _callbacks.add(cb);
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final cb in _callbacks) {
      try {
        cb();
      } catch (_) {}
    }
    _callbacks.clear();
  }
}

/// Pure-Dart abstraction for binary upload transport (`NFR-023`).
abstract interface class AudioTransferGateway {
  Future<void> uploadDirect({
    required String signedUploadUrl,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    void Function(double progress)? onProgress,
  });

  Future<void> uploadTus({
    required String tusEndpointUrl,
    required String storagePath,
    required String signedToken,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    String? existingUploadUrl,
    Future<void> Function(String? uploadUrl)? onUploadUrlChanged,
    void Function(double progress)? onProgress,
  });
}

/// Two-phase atomic upload state machine (`ADR-007`, `Amendment 001`):
/// `draft_local → uploading → submitted | upload_failed | draft_local (on cancel)`.
class SubmissionUploadOrchestrator {
  SubmissionUploadOrchestrator({
    required SubmissionRepository submissionRepo,
    required RecitationDraftRepository draftRepo,
    required AudioTransferGateway uploader,
    required AudioCacheRepository audioCacheRepo,
    Future<String?> Function(String ownerId, String clientSubmissionId)?
        getTusUrl,
    Future<void> Function(
            String ownerId, String clientSubmissionId, String? url)?
        saveTusUrl,
  })  : _submissionRepo = submissionRepo,
        _draftRepo = draftRepo,
        _uploader = uploader,
        _audioCacheRepo = audioCacheRepo,
        _getTusUrl = getTusUrl,
        _saveTusUrl = saveTusUrl;

  final SubmissionRepository _submissionRepo;
  final RecitationDraftRepository _draftRepo;
  final AudioTransferGateway _uploader;
  final AudioCacheRepository _audioCacheRepo;
  final Future<String?> Function(String ownerId, String clientSubmissionId)?
      _getTusUrl;
  final Future<void> Function(
      String ownerId, String clientSubmissionId, String? url)? _saveTusUrl;

  Future<String> submitDraft({
    required RecitationDraft draft,
    required String teacherId,
    required String linkId,
    UploadCancelToken? cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    final token = cancelToken ?? UploadCancelToken();

    await _draftRepo.updateSyncStatus(
      clientSubmissionId: draft.clientSubmissionId,
      ownerCloudUserId: draft.ownerCloudUserId,
      syncStatus: DraftSyncStatus.uploading,
    );

    try {
      if (token.isCancelled) throw const UploadCancelledException();
      onProgress?.call(0.05);

      UploadInitiationResult init;
      try {
        init = await _submissionRepo.initiateUpload(
          clientSubmissionId: draft.clientSubmissionId,
          teacherId: teacherId,
          linkId: linkId,
          portion: draft.portion,
          expectedSizeBytes: draft.audioSizeBytes,
          durationSec: draft.audioDurationSec,
          assignmentId: draft.assignmentId,
          parentSubmissionId: draft.parentSubmissionId,
          studentNotes: draft.studentNotes,
        );
      } on ConflictError catch (e) {
        if (!e.message.contains('INTENT_CONFLICT')) rethrow;
        // Amendment 001: retry finalize once to finish interrupted quarantine deletion,
        // then re-initiate to obtain a fresh generation storage_path.
        try {
          await _submissionRepo.finalizeSubmission(
            clientSubmissionId: draft.clientSubmissionId,
          );
        } on ValidationError {
          // Expected 422 INVALID_AUDIO_FORMAT after quarantine cleanup completes.
        }
        init = await _submissionRepo.initiateUpload(
          clientSubmissionId: draft.clientSubmissionId,
          teacherId: teacherId,
          linkId: linkId,
          portion: draft.portion,
          expectedSizeBytes: draft.audioSizeBytes,
          durationSec: draft.audioDurationSec,
          assignmentId: draft.assignmentId,
          parentSubmissionId: draft.parentSubmissionId,
          studentNotes: draft.studentNotes,
        );
      }

      if (token.isCancelled) throw const UploadCancelledException();

      String submissionId;
      if (init.alreadyFinalized && init.submissionId != null) {
        submissionId = init.submissionId!;
        onProgress?.call(1.0);
      } else {
        // Per Amendment 001: if object_present is true, finalize before attempting another transfer.
        if (!init.objectPresent) {
          if (init.uploadMode == 'tus') {
            final existingUrl = await _getTusUrl?.call(
              draft.ownerCloudUserId,
              draft.clientSubmissionId,
            );
            await _uploader.uploadTus(
              tusEndpointUrl: init.signedUploadUrl!,
              storagePath: init.storagePath!,
              signedToken: init.token!,
              localFilePath: draft.localAudioPath,
              cancelToken: token,
              existingUploadUrl: existingUrl,
              onUploadUrlChanged: (url) async {
                await _saveTusUrl?.call(
                  draft.ownerCloudUserId,
                  draft.clientSubmissionId,
                  url,
                );
              },
              onProgress: (p) => onProgress?.call(0.1 + p * 0.8),
            );
          } else {
            await _uploader.uploadDirect(
              signedUploadUrl: init.signedUploadUrl!,
              localFilePath: draft.localAudioPath,
              cancelToken: token,
              onProgress: (p) => onProgress?.call(0.1 + p * 0.8),
            );
          }
        }

        if (token.isCancelled) throw const UploadCancelledException();
        onProgress?.call(0.95);
        submissionId = await _submissionRepo.finalizeSubmission(
          clientSubmissionId: draft.clientSubmissionId,
        );
        onProgress?.call(1.0);
      }

      // Best-effort promotion into LRU cache for 0-egress self-replay (never fail finalized submission).
      try {
        await _audioCacheRepo.promoteLocalFile(
          ownerCloudUserId: draft.ownerCloudUserId,
          submissionId: submissionId,
          sourceFilePath: draft.localAudioPath,
        );
      } catch (_) {}

      await _draftRepo.delete(
        clientSubmissionId: draft.clientSubmissionId,
        ownerCloudUserId: draft.ownerCloudUserId,
      );

      return submissionId;
    } on UploadCancelledException {
      // Revert to draft_local preserving the local .m4a file.
      await _draftRepo.updateSyncStatus(
        clientSubmissionId: draft.clientSubmissionId,
        ownerCloudUserId: draft.ownerCloudUserId,
        syncStatus: DraftSyncStatus.draftLocal,
      );
      rethrow;
    } catch (e) {
      final errMsg = e is AppError ? e.message : 'تعذر إرسال التسميع. حاول مجدداً.';
      await _draftRepo.updateSyncStatus(
        clientSubmissionId: draft.clientSubmissionId,
        ownerCloudUserId: draft.ownerCloudUserId,
        syncStatus: DraftSyncStatus.uploadFailed,
        lastError: errMsg,
      );
      rethrow;
    }
  }
}
