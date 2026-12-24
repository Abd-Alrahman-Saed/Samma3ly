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
import 'package:quran_mobile/features/online/evaluation/screens/teacher_evaluation_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakePlayer implements AudioPlayerGateway {
  @override
  Future<void> dispose() async {}
  @override
  Future<Duration?> loadFile(String localFilePath) async => null;
  @override
  Future<void> pause() async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> stop() async {}
  @override
  Stream<AudioPlaybackState> watchState() =>
      Stream.value(const AudioPlaybackState());
}

class _FakeLiveSubmissionRepo implements SubmissionRepository {
  _FakeLiveSubmissionRepo(this.submission);
  final RecitationSubmission submission;

  @override
  Future<RecitationSubmission?> getSubmissionById(String submissionId) async =>
      submission;

  @override
  Future<QuotaStatus> fetchStudentQuotaStatus() => throw UnimplementedError();
  @override
  Future<String> finalizeSubmission({required String clientSubmissionId}) =>
      throw UnimplementedError();
  @override
  Future<String> getSignedAudioUrl(String submissionId) =>
      throw UnimplementedError();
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
  }) =>
      throw UnimplementedError();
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

class _FakeLiveEditEvalRepo implements EvaluationRepository {
  _FakeLiveEditEvalRepo(this.initialEval);
  final RecitationEvaluation initialEval;

  int editCalls = 0;
  List<TimestampNote>? savedNotes;

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(
    String submissionId,
  ) async =>
      initialEval;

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
  }) async {
    editCalls++;
    savedNotes = List.of(timestampNotes);
    return initialEval.copyWith(
      editVersion: expectedVersion + 1,
      recitationOutcome: recitationOutcome,
      generalNotes: generalNotes,
      timestampNotes: timestampNotes,
    );
  }

  @override
  Future<void> finalizeFeedbackUpload({required String clientFeedbackId}) async {}
  @override
  Future<String> getFeedbackAudioUrl(String evaluationId) =>
      throw UnimplementedError();
  @override
  Future<FeedbackUploadInitiationResult> initiateFeedbackUpload({
    required String submissionId,
    required String clientFeedbackId,
    required int expectedSizeBytes,
    required int durationSec,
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
  Future<void> startSubmissionReview(String submissionId) async {}
}

void main() {
  testWidgets(
      'RF-3 / AC-7: TeacherEvaluationScreen on published live_call hides audio/voice UI and lets teacher add/edit null-timestamp notes',
      (tester) async {
    final now = DateTime.utc(2026, 12, 24, 19, 0);
    const portion = QuranPortion(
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
      id: 'sub-live-edit',
      clientSubmissionId: 'cid-live-edit',
      linkId: 'link-1',
      teacherId: 't-1',
      studentId: 's-1',
      submissionMode: SubmissionMode.liveCall,
      portion: portion,
      status: SubmissionStatus.evaluated,
      audioStatus: AudioStatus.none,
      submittedAt: now,
      evaluatedAt: now,
      publishedOutcome: 'اجتاز',
    );
    final eval = RecitationEvaluation(
      id: 'eval-live-edit',
      submissionId: 'sub-live-edit',
      teacherId: 't-1',
      studentId: 's-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'اجتاز',
      memorizationScore: 9.0,
      tajweedScore: 9.0,
      fluencyScore: 9.0,
      accuracyScore: 9.0,
      finalScore: 9.0,
      editVersion: 1,
      feedbackAudioStatus: FeedbackAudioStatus.none,
      timestampNotes: const [
        TimestampNote(
          id: 'n-existing',
          evaluationId: 'eval-live-edit',
          timestampMs: null,
          category: 'تجويد',
          noteText: 'ملاحظة سابقة',
        ),
      ],
      publishedAt: now,
    );

    final evalRepo = _FakeLiveEditEvalRepo(eval);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 't-1', displayName: 'معلم', isTeacher: true),
          ),
          submissionRepositoryProvider
              .overrideWithValue(_FakeLiveSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(evalRepo),
          audioPlayerGatewayProvider.overrideWithValue(_FakePlayer()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TeacherEvaluationScreen(submissionId: 'sub-live-edit'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Live-call badge shown; audio player, expiry notice, and voice feedback recorder hidden.
    expect(find.text('مكالمة / لايف'), findsOneWidget);
    expect(find.textContaining('انتهت صلاحية التسجيل الصوتي'), findsNothing);
    expect(find.text('تسجيل ملاحظة صوتية'), findsNothing);
    expect(find.byIcon(Icons.play_circle), findsNothing);

    // Add a new live note without timestamp.
    await tester.tap(find.text('إضافة ملاحظة'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'ملاحظة مضافة بعد النشر',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('إضافة'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ملاحظة مضافة بعد النشر'), findsOneWidget);

    // Save edits and verify timestampMs is null on all notes.
    final saveBtn = find.text('حفظ تعديل التقييم');
    await tester.scrollUntilVisible(
      saveBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(evalRepo.editCalls, 1);
    expect(evalRepo.savedNotes, hasLength(2));
    expect(evalRepo.savedNotes!.every((n) => n.timestampMs == null), isTrue);
    expect(
      evalRepo.savedNotes!.any((n) => n.noteText == 'ملاحظة مضافة بعد النشر'),
      isTrue,
    );
  });
}
