import '../../entities/online/recitation_evaluation.dart';
import '../../entities/online/timestamp_note.dart';

class FeedbackUploadInitiationResult {
  const FeedbackUploadInitiationResult({
    required this.alreadyVerified,
    this.signedUploadUrl,
    this.storagePath,
    this.objectPresent = false,
  });

  final bool alreadyVerified;
  final String? signedUploadUrl;
  final String? storagePath;
  final bool objectPresent;
}

abstract interface class EvaluationRepository {
  Future<void> startSubmissionReview(String submissionId);

  Future<RecitationEvaluation?> getEvaluationForSubmission(String submissionId);

  Future<RecitationEvaluation> saveDraftEvaluation({
    required String submissionId,
    required String studentId,
    String? recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    List<TimestampNote>? timestampNotes,
  });

  Future<FeedbackUploadInitiationResult> initiateFeedbackUpload({
    required String submissionId,
    required String clientFeedbackId,
    required int expectedSizeBytes,
    required int durationSec,
  });

  Future<void> finalizeFeedbackUpload({
    required String clientFeedbackId,
  });

  Future<String> getFeedbackAudioUrl(String evaluationId);

  Future<RecitationEvaluation> publishEvaluation({
    required String submissionId,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> timestampNotes,
    String? feedbackIntentId,
  });

  Future<RecitationEvaluation> editPublishedEvaluation({
    required String evaluationId,
    required int expectedVersion,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> timestampNotes,
    String? feedbackIntentId,
    bool removeFeedbackAudio = false,
  });
}
