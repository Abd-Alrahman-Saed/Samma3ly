import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/recitation_draft.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/repositories/online/audio_cache_repository.dart';
import 'package:quran_mobile/domain/repositories/online/audio_player_gateway.dart';
import 'package:quran_mobile/domain/repositories/online/audio_recorder_gateway.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/domain/repositories/online/evaluation_repository.dart';
import 'package:quran_mobile/domain/repositories/online/submission_repository.dart';
import 'package:quran_mobile/domain/services/online/feedback_audio_upload_service.dart';
import 'package:quran_mobile/domain/services/online/submission_upload_orchestrator.dart';
import 'package:quran_mobile/features/online/assignments/screens/student_assignments_screen.dart';
import 'package:quran_mobile/features/online/evaluation/screens/teacher_evaluation_screen.dart';
import 'package:quran_mobile/features/online/recording/screens/student_recorder_screen.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_evaluation_detail_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakeRecorderGateway implements AudioRecorderGateway {
  String? lastTargetPath;
  int startCalls = 0;
  int stopCalls = 0;
  int nextDurationSec = 10;
  int nextSizeBytes = 1024;

  @override
  Future<void> cancel() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> handleInterruption() async {}
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<bool> isPermissionPermanentlyDenied() async => false;
  @override
  Future<void> pause() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> resume() async {}
  @override
  Future<void> start({required String targetPath, int? bitrateBps}) async {
    startCalls++;
    lastTargetPath = targetPath;
  }
  @override
  Future<RecordingResult> stop() async {
    stopCalls++;
    return RecordingResult(
      filePath: lastTargetPath ?? '',
      durationSec: nextDurationSec,
      sizeBytes: nextSizeBytes,
    );
  }
  @override
  Stream<double> watchAmplitude() => const Stream.empty();
  @override
  Stream<RecordingResult> watchAutoStopped() => const Stream.empty();
  @override
  Stream<Duration> watchDuration() => const Stream.empty();
  @override
  Stream<bool> watchDurationWarning() => const Stream.empty();
  @override
  Stream<RecorderState> watchState() => const Stream.empty();
}

class _FakePlayerGateway implements AudioPlayerGateway {
  final _ctrl = StreamController<AudioPlaybackState>.broadcast();
  final loadedPaths = <String>[];
  String? lastLoadedPath;
  int pauseCalls = 0;
  int playCalls = 0;
  int stopCalls = 0;
  int seekCalls = 0;

  @override
  Future<Duration?> loadFile(String localFilePath) async {
    lastLoadedPath = localFilePath;
    loadedPaths.add(localFilePath);
    _ctrl.add(
      const AudioPlaybackState(
        duration: Duration(seconds: 56),
        position: Duration.zero,
      ),
    );
    return const Duration(seconds: 56);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
  }
  @override
  Future<void> play() async {
    playCalls++;
  }
  @override
  Future<void> seek(Duration position) async {
    seekCalls++;
  }
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> stop() async {
    stopCalls++;
  }
  @override
  Future<void> dispose() async => _ctrl.close();
  @override
  Stream<AudioPlaybackState> watchState() => _ctrl.stream;
}

class _FakeCloudAuthRepo implements CloudAuthRepository {
  _FakeCloudAuthRepo(this.userId);
  final String? userId;

  @override
  bool get isConfigured => true;
  @override
  String? get currentUserId => userId;
  @override
  Stream<String?> watchAuthUserId() => Stream.value(userId);
  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => null;
  @override
  Future<OnlineProfile> signInWithGoogle() => throw UnimplementedError();
  @override
  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  }) =>
      throw UnimplementedError();
  @override
  Future<OnlineProfile> updateProfile({
    String? displayName,
    String? phone,
    bool? isTeacher,
    bool? isStudent,
  }) =>
      throw UnimplementedError();
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteCloudAccount() async {}
}

class _FakeAudioCacheRepo implements AudioCacheRepository {
  _FakeAudioCacheRepo({this.failFirst = false});
  bool failFirst;
  int calls = 0;

  @override
  Future<String> getOrDownloadAudio({
    required String ownerCloudUserId,
    required String submissionId,
    String? activePlaybackSubmissionId,
    void Function(double progress)? onProgress,
  }) async {
    calls++;
    if (failFirst && calls == 1) {
      throw const AppError.network(
        message: 'تعذر تحميل التسجيل الصوتي. تحقق من الاتصال وحاول مجدداً.',
      );
    }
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

class _FakeSingleSubmissionRepo implements SubmissionRepository {
  _FakeSingleSubmissionRepo(this.submission);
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

class _FakeEvalRepo implements EvaluationRepository {
  _FakeEvalRepo({this.existing});
  final RecitationEvaluation? existing;
  int publishCalls = 0;
  String? lastPublishedFeedbackIntentId;

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(
    String submissionId,
  ) async =>
      existing;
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
  }) async {
    publishCalls++;
    lastPublishedFeedbackIntentId = feedbackIntentId;
    return RecitationEvaluation(
      id: 'eval-pub-1',
      submissionId: submissionId,
      teacherId: 'teacher-1',
      studentId: 'student-1',
      status: EvaluationStatus.published,
      recitationOutcome: recitationOutcome,
      editVersion: 1,
      feedbackAudioStatus: feedbackIntentId != null
          ? FeedbackAudioStatus.available
          : FeedbackAudioStatus.none,
    );
  }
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

class _NoopUploader implements AudioTransferGateway {
  @override
  Future<void> uploadDirect({
    required String signedUploadUrl,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    void Function(double progress)? onProgress,
  }) async {}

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
  }) async {}
}

void main() {
  const samplePortion = QuranPortion(
    recitationType: RecitationType.newMemorization,
    selectionMode: SelectionMode.fullSurah,
    segments: [
      QuranSegment(
        segmentOrder: 1,
        surahId: 80,
        fromAyah: 1,
        toAyah: 42,
        isFullSurah: true,
      ),
    ],
    portionLabelAr: 'سورة عبس (كاملة)',
  );

  testWidgets(
      'StudentRecorderScreen reopens existing draft with playback and auto-growing notes field',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'samma3ly_recording_privacy_accepted_v1': true,
    });
    final tmpDir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('samma3ly_draft_test'),
    );
    addTearDown(() => tmpDir!.delete(recursive: true));
    final audioFile = File('${tmpDir!.path}/draft_1.m4a');
    await tester.runAsync(() => audioFile.writeAsBytes([0, 1, 2, 3]));

    final player = _FakePlayerGateway();
    final now = DateTime.now().toUtc();
    final draft = RecitationDraft(
      clientSubmissionId: 'draft-80',
      ownerCloudUserId: 'student-1',
      portion: samplePortion,
      studentNotes: 'ملاحظة تجريبية للمعلم',
      localAudioPath: audioFile.path,
      audioDurationSec: 56,
      audioSizeBytes: 342 * 1024,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioRecorderGatewayProvider
              .overrideWithValue(_FakeRecorderGateway()),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentRecorderScreen(
              args: StudentRecordArgs(draft: draft, portion: draft.portion),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump();

    expect(player.lastLoadedPath, audioFile.path);
    expect(find.text('ملاحظة تجريبية للمعلم'), findsOneWidget);
    expect(find.text('مراجعة وإرسال للمعلم'), findsOneWidget);
    expect(find.text('إعادة التسجيل'), findsOneWidget);
    expect(find.text('حفظ كمسودة'), findsOneWidget);

    final notesField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'ملاحظات للمعلم (اختياري)'),
    );
    expect(notesField.minLines, 2);
    expect(notesField.maxLines, isNull);
  });

  testWidgets(
      'StudentRecorderScreen renders studio canvas and opens portion picker bottom sheet on تغيير المقطع',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'samma3ly_recording_privacy_accepted_v1': true,
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioRecorderGatewayProvider
              .overrideWithValue(_FakeRecorderGateway()),
          audioPlayerGatewayProvider.overrideWithValue(_FakePlayerGateway()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentRecorderScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('جاهز للتسجيل'), findsOneWidget);
    expect(find.text('تغيير المقطع'), findsOneWidget);

    await tester.tap(find.text('تغيير المقطع'));
    await tester.pumpAndSettle();

    expect(find.text('تحديد مقطع التسميع'), findsOneWidget);
    expect(find.text('اعتماد المقطع'), findsOneWidget);

    await tester.tap(find.text('اعتماد المقطع'));
    await tester.pumpAndSettle();
    expect(find.text('تحديد مقطع التسميع'), findsNothing);
  });

  testWidgets(
      'TeacherEvaluationScreen loads audio using currentUserId fallback, shows student notes, retry on failure, and auto-growing general notes',
      (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-80',
      clientSubmissionId: 'c-80',
      linkId: 'l-1',
      teacherId: 'teacher-1',
      studentId: 'student-1',
      studentDisplayName: 'عبدالرحمن',
      portion: samplePortion,
      studentNotes: 'أرجو مراجعة المدود في آخر السورة',
      status: SubmissionStatus.submitted,
      audioStoragePath: 'teacher-1/student-1/sub-80.m4a',
      audioSizeBytes: 342 * 1024,
      audioDurationSec: 56,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );

    final cacheRepo = _FakeAudioCacheRepo(failFirst: true);
    final player = _FakePlayerGateway();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Simulate notification deep-link while onlineProfileProvider is still null
          onlineProfileProvider.overrideWithValue(null),
          cloudAuthRepositoryProvider
              .overrideWithValue(_FakeCloudAuthRepo('teacher-1')),
          submissionRepositoryProvider
              .overrideWithValue(_FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(_FakeEvalRepo()),
          audioCacheRepositoryProvider.overrideWithValue(cacheRepo),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TeacherEvaluationScreen(submissionId: 'sub-80'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Student notes card is visible
    expect(find.text('ملاحظات الطالب'), findsOneWidget);
    expect(find.text('أرجو مراجعة المدود في آخر السورة'), findsOneWidget);

    // First audio load failed -> explicit error & retry button shown (not hidden!)
    expect(find.text('إعادة تحميل التسجيل الصوتي'), findsOneWidget);
    expect(find.byIcon(Icons.play_circle), findsNothing);

    // Tap retry -> succeeds and displays player
    await tester.tap(find.text('إعادة تحميل التسجيل الصوتي'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.play_circle), findsOneWidget);
    expect(find.text('إضافة ملاحظة عند اللحظة الحالية'), findsOneWidget);
    expect(player.lastLoadedPath, '/tmp/sub-80.m4a');

    // Tapping add timestamp note auto-pauses playback before opening dialog
    await tester.tap(find.text('إضافة ملاحظة عند اللحظة الحالية'));
    await tester.pumpAndSettle();
    expect(player.pauseCalls, greaterThanOrEqualTo(1));
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    // Verify 0-10 score sliders are rendered (1 playback slider + 4 criteria sliders)
    final scoresHeader = find.text('تقييم الدرجات (0 إلى 10)');
    await tester.scrollUntilVisible(
      scoresHeader,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('الحفظ'), findsOneWidget);
    expect(find.text('التجويد'), findsOneWidget);
    expect(find.text('الطلاقة'), findsOneWidget);
    expect(find.text('الدقة'), findsOneWidget);

    // Scroll to general notes field and verify it is auto-growing (maxLines == null)
    final generalNotesFinder =
        find.widgetWithText(TextField, 'ملاحظات عامة للطالب (اختياري)');
    await tester.scrollUntilVisible(
      generalNotesFinder,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final generalNotesField = tester.widget<TextField>(generalNotesFinder);
    expect(generalNotesField.minLines, 3);
    expect(generalNotesField.maxLines, isNull);

    // Optional teacher voice feedback card is visible below general notes
    final voiceFeedbackFinder = find.text('ملاحظة صوتية للطالب (اختياري)');
    await tester.scrollUntilVisible(
      voiceFeedbackFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(voiceFeedbackFinder, findsOneWidget);
    expect(find.text('تسجيل ملاحظة صوتية'), findsOneWidget);
  });

  testWidgets(
      'StudentEvaluationDetailScreen displays organized final score and 4 criterion progress boxes',
      (tester) async {
    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-80',
      clientSubmissionId: 'c-80',
      linkId: 'l-1',
      teacherId: 'teacher-1',
      studentId: 'student-1',
      portion: samplePortion,
      status: SubmissionStatus.evaluated,
      audioStoragePath: 'teacher-1/student-1/sub-80.m4a',
      audioSizeBytes: 342 * 1024,
      audioDurationSec: 56,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );
    final eval = RecitationEvaluation(
      id: 'eval-1',
      submissionId: 'sub-80',
      teacherId: 'teacher-1',
      studentId: 'student-1',
      status: EvaluationStatus.published,
      recitationOutcome: 'اجتاز',
      memorizationScore: 9.5,
      tajweedScore: 8.5,
      fluencyScore: 9.0,
      accuracyScore: 8.0,
      finalScore: 8.8,
      generalNotes: 'أحسنت بارك الله فيك',
      publishedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 'student-1', displayName: 'طالب', isStudent: true),
          ),
          cloudAuthRepositoryProvider
              .overrideWithValue(_FakeCloudAuthRepo('student-1')),
          submissionRepositoryProvider
              .overrideWithValue(_FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider
              .overrideWithValue(_FakeEvalRepo(existing: eval)),
          audioCacheRepositoryProvider.overrideWithValue(_FakeAudioCacheRepo()),
          audioPlayerGatewayProvider.overrideWithValue(_FakePlayerGateway()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentEvaluationDetailScreen(submissionId: 'sub-80'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الدرجة النهائية'), findsOneWidget);
    expect(find.text('8.8 / 10'), findsOneWidget);
    expect(find.text('الحفظ'), findsOneWidget);
    expect(find.text('التجويد'), findsOneWidget);
    expect(find.text('الطلاقة'), findsOneWidget);
    expect(find.text('الدقة'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(4));
  });

  testWidgets(
      'TeacherEvaluationScreen records, previews, re-records (reloading new file), switches back to student audio, and publishes with feedbackIntentId',
      (tester) async {
    final tmpDir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('samma3ly_fb_ux_test'),
    );
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      );
      if (tmpDir != null && tmpDir.existsSync()) {
        await tmpDir.delete(recursive: true);
      }
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getTemporaryDirectory') return tmpDir!.path;
        return null;
      },
    );

    final now = DateTime.now().toUtc();
    final sub = RecitationSubmission(
      id: 'sub-80',
      clientSubmissionId: 'c-80',
      linkId: 'l-1',
      teacherId: 'teacher-1',
      studentId: 'student-1',
      studentDisplayName: 'عبدالرحمن',
      portion: samplePortion,
      status: SubmissionStatus.submitted,
      audioStoragePath: 'teacher-1/student-1/sub-80.m4a',
      audioSizeBytes: 342 * 1024,
      audioDurationSec: 56,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );

    final recorder = _FakeRecorderGateway();
    final player = _FakePlayerGateway();
    final evalRepo = _FakeEvalRepo();
    final uploadSvc = FeedbackAudioUploadService(
      evaluationRepo: evalRepo,
      uploader: _NoopUploader(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(
            const OnlineProfile(id: 'teacher-1', displayName: 'معلم', isTeacher: true),
          ),
          cloudAuthRepositoryProvider
              .overrideWithValue(_FakeCloudAuthRepo('teacher-1')),
          submissionRepositoryProvider
              .overrideWithValue(_FakeSingleSubmissionRepo(sub)),
          evaluationRepositoryProvider.overrideWithValue(evalRepo),
          feedbackAudioUploadServiceProvider.overrideWithValue(uploadSvc),
          audioCacheRepositoryProvider.overrideWithValue(_FakeAudioCacheRepo()),
          audioRecorderGatewayProvider.overrideWithValue(recorder),
          audioPlayerGatewayProvider.overrideWithValue(player),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TeacherEvaluationScreen(submissionId: 'sub-80'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(player.lastLoadedPath, '/tmp/sub-80.m4a');

    // Scroll to voice feedback card and start recording #1
    final recordBtn = find.text('تسجيل ملاحظة صوتية');
    await tester.scrollUntilVisible(
      recordBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(recordBtn);
    await tester.pumpAndSettle();

    expect(player.pauseCalls, greaterThanOrEqualTo(1));
    expect(recorder.startCalls, 1);
    final file1 = recorder.lastTargetPath!;
    expect(find.text('إيقاف وحفظ'), findsOneWidget);

    // Stop recording #1 and preview it
    await tester.ensureVisible(find.text('إيقاف وحفظ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف وحفظ'));
    await tester.pumpAndSettle();
    expect(find.text('ملاحظة صوتية جاهزة للنشر'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.play_circle).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_circle).last);
    await tester.pumpAndSettle();
    expect(player.lastLoadedPath, file1);

    // Re-record replacement #2 while feedback was active -> preview must load file2 (RF-3)
    await tester.ensureVisible(find.byTooltip('إعادة التسجيل'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إعادة التسجيل'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(recorder.startCalls, 2);
    final file2 = recorder.lastTargetPath!;
    expect(file2, isNot(file1));

    await tester.ensureVisible(find.text('إيقاف وحفظ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف وحفظ'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.play_circle).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_circle).last);
    await tester.pumpAndSettle();
    expect(player.lastLoadedPath, file2);

    // Scroll back up to student player and tap forward_5 -> must switch back to student audio (RF-3)
    final forwardBtn = find.byIcon(Icons.forward_5);
    await tester.scrollUntilVisible(
      forwardBtn,
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(forwardBtn);
    await tester.pumpAndSettle();
    expect(player.lastLoadedPath, '/tmp/sub-80.m4a');

    // Select outcome and publish -> uploads feedback and passes feedbackIntentId
    final passBtn = find.text('اجتاز');
    await tester.scrollUntilVisible(
      passBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(passBtn);
    await tester.pumpAndSettle();

    final publishBtn = find.text('نشر التقييم');
    await tester.scrollUntilVisible(
      publishBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(publishBtn);
    await tester.pumpAndSettle();

    expect(evalRepo.publishCalls, 1);
    expect(evalRepo.lastPublishedFeedbackIntentId, isNotNull);
    expect(evalRepo.lastPublishedFeedbackIntentId, isNotEmpty);
  });
}
