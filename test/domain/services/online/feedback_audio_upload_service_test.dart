import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/remote/supabase_error_mapper.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/repositories/online/evaluation_repository.dart';
import 'package:quran_mobile/domain/services/online/feedback_audio_upload_service.dart';
import 'package:quran_mobile/domain/services/online/submission_upload_orchestrator.dart';

class _FakeEvaluationRepo implements EvaluationRepository {
  FeedbackUploadInitiationResult initResult =
      const FeedbackUploadInitiationResult(
    alreadyVerified: false,
    signedUploadUrl: 'https://storage.test/upload/feedback.m4a',
    storagePath: 'feedback/t1/s1/f1.m4a',
  );
  int initiateCalls = 0;
  int finalizeCalls = 0;
  String? lastFinalizedId;

  @override
  Future<FeedbackUploadInitiationResult> initiateFeedbackUpload({
    required String submissionId,
    required String clientFeedbackId,
    required int expectedSizeBytes,
    required int durationSec,
  }) async {
    initiateCalls++;
    return initResult;
  }

  @override
  Future<void> finalizeFeedbackUpload({required String clientFeedbackId}) async {
    finalizeCalls++;
    lastFinalizedId = clientFeedbackId;
  }

  @override
  Future<String> getFeedbackAudioUrl(String evaluationId) async =>
      'https://storage.test/signed/$evaluationId';

  @override
  Future<void> startSubmissionReview(String submissionId) async {}

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(
    String submissionId,
  ) async =>
      null;

  @override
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
  }) =>
      throw UnimplementedError();

  @override
  Future<LiveEvaluationPublishResult> publishLiveEvaluation({
    required String clientSubmissionId,
    required String studentId,
    required QuranPortion portion,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> notes,
  }) =>
      throw UnimplementedError();

  @override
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
  }) =>
      throw UnimplementedError();

  @override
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
  }) =>
      throw UnimplementedError();
}

class _FakeUploader implements AudioTransferGateway {
  int directCalls = 0;
  String? lastUrl;

  @override
  Future<void> uploadDirect({
    required String signedUploadUrl,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    directCalls++;
    lastUrl = signedUploadUrl;
    onProgress?.call(0.5);
    onProgress?.call(1.0);
  }

  @override
  Future<void> uploadTus({
    required String tusEndpointUrl,
    required String storagePath,
    required String signedToken,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    String? existingUploadUrl,
    Future<void> Function(String? uploadUrl)? onUploadUrlChanged,
    void Function(double progress)? onProgress,
  }) =>
      throw UnimplementedError();
}

void main() {
  group('FeedbackAudioUploadService', () {
    test('uploads via Direct PUT and finalizes on happy path', () async {
      final repo = _FakeEvaluationRepo();
      final uploader = _FakeUploader();
      final service = FeedbackAudioUploadService(
        evaluationRepo: repo,
        uploader: uploader,
      );

      final progress = <double>[];
      final id = await service.uploadFeedbackAudio(
        submissionId: 'sub-1',
        localFilePath: '/tmp/fb.m4a',
        sizeBytes: 120000,
        durationSec: 25,
        clientFeedbackId: 'fb-uuid-1',
        onProgress: progress.add,
      );

      expect(id, 'fb-uuid-1');
      expect(repo.initiateCalls, 1);
      expect(uploader.directCalls, 1);
      expect(repo.finalizeCalls, 1);
      expect(repo.lastFinalizedId, 'fb-uuid-1');
      expect(progress, [0.5, 1.0]);
    });

    test('skips upload and finalize when alreadyVerified is true', () async {
      final repo = _FakeEvaluationRepo()
        ..initResult = const FeedbackUploadInitiationResult(
          alreadyVerified: true,
          storagePath: 'feedback/t1/s1/f1.m4a',
          objectPresent: true,
        );
      final uploader = _FakeUploader();
      final service = FeedbackAudioUploadService(
        evaluationRepo: repo,
        uploader: uploader,
      );

      final id = await service.uploadFeedbackAudio(
        submissionId: 'sub-1',
        localFilePath: '/tmp/fb.m4a',
        sizeBytes: 50000,
        durationSec: 10,
        clientFeedbackId: 'fb-uuid-2',
      );

      expect(id, 'fb-uuid-2');
      expect(uploader.directCalls, 0);
      expect(repo.finalizeCalls, 0);
    });

    test('rejects audio larger than 5 MB before hitting network', () async {
      final repo = _FakeEvaluationRepo();
      final uploader = _FakeUploader();
      final service = FeedbackAudioUploadService(
        evaluationRepo: repo,
        uploader: uploader,
      );

      await expectLater(
        () => service.uploadFeedbackAudio(
          submissionId: 'sub-1',
          localFilePath: '/tmp/big.m4a',
          sizeBytes: FeedbackAudioUploadService.maxSizeBytes + 1,
          durationSec: 30,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(repo.initiateCalls, 0);
    });

    test('rejects audio shorter than 2s or longer than 300s', () async {
      final repo = _FakeEvaluationRepo();
      final uploader = _FakeUploader();
      final service = FeedbackAudioUploadService(
        evaluationRepo: repo,
        uploader: uploader,
      );

      await expectLater(
        () => service.uploadFeedbackAudio(
          submissionId: 'sub-1',
          localFilePath: '/tmp/short.m4a',
          sizeBytes: 1000,
          durationSec: 1,
        ),
        throwsA(isA<ValidationError>()),
      );
      await expectLater(
        () => service.uploadFeedbackAudio(
          submissionId: 'sub-1',
          localFilePath: '/tmp/long.m4a',
          sizeBytes: 1000,
          durationSec: 301,
        ),
        throwsA(isA<ValidationError>()),
      );
      expect(repo.initiateCalls, 0);
    });

    test('cache key helpers version by editVersion, round-trip cleanly, and ignore submission keys', () {
      final v1 = FeedbackAudioUploadService.cacheKeyForEvaluation('eval-123');
      final v2 = FeedbackAudioUploadService.cacheKeyForEvaluation(
        'eval-123',
        editVersion: 2,
      );
      expect(v1, 'feedback_eval-123_v1');
      expect(v2, 'feedback_eval-123_v2');
      expect(v1, isNot(v2));
      expect(
        FeedbackAudioUploadService.evaluationIdFromCacheKey(v1),
        'eval-123',
      );
      expect(
        FeedbackAudioUploadService.evaluationIdFromCacheKey(v2),
        'eval-123',
      );
      // Backwards compatibility with unversioned legacy key
      expect(
        FeedbackAudioUploadService.evaluationIdFromCacheKey('feedback_eval-123'),
        'eval-123',
      );
      expect(
        FeedbackAudioUploadService.evaluationIdFromCacheKey('sub-123'),
        isNull,
      );
    });
  });

  group('RecitationEvaluation feedback audio helpers', () {
    RecitationEvaluation makeEval({
      FeedbackAudioStatus status = FeedbackAudioStatus.none,
      DateTime? expiresAt,
    }) =>
        RecitationEvaluation(
          id: 'e1',
          submissionId: 's1',
          teacherId: 't1',
          studentId: 'st1',
          status: EvaluationStatus.published,
          recitationOutcome: 'اجتاز',
          feedbackAudioStatus: status,
          feedbackAudioDurationSec: status == FeedbackAudioStatus.none ? null : 42,
          feedbackAudioSizeBytes: status == FeedbackAudioStatus.none ? null : 64000,
          feedbackAudioExpiresAt: expiresAt,
        );

    test('none status reports no feedback audio', () {
      final e = makeEval();
      expect(e.hasFeedbackAudio, isFalse);
      expect(e.isFeedbackAudioAvailable, isFalse);
      expect(e.isFeedbackAudioExpired, isFalse);
    });

    test('available status with future expiry is playable', () {
      final e = makeEval(
        status: FeedbackAudioStatus.available,
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      );
      expect(e.hasFeedbackAudio, isTrue);
      expect(e.isFeedbackAudioAvailable, isTrue);
      expect(e.isFeedbackAudioExpired, isFalse);
    });

    test('available status past expiry is treated as expired', () {
      final e = makeEval(
        status: FeedbackAudioStatus.available,
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
      expect(e.hasFeedbackAudio, isTrue);
      expect(e.isFeedbackAudioAvailable, isFalse);
      expect(e.isFeedbackAudioExpired, isTrue);
    });
  });

  group('SupabaseErrorMapper feedback audio errors', () {
    test('maps INVALID_FEEDBACK_AUDIO to ValidationError', () {
      final err = SupabaseErrorMapper.mapCode('INVALID_FEEDBACK_AUDIO');
      expect(err, isA<ValidationError>());
      expect(err.message, contains('الملاحظة الصوتية'));
    });
  });
}
