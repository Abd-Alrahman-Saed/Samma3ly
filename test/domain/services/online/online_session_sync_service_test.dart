import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/goal_dao.dart';
import 'package:quran_mobile/data/local/database/daos/group_dao.dart';
import 'package:quran_mobile/data/local/database/daos/juz_quarter_progress_dao.dart';
import 'package:quran_mobile/data/local/database/daos/juz_surah_range_dao.dart';
import 'package:quran_mobile/data/local/database/daos/memorized_range_dao.dart';
import 'package:quran_mobile/data/local/database/daos/schedule_dao.dart';
import 'package:quran_mobile/data/local/database/daos/session_dao.dart';
import 'package:quran_mobile/data/local/database/daos/student_dao.dart';
import 'package:quran_mobile/data/local/database/daos/surah_dao.dart';
import 'package:quran_mobile/data/local/database/daos/user_dao.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/services/backup_service.dart';
import 'package:quran_mobile/domain/services/online/online_session_sync_service.dart';
import 'package:quran_mobile/domain/services/online/quran_portion_resolver.dart';
import 'package:quran_mobile/domain/services/progress_service.dart';

void main() {
  late AppDatabase db;
  late StudentDao studentDao;
  late SessionDao sessionDao;
  late JuzQuarterProgressDao quarterDao;
  late ProgressService progressService;
  late OnlineSessionSyncService syncService;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    studentDao = StudentDao(db);
    sessionDao = SessionDao(db);
    quarterDao = JuzQuarterProgressDao(db);
    progressService = ProgressService(
      studentDao: studentDao,
      sessionDao: sessionDao,
      goalDao: GoalDao(db),
      juzRangeDao: JuzSurahRangeDao(db),
      surahDao: SurahDao(db),
    );
    syncService = OnlineSessionSyncService(
      db: db,
      studentDao: studentDao,
      sessionDao: sessionDao,
      progressService: progressService,
    );
  });

  tearDown(() => db.close());

  RecitationSubmission makeSub({
    required String id,
    required String studentId,
    required QuranPortion portion,
  }) {
    final now = DateTime.now().toUtc();
    return RecitationSubmission(
      id: id,
      clientSubmissionId: 'client-$id',
      linkId: 'link-1',
      teacherId: 'teacher-1',
      studentId: studentId,
      portion: portion,
      status: SubmissionStatus.evaluated,
      audioStoragePath: '$studentId/$id.m4a',
      audioSizeBytes: 1024,
      audioDurationSec: 30,
      audioStatus: AudioStatus.available,
      audioExpiresAt: now.add(const Duration(days: 14)),
      submittedAt: now,
    );
  }

  RecitationEvaluation makeEval({
    required String submissionId,
    required String studentId,
    required String outcome,
    int version = 1,
    double? score,
  }) {
    return RecitationEvaluation(
      id: 'eval-$submissionId',
      submissionId: submissionId,
      teacherId: 'teacher-1',
      studentId: studentId,
      status: EvaluationStatus.published,
      recitationOutcome: outcome,
      memorizationScore: score,
      tajweedScore: score,
      fluencyScore: score,
      accuracyScore: score,
      finalScore: score,
      generalNotes: 'أحسنت',
      editVersion: version,
      publishedAt: DateTime.utc(2026, 12, 13, 15, 30),
    );
  }

  test('TS-027: unlinked student skips cleanly with 0 local sessions', () async {
    const resolver = QuranPortionResolver();
    final portion = resolver.resolveFullSurah(
      recitationType: RecitationType.newMemorization,
      surahId: 112,
    );
    final res = await syncService.syncPublishedEvaluation(
      submission: makeSub(id: 's-unlinked', studentId: 'unknown', portion: portion),
      evaluation: makeEval(
        submissionId: 's-unlinked',
        studentId: 'unknown',
        outcome: 'اجتاز',
      ),
    );
    expect(res.synced, isFalse);
    expect(await sessionDao.getAll(), isEmpty);
  });

  test('TS-027: multi-surah Page 604 اجتاز upserts 1 session with 3 memorization rows, never mutates JuzQuarterProgress, and flipping to يُعاد reverts progress', () async {
    final localStudentId = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب أونلاين',
        age: 12,
        phone: '',
        address: '',
        cloudStudentId: const Value('cloud-s1'),
        cloudLinkId: const Value('link-1'),
      ),
    );

    const resolver = QuranPortionResolver();
    final page604 = resolver.resolvePageRange(
      recitationType: RecitationType.newMemorization,
      fromPage: 604,
      toPage: 604,
    );
    final sub = makeSub(id: 'sub-604', studentId: 'cloud-s1', portion: page604);

    // 1. Publish اجتاز
    final res1 = await syncService.syncPublishedEvaluation(
      submission: sub,
      evaluation: makeEval(
        submissionId: 'sub-604',
        studentId: 'cloud-s1',
        outcome: 'اجتاز',
        score: 9.0,
      ),
    );
    expect(res1.synced, isTrue);
    expect(res1.suggestedQuarters, isNotEmpty);

    final allSessions = await sessionDao.getAll();
    expect(allSessions, hasLength(1));
    expect(allSessions.first.source, 'online_recitation');
    expect(allSessions.first.onlineSubmissionId, 'sub-604');

    final mems = await sessionDao.getMemorizationsBySession(allSessions.first.id);
    expect(mems, hasLength(3));
    expect(mems.map((m) => m.surahId).toList(), [112, 113, 114]);

    // Never silently mutates JuzQuarterProgress!
    expect(await quarterDao.getAll(), isEmpty);

    // ProgressService advanced student from مبتدئ to متوسط while preserving cloud links!
    final stAfterPass = await studentDao.getById(localStudentId);
    expect(stAfterPass!.level, 'متوسط');
    expect(stAfterPass.cloudStudentId, 'cloud-s1');
    expect(stAfterPass.cloudLinkId, 'link-1');

    // 2. Post-publication edit flips outcome to يُعاد -> exact same 1 session, progress reverts to مبتدئ!
    await syncService.syncPublishedEvaluation(
      submission: sub,
      evaluation: makeEval(
        submissionId: 'sub-604',
        studentId: 'cloud-s1',
        outcome: 'يُعاد',
        version: 2,
      ),
    );
    expect(await sessionDao.getAll(), hasLength(1));
    final stAfterRepeat = await studentDao.getById(localStudentId);
    expect(stAfterRepeat!.level, 'مبتدئ');
  });

  test('TS-027: multi-surah revision sync stores SessionRevisions with scores on segment 0 only', () async {
    await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب مراجعة',
        age: 13,
        phone: '',
        address: '',
        cloudStudentId: const Value('cloud-rev'),
        cloudLinkId: const Value('link-rev'),
      ),
    );

    const resolver = QuranPortionResolver();
    final page604Rev = resolver.resolvePageRange(
      recitationType: RecitationType.revision,
      fromPage: 604,
      toPage: 604,
    );
    final sub = makeSub(id: 'sub-rev', studentId: 'cloud-rev', portion: page604Rev);

    final res = await syncService.syncPublishedEvaluation(
      submission: sub,
      evaluation: makeEval(
        submissionId: 'sub-rev',
        studentId: 'cloud-rev',
        outcome: 'اجتاز',
        score: 8.5,
      ),
    );
    expect(res.synced, isTrue);
    expect(res.suggestedQuarters, isEmpty);

    final revs = await sessionDao.getRevisionsBySession(res.localSessionId!);
    expect(revs, hasLength(3));
    expect(revs[0].label, 'مراجعة أونلاين');
    expect(revs[0].memorizationScore, 8.5);
    expect(revs[1].memorizationScore, 0.0);
    expect(revs[2].memorizationScore, 0.0);
  });

  test('TS-028: v11 BackupService round-trips cloud link metadata and excludes drafts/cache/tokens', () async {
    final userDao = UserDao(db);
    await userDao.insert(
      UsersCompanion.insert(
        username: 'teacher',
        passwordHash: 'none',
        fullName: 'معلم',
        role: const Value('teacher'),
        cloudUserId: const Value('cloud-u1'),
      ),
    );
    final sid = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب',
        age: 10,
        phone: '',
        address: '',
        cloudStudentId: const Value('cloud-s1'),
        cloudLinkId: const Value('cloud-l1'),
      ),
    );
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            studentId: Value(sid),
            date: DateTime(2026, 12, 13),
            time: '15:30',
            source: const Value('online_recitation'),
            onlineSubmissionId: const Value('sub-999'),
          ),
        );

    final backupSvc = BackupService(
      db: db,
      groupDao: GroupDao(db),
      juzQuarterProgressDao: quarterDao,
      userDao: userDao,
      studentDao: studentDao,
      sessionDao: sessionDao,
      scheduleDao: ScheduleDao(db),
      goalDao: GoalDao(db),
      memRangeDao: MemorizedRangeDao(db),
      surahDao: SurahDao(db),
      juzRangeDao: JuzSurahRangeDao(db),
    );

    final tempDir = await Directory.systemTemp.createTemp('samma3ly_v11_bak_');
    addTearDown(() => tempDir.delete(recursive: true));
    final path = p.join(tempDir.path, 'v11.json');

    await backupSvc.backup(path);
    final raw = await File(path).readAsString();
    expect(raw, contains('cloud-u1'));
    expect(raw, contains('cloud-s1'));
    expect(raw, contains('sub-999'));
    expect(raw, contains('online_recitation'));
    expect(raw, isNot(contains('access_token')));
    expect(raw, isNot(contains('refresh_token')));
    expect(raw, isNot(contains('fcm_token')));
    expect(raw, isNot(contains('audioPath')));

    // Restore onto fresh in-memory DB and verify v11 link metadata round-tripped!
    final db2 = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db2.close);
    final backupSvc2 = BackupService(
      db: db2,
      groupDao: GroupDao(db2),
      juzQuarterProgressDao: JuzQuarterProgressDao(db2),
      userDao: UserDao(db2),
      studentDao: StudentDao(db2),
      sessionDao: SessionDao(db2),
      scheduleDao: ScheduleDao(db2),
      goalDao: GoalDao(db2),
      memRangeDao: MemorizedRangeDao(db2),
      surahDao: SurahDao(db2),
      juzRangeDao: JuzSurahRangeDao(db2),
    );
    await backupSvc2.restore(path);

    final restoredUsers = await UserDao(db2).getAll();
    expect(restoredUsers.first.cloudUserId, 'cloud-u1');
    final restoredStudents = await StudentDao(db2).getAll();
    expect(restoredStudents.first.cloudStudentId, 'cloud-s1');
    expect(restoredStudents.first.cloudLinkId, 'cloud-l1');
    final restoredSessions = await SessionDao(db2).getAll();
    expect(restoredSessions.first.onlineSubmissionId, 'sub-999');
    expect(restoredSessions.first.source, 'online_recitation');
  });

  test('live_call revision evaluation syncs into local SessionRevisions with null audio fields', () async {
    final localId = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب مكالمة',
        age: 14,
        phone: '',
        address: '',
        cloudStudentId: const Value('cloud-live-1'),
        cloudLinkId: const Value('link-live-1'),
      ),
    );
    const resolver = QuranPortionResolver();
    final portion = resolver.resolveFullSurah(
      recitationType: RecitationType.revision,
      surahId: 112,
    );
    final liveSub = RecitationSubmission(
      id: 'sub-live-rev',
      clientSubmissionId: 'cid-live-rev',
      linkId: 'link-live-1',
      teacherId: 'teacher-1',
      studentId: 'cloud-live-1',
      submissionMode: SubmissionMode.liveCall,
      portion: portion,
      status: SubmissionStatus.evaluated,
      audioStatus: AudioStatus.none,
      submittedAt: DateTime.utc(2026, 12, 24, 18, 0),
      evaluatedAt: DateTime.utc(2026, 12, 24, 18, 0),
    );
    final res = await syncService.syncPublishedEvaluation(
      submission: liveSub,
      evaluation: makeEval(
        submissionId: 'sub-live-rev',
        studentId: 'cloud-live-1',
        outcome: 'اجتاز',
        score: 9.0,
      ),
    );

    expect(res.synced, isTrue);
    expect(res.localStudentId, localId);
    expect(res.suggestedQuarters, isEmpty);
    final revs = await (db.select(db.sessionRevisions)
          ..where((t) => t.sessionId.equals(res.localSessionId!)))
        .get();
    expect(revs, hasLength(1));
    expect(revs.first.surahId, 112);
    expect(revs.first.memorizationScore, 9.0);
  });

  test('live_call new_memorization evaluation syncs into SessionMemorizations and suggests quarters', () async {
    final localId = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب حفظ لايف',
        age: 15,
        phone: '',
        address: '',
        cloudStudentId: const Value('cloud-live-2'),
        cloudLinkId: const Value('link-live-2'),
      ),
    );
    const resolver = QuranPortionResolver();
    final portion = resolver.resolveFullSurah(
      recitationType: RecitationType.newMemorization,
      surahId: 112,
    );
    final liveSub = RecitationSubmission(
      id: 'sub-live-mem',
      clientSubmissionId: 'cid-live-mem',
      linkId: 'link-live-2',
      teacherId: 'teacher-1',
      studentId: 'cloud-live-2',
      submissionMode: SubmissionMode.liveCall,
      portion: portion,
      status: SubmissionStatus.evaluated,
      audioStatus: AudioStatus.none,
      submittedAt: DateTime.utc(2026, 12, 24, 18, 30),
      evaluatedAt: DateTime.utc(2026, 12, 24, 18, 30),
    );
    final res = await syncService.syncPublishedEvaluation(
      submission: liveSub,
      evaluation: makeEval(
        submissionId: 'sub-live-mem',
        studentId: 'cloud-live-2',
        outcome: 'اجتاز',
        score: 9.5,
      ),
    );

    expect(res.synced, isTrue);
    expect(res.localStudentId, localId);
    expect(res.suggestedQuarters, isNotEmpty);
    final mems = await (db.select(db.sessionMemorizations)
          ..where((t) => t.sessionId.equals(res.localSessionId!)))
        .get();
    expect(mems, hasLength(1));
    expect(mems.first.surahId, 112);
    final evalRow = await (db.select(db.sessionEvaluations)
          ..where((t) => t.sessionId.equals(res.localSessionId!)))
        .getSingle();
    expect(evalRow.memorizationScore, 9.5);
  });
}
