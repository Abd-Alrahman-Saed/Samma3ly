import 'package:uuid/uuid.dart';
import '../../../core/errors/app_error.dart';
import '../../repositories/online/evaluation_repository.dart';
import 'submission_upload_orchestrator.dart';

/// Orchestrates 2-phase verified upload of a teacher's optional voice feedback
/// note (AAC-LC M4A, 2s–300s, ≤ 5 MB) before attaching it to an evaluation.
class FeedbackAudioUploadService {
  FeedbackAudioUploadService({
    required EvaluationRepository evaluationRepo,
    required AudioTransferGateway uploader,
    Uuid? uuid,
  })  : _evaluationRepo = evaluationRepo,
        _uploader = uploader,
        _uuid = uuid ?? const Uuid();

  static const int maxSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const int minDurationSec = 2;
  static const int maxDurationSec = 300; // 5 minutes

  /// Cache key prefix used in `AudioCacheRepository` so teacher voice feedback
  /// never collides with the student's submission audio key, and versions by
  /// [editVersion] so replacing feedback audio on edit invalidates stale cache.
  static String cacheKeyForEvaluation(
    String evaluationId, {
    int editVersion = 1,
  }) =>
      'feedback_${evaluationId}_v$editVersion';

  static String? evaluationIdFromCacheKey(String cacheKey) {
    if (!cacheKey.startsWith('feedback_')) return null;
    final rest = cacheKey.substring('feedback_'.length);
    final versionSep = rest.lastIndexOf('_v');
    if (versionSep > 0) {
      return rest.substring(0, versionSep);
    }
    return rest;
  }

  final EvaluationRepository _evaluationRepo;
  final AudioTransferGateway _uploader;
  final Uuid _uuid;

  Future<String> uploadFeedbackAudio({
    required String submissionId,
    required String localFilePath,
    required int sizeBytes,
    required int durationSec,
    String? clientFeedbackId,
    UploadCancelToken? cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    if (sizeBytes < 1 || sizeBytes > maxSizeBytes) {
      throw const AppError.validation(
        message: 'حجم الملاحظة الصوتية يجب ألا يتجاوز 5 ميجابايت.',
      );
    }
    if (durationSec < minDurationSec || durationSec > maxDurationSec) {
      throw const AppError.validation(
        message: 'مدة الملاحظة الصوتية يجب أن تكون بين ثانيتين و5 دقائق.',
      );
    }

    final feedbackId = clientFeedbackId ?? _uuid.v4();
    final token = cancelToken ?? UploadCancelToken();

    final init = await _evaluationRepo.initiateFeedbackUpload(
      submissionId: submissionId,
      clientFeedbackId: feedbackId,
      expectedSizeBytes: sizeBytes,
      durationSec: durationSec,
    );

    if (init.alreadyVerified) {
      onProgress?.call(1.0);
      return feedbackId;
    }

    if (!init.objectPresent) {
      final signedUrl = init.signedUploadUrl;
      if (signedUrl == null || signedUrl.isEmpty) {
        throw const AppError.network(
          message: 'تعذر تجهيز رابط رفع الملاحظة الصوتية.',
        );
      }
      await _uploader.uploadDirect(
        signedUploadUrl: signedUrl,
        localFilePath: localFilePath,
        cancelToken: token,
        onProgress: onProgress,
      );
    } else {
      onProgress?.call(1.0);
    }

    await _evaluationRepo.finalizeFeedbackUpload(
      clientFeedbackId: feedbackId,
    );
    return feedbackId;
  }
}
