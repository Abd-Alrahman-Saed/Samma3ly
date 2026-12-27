import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_draft.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/repositories/online/recitation_draft_repository.dart';
import 'package:quran_mobile/domain/repositories/online/submission_repository.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_submissions_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class InMemoryDraftRepo implements RecitationDraftRepository {
  InMemoryDraftRepo(this.items);
  final List<RecitationDraft> items;

  @override
  Future<void> delete({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  }) async {
    items.removeWhere((d) => d.clientSubmissionId == clientSubmissionId);
  }

  @override
  Future<void> deleteAllForOwner(String ownerCloudUserId) async => items.clear();

  @override
  Future<RecitationDraft?> getById({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  }) async =>
      null;

  @override
  Future<List<RecitationDraft>> listForOwner(String ownerCloudUserId) async =>
      List.of(items);

  @override
  Future<void> save(RecitationDraft draft) async => items.add(draft);

  @override
  Future<void> updateSyncStatus({
    required String clientSubmissionId,
    required String ownerCloudUserId,
    required DraftSyncStatus syncStatus,
    String? lastError,
  }) async {}

  @override
  Stream<List<RecitationDraft>> watchForOwner(String ownerCloudUserId) =>
      Stream.value(items);
}

class FakeListSubmissionRepo implements SubmissionRepository {
  FakeListSubmissionRepo({this.items = const [], this.throwOffline = false});
  final List<RecitationSubmission> items;
  final bool throwOffline;

  @override
  Future<List<RecitationSubmission>> listStudentSubmissions({
    SubmissionStatus? status,
    int offset = 0,
    int limit = 20,
  }) async {
    if (throwOffline) throw const AppError.network();
    return items.skip(offset).take(limit).toList();
  }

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
  Future<RecitationSubmission?> getSubmissionById(String submissionId) async => null;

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

  testWidgets('TS-023: offline mode still renders local drafts with Arabic banner', (tester) async {
    final now = DateTime.now().toUtc();
    final draftRepo = InMemoryDraftRepo([
      RecitationDraft(
        clientSubmissionId: 'd-1',
        ownerCloudUserId: 's-1',
        portion: samplePortion,
        localAudioPath: '/tmp/a.m4a',
        audioDurationSec: 15,
        audioSizeBytes: 512,
        createdAt: now,
        updatedAt: now,
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          recitationDraftRepositoryProvider.overrideWithValue(draftRepo),
          submissionRepositoryProvider
              .overrideWithValue(FakeListSubmissionRepo(throwOffline: true)),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentSubmissionsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الإخلاص (كاملة)'), findsOneWidget);
    expect(find.textContaining('تعذر الاتصال'), findsOneWidget);
    expect(find.byTooltip('حذف المسودة'), findsOneWidget);
  });

  testWidgets('TS-023: retake button shown ONLY for يُعاد and hidden for اجتاز', (tester) async {
    final now = DateTime.now().toUtc();
    final passedSub = RecitationSubmission(
      id: 'sub-pass',
      clientSubmissionId: 'c-pass',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion,
      status: SubmissionStatus.evaluated,
      publishedOutcome: 'اجتاز',
      audioStoragePath: 's-1/p.m4a',
      audioSizeBytes: 512,
      audioDurationSec: 10,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );
    final repeatSub = RecitationSubmission(
      id: 'sub-repeat',
      clientSubmissionId: 'c-repeat',
      linkId: 'l-1',
      teacherId: 't-1',
      studentId: 's-1',
      portion: samplePortion.copyWith(portionLabelAr: 'الفلق (كاملة)'),
      status: SubmissionStatus.evaluated,
      publishedOutcome: 'يُعاد',
      audioStoragePath: 's-1/r.m4a',
      audioSizeBytes: 512,
      audioDurationSec: 10,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 's-1', displayName: 'طالب', isStudent: true),
          ),
          recitationDraftRepositoryProvider.overrideWithValue(InMemoryDraftRepo([])),
          submissionRepositoryProvider.overrideWithValue(
            FakeListSubmissionRepo(items: [passedSub, repeatSub]),
          ),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentSubmissionsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اجتاز'), findsOneWidget);
    expect(find.text('يُعاد'), findsOneWidget);
    // Retake button appears ONLY ONCE (for repeatSub, not passedSub).
    expect(find.text('إعادة التسميع'), findsOneWidget);

    // Design v2 filter pills (AC-5 + RF-4): filtering to pending shows empty filtered state.
    await tester.tap(find.text('بانتظار التقييم'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد تسميعات في هذا القسم.'), findsOneWidget);
    expect(find.text('اجتاز'), findsNothing);

    await tester.tap(find.text('تم التقييم'));
    await tester.pumpAndSettle();
    expect(find.text('اجتاز'), findsOneWidget);
    expect(find.text('يُعاد'), findsOneWidget);
  });
}
