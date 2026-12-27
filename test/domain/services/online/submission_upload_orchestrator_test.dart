import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/recitation_draft_dao.dart';
import 'package:quran_mobile/data/repositories/online/local_recitation_draft_repo.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_draft.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/repositories/online/audio_cache_repository.dart';
import 'package:quran_mobile/domain/repositories/online/submission_repository.dart';
import 'package:quran_mobile/domain/services/online/submission_upload_orchestrator.dart';

class FakeAudioCacheRepo implements AudioCacheRepository {
  final promoted = <String, String>{};

  @override
  Future<void> clearForOwner(String ownerCloudUserId) async {}

  @override
  Future<String?> getCachedPath({
    required String ownerCloudUserId,
    required String submissionId,
  }) async =>
      promoted[submissionId];

  @override
  Future<String> getOrDownloadAudio({
    required String ownerCloudUserId,
    required String submissionId,
    String? activePlaybackSubmissionId,
    void Function(double progress)? onProgress,
  }) async =>
      promoted[submissionId] ?? '';

  @override
  Future<void> promoteLocalFile({
    required String ownerCloudUserId,
    required String submissionId,
    required String sourceFilePath,
    String? activePlaybackSubmissionId,
  }) async {
    promoted[submissionId] = sourceFilePath;
  }

  @override
  Future<void> removeEntry({
    required String ownerCloudUserId,
    required String submissionId,
  }) async {}

  @override
  Future<int> totalBytesForOwner(String ownerCloudUserId) async => 0;
}

class FakeSubmissionRepo implements SubmissionRepository {
  UploadInitiationResult nextInit = const UploadInitiationResult(
    alreadyFinalized: false,
    uploadMode: 'direct',
    signedUploadUrl: 'https://example.invalid/put',
    storagePath: 's1/c1.m4a',
    token: 'tok',
  );
  AppError? initError;
  bool failFirstInitWithIntentConflict = false;
  int initCalls = 0;
  int finalizeCalls = 0;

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
  }) async {
    initCalls++;
    if (failFirstInitWithIntentConflict && initCalls == 1) {
      throw const AppError.conflict(
        message: 'INTENT_CONFLICT: جاري تنظيف محاولة رفع سابقة.',
      );
    }
    if (initError != null) throw initError!;
    return nextInit;
  }

  @override
  Future<String> finalizeSubmission({
    required String clientSubmissionId,
  }) async {
    finalizeCalls++;
    if (failFirstInitWithIntentConflict && finalizeCalls == 1) {
      throw const AppError.validation(message: 'INVALID_AUDIO_FORMAT');
    }
    return 'sub-final-$clientSubmissionId';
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
  Future<String> getSignedAudioUrl(String submissionId) async => '';

  @override
  Future<RecitationSubmission?> getSubmissionById(String submissionId) async =>
      null;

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

class FakeTransferGateway implements AudioTransferGateway {
  int directCalls = 0;
  int tusCalls = 0;
  bool failNext = false;
  bool cancelMidFlight = false;

  @override
  Future<void> uploadDirect({
    required String signedUploadUrl,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    directCalls++;
    if (cancelMidFlight) {
      cancelToken.cancel();
      throw const UploadCancelledException();
    }
    if (failNext) {
      failNext = false;
      throw const AppError.network();
    }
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
  }) async {
    tusCalls++;
    await onUploadUrlChanged?.call('https://example.invalid/tus/session-1');
    onProgress?.call(1.0);
  }
}

void main() {
  late AppDatabase db;
  late LocalRecitationDraftRepo draftRepo;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    draftRepo = LocalRecitationDraftRepo(RecitationDraftDao(db));
    tempDir = await Directory.systemTemp.createTemp('samma3ly_orch_test_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<RecitationDraft> makeDraft(String id) async {
    final audioFile = File(p.join(tempDir.path, '$id.m4a'));
    await audioFile.writeAsBytes(List<int>.filled(128, 0x55));
    final now = DateTime.now().toUtc();
    final draft = RecitationDraft(
      clientSubmissionId: id,
      ownerCloudUserId: 'student-1',
      portion: const QuranPortion(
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
      ),
      localAudioPath: audioFile.path,
      audioDurationSec: 12,
      audioSizeBytes: 128,
      createdAt: now,
      updatedAt: now,
    );
    await draftRepo.save(draft);
    return draft;
  }

  test('TS-022: direct upload promotes file to cache and removes local draft', () async {
    final draft = await makeDraft('c-1');
    final subRepo = FakeSubmissionRepo();
    final transfer = FakeTransferGateway();
    final cache = FakeAudioCacheRepo();

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: cache,
    );

    final sid = await orch.submitDraft(
      draft: draft,
      teacherId: 't-1',
      linkId: 'l-1',
    );
    expect(sid, 'sub-final-c-1');
    expect(transfer.directCalls, 1);
    expect(subRepo.finalizeCalls, 1);
    expect(cache.promoted['sub-final-c-1'], draft.localAudioPath);
    expect(
      await draftRepo.getById(
        clientSubmissionId: 'c-1',
        ownerCloudUserId: 'student-1',
      ),
      isNull,
    );
  });

  test('TS-022: Amendment 001 object_present skips re-upload and finalizes directly', () async {
    final draft = await makeDraft('c-present');
    final subRepo = FakeSubmissionRepo()
      ..nextInit = const UploadInitiationResult(
        alreadyFinalized: false,
        uploadMode: 'tus',
        signedUploadUrl: 'https://example.invalid/tus',
        storagePath: 's1/c-present.m4a',
        token: 'tok',
        objectPresent: true,
      );
    final transfer = FakeTransferGateway();
    final cache = FakeAudioCacheRepo();

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: cache,
    );

    final sid = await orch.submitDraft(
      draft: draft,
      teacherId: 't-1',
      linkId: 'l-1',
    );
    expect(sid, 'sub-final-c-present');
    expect(transfer.directCalls, 0);
    expect(transfer.tusCalls, 0);
    expect(subRepo.finalizeCalls, 1);
  });

  test('TS-022: cancel reverts draft to draftLocal preserving .m4a file', () async {
    final draft = await makeDraft('c-cancel');
    final transfer = FakeTransferGateway()..cancelMidFlight = true;

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: FakeSubmissionRepo(),
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: FakeAudioCacheRepo(),
    );

    await expectLater(
      orch.submitDraft(draft: draft, teacherId: 't-1', linkId: 'l-1'),
      throwsA(isA<UploadCancelledException>()),
    );

    final reloaded = await draftRepo.getById(
      clientSubmissionId: 'c-cancel',
      ownerCloudUserId: 'student-1',
    );
    expect(reloaded?.syncStatus, DraftSyncStatus.draftLocal);
    expect(await File(draft.localAudioPath).exists(), isTrue);
  });

  test('TS-022: 503 circuit breaker marks uploadFailed without losing local draft or audio', () async {
    final draft = await makeDraft('c-cb');
    final subRepo = FakeSubmissionRepo()
      ..initError = const AppError.storageCircuitBreaker();

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: FakeTransferGateway(),
      audioCacheRepo: FakeAudioCacheRepo(),
    );

    await expectLater(
      orch.submitDraft(draft: draft, teacherId: 't-1', linkId: 'l-1'),
      throwsA(isA<StorageCircuitBreakerError>()),
    );

    final reloaded = await draftRepo.getById(
      clientSubmissionId: 'c-cb',
      ownerCloudUserId: 'student-1',
    );
    expect(reloaded?.syncStatus, DraftSyncStatus.uploadFailed);
    expect(await File(draft.localAudioPath).exists(), isTrue);
  });

  test('TS-022: alreadyFinalized recovers dropped finalize response without duplicate upload', () async {
    final draft = await makeDraft('c-dup');
    final subRepo = FakeSubmissionRepo()
      ..nextInit = const UploadInitiationResult(
        alreadyFinalized: true,
        submissionId: 'existing-sub-99',
      );
    final transfer = FakeTransferGateway();

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: FakeAudioCacheRepo(),
    );

    final sid = await orch.submitDraft(
      draft: draft,
      teacherId: 't-1',
      linkId: 'l-1',
    );
    expect(sid, 'existing-sub-99');
    expect(transfer.directCalls, 0);
    expect(subRepo.finalizeCalls, 0);
  });

  test('TS-022: INTENT_CONFLICT triggers quarantine finalize cleanup and re-initiates cleanly', () async {
    final draft = await makeDraft('c-quarantine');
    final subRepo = FakeSubmissionRepo()
      ..failFirstInitWithIntentConflict = true;
    final transfer = FakeTransferGateway();

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: FakeAudioCacheRepo(),
    );

    final sid = await orch.submitDraft(
      draft: draft,
      teacherId: 't-1',
      linkId: 'l-1',
    );
    expect(sid, 'sub-final-c-quarantine');
    expect(subRepo.initCalls, 2);
    expect(subRepo.finalizeCalls, 2);
    expect(transfer.directCalls, 1);
  });

  test('TS-022: TUS mode invokes uploadTus and persists tusUploadUrl', () async {
    final draft = await makeDraft('c-tus');
    final subRepo = FakeSubmissionRepo()
      ..nextInit = const UploadInitiationResult(
        alreadyFinalized: false,
        uploadMode: 'tus',
        signedUploadUrl: 'https://example.invalid/storage/v1/upload/resumable/sign',
        storagePath: 's1/c-tus.m4a',
        token: 'signed-tok',
      );
    final transfer = FakeTransferGateway();
    String? savedUrl;

    final orch = SubmissionUploadOrchestrator(
      submissionRepo: subRepo,
      draftRepo: draftRepo,
      uploader: transfer,
      audioCacheRepo: FakeAudioCacheRepo(),
      saveTusUrl: (_, __, url) async => savedUrl = url,
    );

    final sid = await orch.submitDraft(
      draft: draft,
      teacherId: 't-1',
      linkId: 'l-1',
    );
    expect(sid, 'sub-final-c-tus');
    expect(transfer.tusCalls, 1);
    expect(savedUrl, 'https://example.invalid/tus/session-1');
  });
}
