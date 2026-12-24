import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/repositories/online/audio_player_gateway.dart';
import 'package:quran_mobile/domain/repositories/online/evaluation_repository.dart';
import 'package:quran_mobile/domain/repositories/online/submission_repository.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_evaluation_detail_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class FakePlayerGateway implements AudioPlayerGateway {
  final sought = <Duration>[];
  bool stopped = false;

  @override
  Future<void> dispose() async {}

  @override
  Future<Duration?> loadFile(String localFilePath) async =>
      const Duration(seconds: 30);

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> seek(Duration position) async => sought.add(position);

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> stop() async => stopped = true;

  @override
  Stream<AudioPlaybackState> watchState() =>
      Stream.value(const AudioPlaybackState());
}

class FakeSingleSubmissionRepo implements SubmissionRepository {
  FakeSingleSubmissionRepo(this.submission);
  final RecitationSubmission submission;

  @override
  Future<RecitationSubmission?> getSubmissionById(String submissionId) async =>
      submission;

  @override
  Future<QuotaStatus> fetchStudentQuotaStatus() async => const QuotaStatus(
        usedToday: 0,
        maxPerDay: 3,
        usedLast30Days: 0,
        maxPer30Days: 25,
        pendingCount: 0,
        maxPending: 5,
      );

  @override
  Future<String> finalizeSubmission({required String clientSubmissionId}) async => '';

  @override
  Future<String> getSignedAudioUrl(String submissionId) async => '';

  @override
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
  }) async =>
      const UploadInitiationResult(alreadyFinalized: false);

  @override
  Future<List<RecitationSubmission>> listStudentSubmissions({
    SubmissionStatus? status,
    int offset = 0,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<List<RecitationSubmission>> listTeacherInbox({
    SubmissionStatus? status,
    String? studentId,
    RecitationType? recitationType,
    int offset = 0,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<void> withdrawSubmission(String submissionId) async {}
}

class FakeEvalRepo implements EvaluationRepository {
  FakeEvalRepo(this.eval);
  final RecitationEvaluation? eval;

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(
    String submissionId,
  ) async =>
      eval;

  @override
  Future<FeedbackUploadInitiationResult> initiateFeedbackUpload({
    required String submissionId,
    required String clientFeedbackId,
    required int expectedSizeBytes,
    required int durationSec,
  }) async =>
      const FeedbackUploadInitiationResult(alreadyVerified: true);

  @override
  Future<void> finalizeFeedbackUpload({required String clientFeedbackId}) async {}

  @override
  Future<String> getFeedbackAudioUrl(String evaluationId) async =>
      'https://example.test/feedback/$evaluationId.m4a';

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
  }) async =>
      eval!;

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
  }) async =>
      eval!;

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
  }) async =>
      eval!;

  @override
  Future<void> startSubmissionReview(String submissionId) async {}
}

void main() {
  const samplePortion = QuranPortion(
    recitationType: RecitationType.newMemorization,
    selectionMode: SelectionMode.fullSurah,
    segments: [
      QuranSegment(
        segmentOrder: 1,
        surahId: 112,
        fromAyah: 1,
        toAyah: 4,
        isFullSurah: true,
      ),
    ],
    portionLabelAr: 'الإخلاص (كاملة)',
  );

  testWidgets('TS-026: expired audio preserves published edited text, shows تم التعديل and retake CTA', (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-exp',
      clientSubmissionId: 'c-exp',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion,
      status: SubmissionStatus.evaluated,
      publishedOutcome: 'يُعاد',
      audioStoragePath: 's-1/exp.m4a',
      audioSizeBytes: 512,
      audioDurationSec: 30,
      audioStatus: AudioStatus.expired,
      audioExpiresAt: now.subtract(const Duration(days: 1)),
      submittedAt: now.subtract(const Duration(days: 15)),
    );
    const eval = RecitationEvaluation(
      id: 'eval-1',
      submissionId: 'sub-exp',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'يُعاد',
      generalNotes: 'راجع أحكام الغنة',
      editVersion: 2,
      timestampNotes: [
        TimestampNote(
          id: 'n-1',
          evaluationId: 'eval-1',
          timestampMs: 12000,
          category: 'تجويد',
          noteText: 'مد متصل ناقص',
        ),
      ],
    );

    final player = FakePlayerGateway();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(FakeEvalRepo(eval)),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-exp'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('انتهت صلاحية التسجيل الصوتي'), findsOneWidget);
    expect(find.text('تم التعديل'), findsOneWidget);
    expect(find.text('راجع أحكام الغنة'), findsOneWidget);
    expect(find.text('مد متصل ناقص'), findsOneWidget);
    expect(find.text('إعادة التسميع'), findsOneWidget);
  });

  testWidgets('TS-026: unpublished draft evaluation is never shown to student', (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-draft',
      clientSubmissionId: 'c-draft',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion,
      status: SubmissionStatus.inReview,
      audioStoragePath: 's-1/d.m4a',
      audioSizeBytes: 512,
      audioDurationSec: 30,
      audioStatus: AudioStatus.expired,
      audioExpiresAt: now.subtract(const Duration(days: 1)),
      submittedAt: now,
    );
    const draftEval = RecitationEvaluation(
      id: 'eval-draft',
      submissionId: 'sub-draft',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.draft,
      generalNotes: 'SECRET DRAFT NOTE',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(FakeEvalRepo(draftEval)),
          audioPlayerGatewayProvider.overrideWithValue(FakePlayerGateway()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-draft'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECRET DRAFT NOTE'), findsNothing);
    expect(find.text('التسميع بانتظار تقييم المعلم.'), findsOneWidget);
  });

  testWidgets(
      'displays teacher voice feedback player card when available and expired notice when expired',
      (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-fb',
      clientSubmissionId: 'c-fb',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion,
      status: SubmissionStatus.evaluated,
      audioStoragePath: 's-1/fb.m4a',
      audioSizeBytes: 1024,
      audioDurationSec: 45,
      audioStatus: AudioStatus.expired,
      audioExpiresAt: now.subtract(const Duration(days: 1)),
      submittedAt: now,
    );
    final evalWithFeedback = RecitationEvaluation(
      id: 'eval-fb-1',
      submissionId: 'sub-fb',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'اجتاز',
      finalScore: 9.0,
      feedbackAudioStatus: FeedbackAudioStatus.available,
      feedbackAudioDurationSec: 48,
      feedbackAudioSizeBytes: 64000,
      feedbackAudioExpiresAt: now.add(const Duration(days: 10)),
      publishedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider
              .overrideWithValue(FakeEvalRepo(evalWithFeedback)),
          audioPlayerGatewayProvider.overrideWithValue(FakePlayerGateway()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-fb'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة صوتية من المعلم'), findsOneWidget);
    expect(find.text('00:48'), findsOneWidget);

    // Expired teacher voice feedback renders warm notice instead of player
    final expiredEval = evalWithFeedback.copyWith(
      feedbackAudioStatus: FeedbackAudioStatus.expired,
      feedbackAudioExpiresAt: now.subtract(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider
              .overrideWithValue(FakeEvalRepo(expiredEval)),
          audioPlayerGatewayProvider.overrideWithValue(FakePlayerGateway()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(
              key: ValueKey('expired-fb'),
              submissionId: 'sub-fb',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('انتهت صلاحية ملاحظة المعلم الصوتية.'), findsOneWidget);
  });
}
