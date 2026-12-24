import '../../entities/online/quran_portion.dart';
import '../../entities/online/quota_status.dart';
import '../../entities/online/recitation_submission.dart';

class UploadInitiationResult {
  const UploadInitiationResult({
    required this.alreadyFinalized,
    this.submissionId,
    this.uploadMode,
    this.signedUploadUrl,
    this.storagePath,
    this.token,
    this.objectPresent = false,
  });

  final bool alreadyFinalized;
  final String? submissionId;
  final String? uploadMode;
  final String? signedUploadUrl;
  final String? storagePath;
  final String? token;
  final bool objectPresent;
}

abstract interface class SubmissionRepository {
  Future<UploadInitiationResult> initiateUpload({
    required String clientSubmissionId,
    required String teacherId,
    required String linkId,
    required QuranPortion portion,
    required int expectedSizeBytes,
    required int durationSec,
    String? assignmentId,
    String? parentSubmissionId,
    String? studentNotes,
  });

  Future<String> finalizeSubmission({
    required String clientSubmissionId,
  });

  Future<String> getSignedAudioUrl(String submissionId);

  Future<void> withdrawSubmission(String submissionId);

  Future<RecitationSubmission?> getSubmissionById(String submissionId);

  Future<List<RecitationSubmission>> listStudentSubmissions({
    SubmissionStatus? status,
    int offset = 0,
    int limit = 20,
  });

  Future<List<RecitationSubmission>> listTeacherInbox({
    SubmissionStatus? status,
    String? studentId,
    RecitationType? recitationType,
    int offset = 0,
    int limit = 20,
  });

  Future<QuotaStatus> fetchStudentQuotaStatus();
}
