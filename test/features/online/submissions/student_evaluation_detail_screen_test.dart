import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/repositories/online/audio_cache_repository.dart';
import 'package:quran_mobile/domain/repositories/online/audio_player_gateway.dart';
import 'package:quran_mobile/domain/repositories/online/evaluation_repository.dart';
import 'package:quran_mobile/domain/repositories/online/submission_repository.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_evaluation_detail_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class FakePlayerGateway implements AudioPlayerGateway {
  final sought = <Duration>[];
  final loadedPaths = <String>[];
  bool stopped = false;
  int playCalls = 0;

  @override
  Future<void> dispose() async {}

  @override
  Future<Duration?> loadFile(String localFilePath) async {
    loadedPaths.add(localFilePath);
    return const Duration(seconds: 30);
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async => playCalls++;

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

class FakeAudioCacheRepo implements AudioCacheRepository {
  final requestedKeys = <String>[];

  @override
  Future<String> getOrDownloadAudio({
    required String ownerCloudUserId,
    required String submissionId,
    String? activePlaybackSubmissionId,
    void Function(double progress)? onProgress,
  }) async {
    requestedKeys.add(submissionId);
    return '/tmp/$submissionId.m4a';
  }

  @override
  Future<void> clearForOwner(String ownerCloudUserId) async {}
  @override
  Future<String?> getCachedPath({
    required String ownerCloudUserId,
    required String submissionId,
  }) async =>
      null;
  @override
  Future<void> promoteLocalFile({
    required String ownerCloudUserId,
    required String submissionId,
    required String sourceFilePath,
    String? activePlaybackSubmissionId,
  }) async {}
  @override
  Future<void> removeEntry({
    required String ownerCloudUserId,
    required String submissionId,
  }) async {}
  @override
  Future<int> totalBytesForOwner(String ownerCloudUserId) async => 0;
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
        maxPerDay: 4,
        usedLast30Days: 0,
        maxPer30Days: 125,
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

  testWidgets(
      'student plays teacher voice feedback using versioned cache key and switches back on timestamp note tap',
      (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-both',
      clientSubmissionId: 'c-both',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion,
      status: SubmissionStatus.evaluated,
      audioStoragePath: 's-1/both.m4a',
      audioSizeBytes: 1024,
      audioDurationSec: 45,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 10)),
      submittedAt: now,
    );
    final eval = RecitationEvaluation(
      id: 'eval-fb-2',
      submissionId: 'sub-both',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'اجتاز',
      editVersion: 2,
      feedbackAudioStatus: FeedbackAudioStatus.available,
      feedbackAudioDurationSec: 32,
      feedbackAudioSizeBytes: 50000,
      feedbackAudioExpiresAt: now.add(const Duration(days: 10)),
      timestampNotes: const [
        TimestampNote(
          id: 'tn-1',
          evaluationId: 'eval-fb-2',
          timestampMs: 15000,
          category: 'تجويد',
          noteText: 'انتبه للغنة',
        ),
      ],
      publishedAt: now,
    );

    final player = FakePlayerGateway();
    final cache = FakeAudioCacheRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(FakeEvalRepo(eval)),
          audioCacheRepositoryProvider.overrideWithValue(cache),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-both'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Submission audio loaded first
    expect(cache.requestedKeys, ['sub-both']);
    expect(player.loadedPaths.last, '/tmp/sub-both.m4a');

    // Tap play on teacher voice feedback card -> downloads with versioned cache key (RF-2) and switches source
    await tester.tap(find.byIcon(Icons.play_circle).last);
    await tester.pumpAndSettle();

    expect(cache.requestedKeys, ['sub-both', 'feedback_eval-fb-2_v2']);
    expect(player.stopped, isTrue);
    expect(player.loadedPaths.last, '/tmp/feedback_eval-fb-2_v2.m4a');
    expect(player.playCalls, 1);

    // Tap timestamp note -> switches back to submission audio and seeks to 15s (AC-4 mutual exclusion)
    final noteChip = find.text('00:15');
    await tester.scrollUntilVisible(
      noteChip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(noteChip);
    await tester.pumpAndSettle();

    expect(player.loadedPaths.last, '/tmp/sub-both.m4a');
    expect(player.sought, [const Duration(seconds: 15)]);
  });

  testWidgets('AC-7: live_call evaluation shows live badge, hides audio player/expiry/feedback, and renders notes without timestamps', (tester) async {
    final now = DateTime.now().toUtc();
    const livePortion = QuranPortion(
      recitationType: RecitationType.revision,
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
      portionLabelAr: 'سورة الإخلاص',
    );
    final sub = RecitationSubmission(
      id: 'sub-live-view',
      clientSubmissionId: 'cid-live-view',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      submissionMode: SubmissionMode.liveCall,
      portion: livePortion,
      status: SubmissionStatus.evaluated,
      audioStatus: AudioStatus.none,
      submittedAt: now,
      evaluatedAt: now,
      publishedOutcome: 'اجتاز',
    );
    final eval = RecitationEvaluation(
      id: 'eval-live-view',
      submissionId: 'sub-live-view',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'اجتاز',
      memorizationScore: 9.0,
      tajweedScore: 9.0,
      fluencyScore: 9.0,
      accuracyScore: 9.0,
      finalScore: 9.0,
      generalNotes: 'تقييم مكالمة ناجح',
      editVersion: 1,
      feedbackAudioStatus: FeedbackAudioStatus.none,
      timestampNotes: const [
        TimestampNote(
          id: 'live-note-1',
          evaluationId: 'eval-live-view',
          timestampMs: null,
          surahId: 112,
          ayahNumber: 3,
          category: 'تجويد',
          noteText: 'انتبه لقلقلة الدال',
        ),
      ],
      publishedAt: now,
    );

    final player = FakePlayerGateway();
    final cache = FakeAudioCacheRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(FakeEvalRepo(eval)),
          audioCacheRepositoryProvider.overrideWithValue(cache),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-live-view'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مكالمة / لايف'), findsOneWidget);
    expect(find.textContaining('انتهت صلاحية التسجيل الصوتي'), findsNothing);
    expect(find.byIcon(Icons.play_circle), findsNothing);
    expect(find.byIcon(Icons.download_outlined), findsNothing);
    expect(find.text('ملاحظة صوتية من المعلم'), findsNothing);
    expect(cache.requestedKeys, isEmpty);

    await tester.scrollUntilVisible(
      find.text('انتبه لقلقلة الدال'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ملاحظات المعلم'), findsOneWidget);
    expect(find.text('انتبه لقلقلة الدال'), findsOneWidget);
    expect(find.text('تجويد'), findsOneWidget);
  });
}
