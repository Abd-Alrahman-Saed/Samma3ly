import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/repositories/online/evaluation_repository.dart';
import 'package:quran_mobile/domain/services/online/online_session_sync_service.dart';
import 'package:quran_mobile/features/online/evaluation/data/live_evaluation_draft_store.dart';
import 'package:quran_mobile/features/online/evaluation/screens/teacher_live_evaluation_screen.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/features/students/providers/student_provider.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLiveEvalRepo implements EvaluationRepository {
  int livePublishCalls = 0;
  String? lastStudentId;
  QuranPortion? lastPortion;
  String? lastOutcome;
  List<TimestampNote>? lastNotes;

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
  }) async {
    livePublishCalls++;
    lastStudentId = studentId;
    lastPortion = portion;
    lastOutcome = recitationOutcome;
    lastNotes = notes;
    return LiveEvaluationPublishResult(
      submissionId: 'sub-live-99',
      evaluationId: 'eval-live-99',
      editVersion: 1,
      publishedAt: DateTime.utc(2026, 12, 24, 19, 0),
    );
  }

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

  @override
  Future<void> finalizeFeedbackUpload({required String clientFeedbackId}) async {}

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(String submissionId) async =>
      null;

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
  const teacherProfile = OnlineProfile(
    id: 'teacher-live-1',
    displayName: 'الشيخ عبد الله',
    isTeacher: true,
    isStudent: false,
  );

  final activeLinks = [
    TeacherStudentLink(
      id: 'link-1',
      teacherId: 'teacher-live-1',
      studentId: 'student-live-1',
      studentDisplayName: 'أحمد محمود',
      status: LinkStatus.active,
      createdAt: DateTime.utc(2026, 12, 1),
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildApp({
    required _FakeLiveEvalRepo evalRepo,
    Future<OnlineSyncResult?> Function(
      RecitationSubmission,
      RecitationEvaluation,
    )? onPublished,
  }) {
    return ProviderScope(
      overrides: [
        onlineProfileProvider.overrideWithValue(teacherProfile),
        evaluationRepositoryProvider.overrideWithValue(evalRepo),
        teacherRelationshipsProvider.overrideWith(
          (ref) async => TeacherRelationshipsState(activeLinks: activeLinks),
        ),
        surahListProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: TeacherLiveEvaluationScreen(onPublished: onPublished),
        ),
      ),
    );
  }

  testWidgets('AC-6: renders live-call workflow with no voice feedback recorder and publishes + syncs', (tester) async {
    final evalRepo = _FakeLiveEvalRepo();
    RecitationSubmission? syncedSub;
    RecitationEvaluation? syncedEval;

    await tester.pumpWidget(
      buildApp(
        evalRepo: evalRepo,
        onPublished: (sub, eval) async {
          syncedSub = sub;
          syncedEval = eval;
          return const OnlineSyncResult(
            synced: true,
            localStudentId: 1,
            localSessionId: 10,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    // Product Decision #5: explicitly NO teacher voice feedback recorder UI.
    expect(find.textContaining('ملاحظة صوتية'), findsNothing);
    expect(find.byIcon(Icons.mic), findsNothing);

    // Select active student.
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أحمد محمود').last);
    await tester.pumpAndSettle();

    // Add a live note.
    final addNoteBtn = find.text('إضافة ملاحظة');
    await tester.scrollUntilVisible(addNoteBtn, 200);
    await tester.tap(addNoteBtn);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ).first,
      'أحسن الله إليك في القلقلة',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('إضافة'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('أحسن الله إليك في القلقلة'), findsOneWidget);

    // Choose outcome اجتاز and publish.
    final passSeg = find.text('اجتاز');
    await tester.scrollUntilVisible(
      passSeg,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(passSeg);
    await tester.pumpAndSettle();

    final publishBtn = find.text('نشر تقييم المكالمة');
    await tester.scrollUntilVisible(
      publishBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(publishBtn);
    await tester.pumpAndSettle();

    expect(evalRepo.livePublishCalls, 1);
    expect(evalRepo.lastStudentId, 'student-live-1');
    expect(evalRepo.lastPortion?.recitationType, RecitationType.revision);
    expect(evalRepo.lastOutcome, 'اجتاز');
    expect(evalRepo.lastNotes, hasLength(1));
    expect(evalRepo.lastNotes!.first.timestampMs, isNull);
    expect(syncedSub?.isLiveCall, isTrue);
    expect(syncedSub?.audioStatus, AudioStatus.none);
    expect(syncedEval?.feedbackAudioStatus, FeedbackAudioStatus.none);

    // Local draft cleared after publish.
    expect(
      await const LiveEvaluationDraftStore().load('teacher-live-1'),
      isNull,
    );
  });

  testWidgets('AC-6: restores persisted local draft if interrupted', (tester) async {
    await const LiveEvaluationDraftStore().save(
      'teacher-live-1',
      LiveEvaluationDraft(
        clientSubmissionId: 'cid-restored',
        studentId: 'student-live-1',
        outcome: 'اجتاز',
        notes: const [
          TimestampNote(
            id: 'n-restored',
            evaluationId: '',
            category: 'حفظ',
            noteText: 'ملاحظة محفوظة قبل الانقطاع',
          ),
        ],
        updatedAt: DateTime.utc(2026, 12, 24, 18, 30),
      ),
    );

    await tester.pumpWidget(buildApp(evalRepo: _FakeLiveEvalRepo()));
    await tester.pumpAndSettle();

    expect(
      find.text('تم استعادة مسودة التقييم المباشر المحفوظة تلقائياً.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('ملاحظة محفوظة قبل الانقطاع'),
      200,
    );
    expect(find.text('ملاحظة محفوظة قبل الانقطاع'), findsOneWidget);
  });
}
