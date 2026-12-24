import 'dart:convert';
import 'dart:io';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/daos/group_dao.dart';
import 'package:quran_mobile/data/local/database/daos/juz_quarter_progress_dao.dart';
import 'package:drift/drift.dart';
import 'package:quran_mobile/data/local/database/daos/user_dao.dart';
import 'package:quran_mobile/data/local/database/daos/student_dao.dart';
import 'package:quran_mobile/data/local/database/daos/session_dao.dart';
import 'package:quran_mobile/data/local/database/daos/schedule_dao.dart';
import 'package:quran_mobile/data/local/database/daos/goal_dao.dart';
import 'package:quran_mobile/data/local/database/daos/memorized_range_dao.dart';
import 'package:quran_mobile/data/local/database/daos/surah_dao.dart';
import 'package:quran_mobile/data/local/database/daos/juz_surah_range_dao.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';

class BackupService {
  final AppDatabase _db;
  final GroupDao _groupDao;
  final JuzQuarterProgressDao _quarterDao;
  final UserDao _userDao;
  final StudentDao _studentDao;
  final SessionDao _sessionDao;
  final ScheduleDao _scheduleDao;
  final GoalDao _goalDao;
  final MemorizedRangeDao _memRangeDao;
  final SurahDao _surahDao;
  final JuzSurahRangeDao _juzRangeDao;

  BackupService({
    required AppDatabase db,
    required GroupDao groupDao,
    required JuzQuarterProgressDao juzQuarterProgressDao,
    required UserDao userDao,
    required StudentDao studentDao,
    required SessionDao sessionDao,
    required ScheduleDao scheduleDao,
    required GoalDao goalDao,
    required MemorizedRangeDao memRangeDao,
    required SurahDao surahDao,
    required JuzSurahRangeDao juzRangeDao,
  })  : _db = db,
        _groupDao = groupDao,
        _quarterDao = juzQuarterProgressDao,
        _userDao = userDao,
        _studentDao = studentDao,
        _sessionDao = sessionDao,
        _scheduleDao = scheduleDao,
        _goalDao = goalDao,
        _memRangeDao = memRangeDao,
        _surahDao = surahDao,
        _juzRangeDao = juzRangeDao;

  Future<void> backup(String filePath) async {
    final data = await _db.transaction(() async => BackupData(
        groups: await _groupDao.getAll(),
        groupMembers: await _groupDao.getAllMembers(),
        groupScheduleSlots: await _groupDao.getAllSlots(),
        scheduleExceptions: await _groupDao.getAllExceptions(),
        juzQuarterProgress: await _quarterDao.getAll(),
        users: await _userDao.getAll(),
        surahs: await _surahDao.getAll(),
        juzRanges: await _juzRangeDao.getAll(),
        students: await _studentDao.getAll(),
        sessions: await _sessionDao.getAll(),
        sessionAttendances: await _sessionDao.getAllAttendances(),
        memorizations: await _sessionDao.getAllMemorizations(),
        revisions: await _getAllRevisions(),
        evaluations: await _getAllEvaluations(),
        schedules: await _scheduleDao.getAll(),
        goals: await _goalDao.getAll(),
        memorizedRanges: await _memRangeDao.getAll(),
      ));

    final json = jsonEncode(data.toJson());
    final file = File(filePath);
    await file.writeAsString(json);
  }

  Future<void> restore(String filePath) async {
    final file = File(filePath);
    final json = await file.readAsString();
    try {
      final raw = jsonDecode(json) as Map<String, dynamic>;
      await _db.transaction(() => _restore(raw));
    } on FormatException {
      throw const AppError.validation(message: 'ملف النسخة الاحتياطية غير صالح.');
    } on TypeError {
      throw const AppError.validation(message: 'بيانات النسخة الاحتياطية ناقصة أو غير صالحة.');
    } on Exception {
      throw const AppError.database(message: 'تعذرت استعادة النسخة الاحتياطية. لم تتغير البيانات.');
    }
  }

  Future<void> _restore(Map<String, dynamic> rawJson) async {
    final data = BackupData.fromJson(rawJson);

    // Backward compatibility: a backup made before v4 (Sprint 2) has no
    // 'sessionAttendances' key at all — its attendance data lives as a
    // literal 'attendanceStatus' field on each session instead (the
    // column Sessions used to have). Recover it from the raw JSON so
    // restoring an old backup doesn't silently drop attendance data.
    final legacyAttendances = <({int sessionId, int studentId, String status})>[];
    if (rawJson['sessionAttendances'] == null) {
      for (final raw in (rawJson['sessions'] as List? ?? const [])) {
        final s = raw as Map<String, dynamic>;
        final legacyStatus = s['attendanceStatus'] as String?;
        final studentId = s['studentId'] as int?;
        if (legacyStatus != null && studentId != null) {
          legacyAttendances.add((sessionId: s['id'] as int, studentId: studentId, status: legacyStatus));
        }
      }
    }

    // القسم ح.14 (v10): قبل هذا التحديث كان تقييم المراجعة مخزَّناً على
    // مستوى الجلسة كلها (SessionEvaluation.revision*Score)، لا على صفّ
    // المراجعة نفسه. نسخة احتياطية أُخذت قبل v10 تحمل هذه الدرجات في
    // مصفوفة 'evaluations' مربوطة بـsessionId — لا في صفّ المراجعة
    // المقابل في 'revisions' (الذي لن يحمل هذه المفاتيح إطلاقاً). خريطة
    // sessionId → درجات مراجعة قديمة، تُطبَّق أدناه عند الاستعادة على أول
    // مراجعة لكل جلسة (كانت مراجعة واحدة بالضبط لكل جلسة وقتها).
    final legacyRevisionScoresBySession = <int, ({double mem, double tajweed, double fluency, double accuracy})>{};
    for (final raw in (rawJson['evaluations'] as List? ?? const [])) {
      final e = raw as Map<String, dynamic>;
      if (!e.containsKey('revisionMemorizationScore')) continue;
      final sessionId = e['sessionId'] as int;
      legacyRevisionScoresBySession[sessionId] = (
        mem: (e['revisionMemorizationScore'] as num?)?.toDouble() ?? 0.0,
        tajweed: (e['revisionTajweedScore'] as num?)?.toDouble() ?? 0.0,
        fluency: (e['revisionFluencyScore'] as num?)?.toDouble() ?? 0.0,
        accuracy: (e['revisionAccuracyScore'] as num?)?.toDouble() ?? 0.0,
      );
    }

    // Clear all data (respect FK constraints - delete in reverse dependency order)
    await _db.delete(_db.scheduleExceptions).go();
    await _db.delete(_db.groupScheduleSlots).go();
    await _db.delete(_db.groupMembers).go();
    await _db.delete(_db.sessionEvaluations).go();
    await _db.delete(_db.sessionRevisions).go();
    await _db.delete(_db.sessionMemorizations).go();
    // Sprint 2 (v4): session_attendances references sessions — must be
    // cleared before sessions itself or the FK constraint below rejects it.
    await _db.delete(_db.sessionAttendances).go();
    await _db.delete(_db.memorizedRanges).go();
    await _db.delete(_db.juzQuarterProgress).go();
    await _db.delete(_db.goals).go();
    await _db.delete(_db.schedules).go();
    await _db.delete(_db.sessions).go();
    await _db.delete(_db.groups).go();
    await _db.delete(_db.students).go();
    await _db.delete(_db.juzSurahRanges).go();
    await _db.delete(_db.users).go();

    // Restore in order (respect FKs)
    for (final u in data.users) {
      await _db.into(_db.users).insert(UsersCompanion(
        id: Value(u.id),
        username: Value(u.username),
        passwordHash: Value(u.passwordHash),
        fullName: Value(u.fullName),
        role: Value(u.role),
        cloudUserId: Value(u.cloudUserId),
        createdAt: Value(u.createdAt),
      ));
    }
    // Static reference rows may already have dependents outside the backup.
    final existing = (await _surahDao.getAll()).map((row) => row.id).toSet();
    for (final surah in data.surahs) {
      if (!existing.contains(surah.id)) {
        await _db.into(_db.surahs).insertOnConflictUpdate(surah);
      }
    }
    for (final r in data.juzRanges) {
      await _db.into(_db.juzSurahRanges).insert(JuzSurahRangesCompanion(
        id: Value(r.id),
        juzNumber: Value(r.juzNumber),
        surahId: Value(r.surahId),
        fromAyah: Value(r.fromAyah),
        toAyah: Value(r.toAyah),
      ));
    }
    for (final s in data.students) {
      await _db.into(_db.students).insert(StudentsCompanion(
        id: Value(s.id),
        fullName: Value(s.fullName),
        age: Value(s.age),
        phone: Value(s.phone),
        address: Value(s.address),
        parentName: Value(s.parentName),
        parentPhone: Value(s.parentPhone),
        currentSurahId: Value(s.currentSurahId),
        lastCompletedSurahId: Value(s.lastCompletedSurahId),
        totalCompletedJuz: Value(s.totalCompletedJuz),
        level: Value(s.level),
        cloudStudentId: Value(s.cloudStudentId),
        cloudLinkId: Value(s.cloudLinkId),
        createdAt: Value(s.createdAt),
      ));
    }
    for (final group in data.groups) {
      await _db.into(_db.groups).insert(group);
    }
    // Legacy exports included session group IDs but omitted the parent rows.
    if (rawJson['backupFormatVersion'] != 2) {
      final known = data.groups.map((group) => group.id).toSet();
      for (final session in data.sessions) {
        final id = session.groupId;
        if (id != null && known.add(id)) {
          await _db.into(_db.groups).insert(GroupsCompanion.insert(
            id: Value(id),
            name: 'مجموعة مستعادة رقم $id',
          ));
        }
      }
    }
    await _db.batch((batch) {
      batch.insertAll(_db.groupMembers, data.groupMembers);
      batch.insertAll(_db.groupScheduleSlots, data.groupScheduleSlots);
      batch.insertAll(_db.scheduleExceptions, data.scheduleExceptions);
      batch.insertAll(_db.juzQuarterProgress, data.juzQuarterProgress);
    });
    for (final s in data.sessions) {
      await _db.into(_db.sessions).insert(SessionsCompanion(
        id: Value(s.id),
        studentId: Value(s.studentId),
        groupId: Value(s.groupId),
        sessionType: Value(s.sessionType),
        occurrenceDate: Value(s.occurrenceDate),
        date: Value(s.date),
        time: Value(s.time),
        notes: Value(s.notes),
        onlineSubmissionId: Value(s.onlineSubmissionId),
        source: Value(s.source),
        createdAt: Value(s.createdAt),
      ));
    }
    for (final a in data.sessionAttendances) {
      await _db.into(_db.sessionAttendances).insert(SessionAttendancesCompanion(
        id: Value(a.id),
        sessionId: Value(a.sessionId),
        studentId: Value(a.studentId),
        attendanceStatus: Value(a.attendanceStatus),
        memorizationSurahId: Value(a.memorizationSurahId),
        memorizationFromAyah: Value(a.memorizationFromAyah),
        memorizationToAyah: Value(a.memorizationToAyah),
        revisionSurahId: Value(a.revisionSurahId),
        revisionFromAyah: Value(a.revisionFromAyah),
        revisionToAyah: Value(a.revisionToAyah),
        memorizationScore: Value(a.memorizationScore),
        tajweedScore: Value(a.tajweedScore),
        fluencyScore: Value(a.fluencyScore),
        accuracyScore: Value(a.accuracyScore),
        revisionMemorizationScore: Value(a.revisionMemorizationScore),
        revisionTajweedScore: Value(a.revisionTajweedScore),
        revisionFluencyScore: Value(a.revisionFluencyScore),
        revisionAccuracyScore: Value(a.revisionAccuracyScore),
        notes: Value(a.notes),
        recitationOutcome: Value(a.recitationOutcome),
        createdAt: Value(a.createdAt),
      ));
    }
    for (final legacy in legacyAttendances) {
      await _db.into(_db.sessionAttendances).insert(SessionAttendancesCompanion.insert(
        sessionId: legacy.sessionId,
        studentId: legacy.studentId,
        attendanceStatus: Value(legacy.status),
      ));
    }
    // The legacy backup array carries order without adding v11 JSON fields.
    final nextOrder = <int, int>{};
    for (final m in data.memorizations) {
      final order = nextOrder[m.sessionId] ?? 0;
      nextOrder[m.sessionId] = order + 1;
      await _db.into(_db.sessionMemorizations).insert(SessionMemorizationsCompanion(
        id: Value(m.id),
        sessionId: Value(m.sessionId),
        sortOrder: Value(order),
        surahId: Value(m.surahId),
        fromAyah: Value(m.fromAyah),
        toAyah: Value(m.toAyah),
        isFullSurah: Value(m.isFullSurah),
      ));
    }
    // القسم ح.14 (v10): سجن sessionId اللي درجات مراجعته القديمة (من
    // خريطة legacyRevisionScoresBySession أعلاه) اتطبّقت بالفعل — نسخة
    // احتياطية قديمة كانت مراجعة واحدة بالضبط لكل جلسة، فالتطبيق مرة
    // واحدة فقط لأول صفّ مراجعة يخصّ كل جلسة كافٍ ولا يكرّر الدرجات لو
    // (لأي سبب) وُجد أكثر من صفّ لنفس sessionId في نسخة قديمة فعلاً.
    final legacyRevisionScoresApplied = <int>{};
    for (final r in data.revisions) {
      final legacy = legacyRevisionScoresApplied.add(r.sessionId) ? legacyRevisionScoresBySession[r.sessionId] : null;
      await _db.into(_db.sessionRevisions).insert(SessionRevisionsCompanion(
        id: Value(r.id),
        sessionId: Value(r.sessionId),
        surahId: Value(r.surahId),
        fromAyah: Value(r.fromAyah),
        toAyah: Value(r.toAyah),
        label: Value(r.label),
        isFullSurah: Value(r.isFullSurah),
        sortOrder: Value(r.sortOrder),
        memorizationScore: Value(legacy?.mem ?? r.memorizationScore),
        tajweedScore: Value(legacy?.tajweed ?? r.tajweedScore),
        fluencyScore: Value(legacy?.fluency ?? r.fluencyScore),
        accuracyScore: Value(legacy?.accuracy ?? r.accuracyScore),
      ));
    }
    for (final e in data.evaluations) {
      await _db.into(_db.sessionEvaluations).insert(SessionEvaluationsCompanion(
        id: Value(e.id),
        sessionId: Value(e.sessionId),
        memorizationScore: Value(e.memorizationScore),
        tajweedScore: Value(e.tajweedScore),
        fluencyScore: Value(e.fluencyScore),
        accuracyScore: Value(e.accuracyScore),
      ));
    }
    for (final s in data.schedules) {
      await _db.into(_db.schedules).insert(SchedulesCompanion(
        id: Value(s.id),
        studentId: Value(s.studentId),
        date: Value(s.date),
        time: Value(s.time),
        memorizationSurahId: Value(s.memorizationSurahId),
        memorizationFromAyah: Value(s.memorizationFromAyah),
        memorizationToAyah: Value(s.memorizationToAyah),
        revisionSurahId: Value(s.revisionSurahId),
        revisionFromAyah: Value(s.revisionFromAyah),
        revisionToAyah: Value(s.revisionToAyah),
        isCompleted: Value(s.isCompleted),
        createdAt: Value(s.createdAt),
      ));
    }
    for (final g in data.goals) {
      await _db.into(_db.goals).insert(GoalsCompanion(
        id: Value(g.id),
        studentId: Value(g.studentId),
        title: Value(g.title),
        goalType: Value(g.goalType),
        targetSurahId: Value(g.targetSurahId),
        targetJuzNumber: Value(g.targetJuzNumber),
        startDate: Value(g.startDate),
        targetDate: Value(g.targetDate),
        status: Value(g.status),
        createdAt: Value(g.createdAt),
      ));
    }
    for (final r in data.memorizedRanges) {
      await _db.into(_db.memorizedRanges).insert(MemorizedRangesCompanion(
        id: Value(r.id),
        studentId: Value(r.studentId),
        surahId: Value(r.surahId),
        fromAyah: Value(r.fromAyah),
        toAyah: Value(r.toAyah),
        status: Value(r.status),
        revisionCycleDays: Value(r.revisionCycleDays),
        lastRevisedAt: Value(r.lastRevisedAt),
        nextReviewDate: Value(r.nextReviewDate),
        createdAt: Value(r.createdAt),
        updatedAt: Value(r.updatedAt),
      ));
    }
  }

  Future<List<SessionRevision>> _getAllRevisions() async {
    final sessions = await _sessionDao.getAll();
    final result = <SessionRevision>[];
    for (final s in sessions) {
      result.addAll(await _sessionDao.getRevisionsBySession(s.id));
    }
    return result;
  }

  Future<List<SessionEvaluation>> _getAllEvaluations() async {
    final sessions = await _sessionDao.getAll();
    final result = <SessionEvaluation>[];
    for (final s in sessions) {
      final eval = await _sessionDao.getEvaluationBySession(s.id);
      if (eval != null) result.add(eval);
    }
    return result;
  }
}

class BackupData {
  final List<Group> groups;
  final List<GroupMember> groupMembers;
  final List<GroupScheduleSlot> groupScheduleSlots;
  final List<ScheduleException> scheduleExceptions;
  final List<JuzQuarterProgressData> juzQuarterProgress;
  final List<User> users;
  final List<Surah> surahs;
  final List<JuzSurahRange> juzRanges;
  final List<Student> students;
  final List<Session> sessions;
  final List<SessionAttendance> sessionAttendances;
  final List<SessionMemorization> memorizations;
  final List<SessionRevision> revisions;
  final List<SessionEvaluation> evaluations;
  final List<Schedule> schedules;
  final List<Goal> goals;
  final List<MemorizedRange> memorizedRanges;

  BackupData({
    required this.groups,
    required this.groupMembers,
    required this.groupScheduleSlots,
    required this.scheduleExceptions,
    required this.juzQuarterProgress,
    required this.users,
    required this.surahs,
    required this.juzRanges,
    required this.students,
    required this.sessions,
    required this.sessionAttendances,
    required this.memorizations,
    required this.revisions,
    required this.evaluations,
    required this.schedules,
    required this.goals,
    required this.memorizedRanges,
  });

  Map<String, dynamic> toJson() => {
        'backupFormatVersion': 2,
        'groups': groups.map((row) => row.toJson()).toList(),
        'groupMembers': groupMembers.map((row) => row.toJson()).toList(),
        'groupScheduleSlots': groupScheduleSlots.map((row) => row.toJson()).toList(),
        'scheduleExceptions': scheduleExceptions.map((row) => row.toJson()).toList(),
        'juzQuarterProgress': juzQuarterProgress.map((row) => row.toJson()).toList(),
        'users': users.map((e) => _userToJson(e)).toList(),
        'surahs': surahs.map((e) => _surahToJson(e)).toList(),
        'juzRanges': juzRanges.map((e) => _juzRangeToJson(e)).toList(),
        'students': students.map((e) => _studentToJson(e)).toList(),
        'sessions': sessions.map((e) => _sessionToJson(e)).toList(),
        'sessionAttendances': sessionAttendances.map((e) => _sessionAttendanceToJson(e)).toList(),
        'memorizations': memorizations.map((e) => _memorizationToJson(e)).toList(),
        'revisions': revisions.map((e) => _revisionToJson(e)).toList(),
        'evaluations': evaluations.map((e) => _evaluationToJson(e)).toList(),
        'schedules': schedules.map((e) => _scheduleToJson(e)).toList(),
        'goals': goals.map((e) => _goalToJson(e)).toList(),
        'memorizedRanges': memorizedRanges.map((e) => _memRangeToJson(e)).toList(),
      };

  factory BackupData.fromJson(Map<String, dynamic> json) {
    final version = json['backupFormatVersion'];
    if (json.containsKey('backupFormatVersion') && version != 1 && version != 2) {
      throw const FormatException('Unsupported backup format');
    }
    List<T> rows<T>(String key, T Function(Map<String, dynamic>) decode) {
      if (version != 2 && !json.containsKey(key)) return [];
      return (json[key] as List).cast<Map<String, dynamic>>().map(decode).toList();
    }

    return BackupData(
        groups: rows('groups', Group.fromJson),
        groupMembers: rows('groupMembers', GroupMember.fromJson),
        groupScheduleSlots: rows('groupScheduleSlots', GroupScheduleSlot.fromJson),
        scheduleExceptions: rows('scheduleExceptions', ScheduleException.fromJson),
        juzQuarterProgress: rows('juzQuarterProgress', JuzQuarterProgressData.fromJson),
        users: (json['users'] as List).map((e) => _userFromJson(e)).toList(),
        surahs: (json['surahs'] as List).map((e) => _surahFromJson(e)).toList(),
        juzRanges:
            (json['juzRanges'] as List).map((e) => _juzRangeFromJson(e)).toList(),
        students:
            (json['students'] as List).map((e) => _studentFromJson(e)).toList(),
        sessions:
            (json['sessions'] as List).map((e) => _sessionFromJson(e)).toList(),
        sessionAttendances: rows('sessionAttendances', _sessionAttendanceFromJson),
        memorizations: (json['memorizations'] as List)
            .map((e) => _memorizationFromJson(e))
            .toList(),
        revisions: (json['revisions'] as List)
            .map((e) => _revisionFromJson(e))
            .toList(),
        evaluations: (json['evaluations'] as List)
            .map((e) => _evaluationFromJson(e))
            .toList(),
        schedules:
            (json['schedules'] as List).map((e) => _scheduleFromJson(e)).toList(),
        goals: (json['goals'] as List).map((e) => _goalFromJson(e)).toList(),
        memorizedRanges: (json['memorizedRanges'] as List)
            .map((e) => _memRangeFromJson(e))
            .toList(),
      );
  }

  // ---- Users ----
  static Map<String, dynamic> _userToJson(User e) => {
        'id': e.id,
        'username': e.username,
        'passwordHash': e.passwordHash,
        'fullName': e.fullName,
        'role': e.role,
        if (e.cloudUserId != null) 'cloudUserId': e.cloudUserId,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static User _userFromJson(Map<String, dynamic> m) => User(
        id: m['id'] as int,
        username: m['username'] as String,
        passwordHash: m['passwordHash'] as String,
        fullName: m['fullName'] as String,
        role: m['role'] as String,
        cloudUserId: m['cloudUserId'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- Surahs ----
  static Map<String, dynamic> _surahToJson(Surah e) => {
        'id': e.id,
        'number': e.number,
        'name': e.name,
        'ayahCount': e.ayahCount,
      };
  static Surah _surahFromJson(Map<String, dynamic> m) => Surah(
        id: m['id'] as int,
        number: m['number'] as int,
        name: m['name'] as String,
        ayahCount: m['ayahCount'] as int,
      );

  // ---- JuzSurahRange ----
  static Map<String, dynamic> _juzRangeToJson(JuzSurahRange e) => {
        'id': e.id,
        'juzNumber': e.juzNumber,
        'surahId': e.surahId,
        'fromAyah': e.fromAyah,
        'toAyah': e.toAyah,
      };
  static JuzSurahRange _juzRangeFromJson(Map<String, dynamic> m) => JuzSurahRange(
        id: m['id'] as int,
        juzNumber: m['juzNumber'] as int,
        surahId: m['surahId'] as int,
        fromAyah: m['fromAyah'] as int,
        toAyah: m['toAyah'] as int,
      );

  // ---- Student ----
  static Map<String, dynamic> _studentToJson(Student e) => {
        'id': e.id,
        'fullName': e.fullName,
        'age': e.age,
        'phone': e.phone,
        'address': e.address,
        'parentName': e.parentName,
        'parentPhone': e.parentPhone,
        'currentSurahId': e.currentSurahId,
        'lastCompletedSurahId': e.lastCompletedSurahId,
        'totalCompletedJuz': e.totalCompletedJuz,
        'level': e.level,
        if (e.cloudStudentId != null) 'cloudStudentId': e.cloudStudentId,
        if (e.cloudLinkId != null) 'cloudLinkId': e.cloudLinkId,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static Student _studentFromJson(Map<String, dynamic> m) => Student(
        id: m['id'] as int,
        fullName: m['fullName'] as String,
        age: m['age'] as int,
        phone: m['phone'] as String,
        address: m['address'] as String,
        parentName: m['parentName'] as String?,
        parentPhone: m['parentPhone'] as String?,
        currentSurahId: m['currentSurahId'] as int?,
        lastCompletedSurahId: m['lastCompletedSurahId'] as int?,
        totalCompletedJuz: m['totalCompletedJuz'] as int,
        level: m['level'] as String,
        cloudStudentId: m['cloudStudentId'] as String?,
        cloudLinkId: m['cloudLinkId'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- Session ----
  // attendanceStatus removed from this table in v4 (Sprint 2) — see
  // SessionAttendance below. groupId/sessionType/occurrenceDate added
  // then too; restore() falls back sensibly if they're absent from an
  // older backup file (see _sessionFromJson).
  static Map<String, dynamic> _sessionToJson(Session e) => {
        'id': e.id,
        'studentId': e.studentId,
        'groupId': e.groupId,
        'sessionType': e.sessionType,
        'occurrenceDate': e.occurrenceDate?.toIso8601String(),
        'date': e.date.toIso8601String(),
        'time': e.time,
        'notes': e.notes,
        if (e.onlineSubmissionId != null)
          'onlineSubmissionId': e.onlineSubmissionId,
        if (e.source != 'local') 'source': e.source,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static Session _sessionFromJson(Map<String, dynamic> m) => Session(
        source: (m['source'] as String?) ?? 'local',
        onlineSubmissionId: m['onlineSubmissionId'] as String?,
        id: m['id'] as int,
        studentId: m['studentId'] as int?,
        groupId: m['groupId'] as int?,
        sessionType: m['sessionType'] as String? ?? 'فردي',
        occurrenceDate: m['occurrenceDate'] == null ? null : DateTime.parse(m['occurrenceDate'] as String),
        date: DateTime.parse(m['date'] as String),
        time: m['time'] as String,
        notes: m['notes'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- SessionAttendance ----
  // v5 (item 3.4) added the recitation fields below. A backup file made
  // before v5 simply won't have these keys — `fromJson` treats every one
  // of them as optional/nullable so restoring an old file still works
  // (matching the legacy-attendance-status handling already in restore()).
  static Map<String, dynamic> _sessionAttendanceToJson(SessionAttendance e) => {
        'id': e.id,
        'sessionId': e.sessionId,
        'studentId': e.studentId,
        'attendanceStatus': e.attendanceStatus,
        'memorizationSurahId': e.memorizationSurahId,
        'memorizationFromAyah': e.memorizationFromAyah,
        'memorizationToAyah': e.memorizationToAyah,
        'revisionSurahId': e.revisionSurahId,
        'revisionFromAyah': e.revisionFromAyah,
        'revisionToAyah': e.revisionToAyah,
        'memorizationScore': e.memorizationScore,
        'tajweedScore': e.tajweedScore,
        'fluencyScore': e.fluencyScore,
        'accuracyScore': e.accuracyScore,
        'revisionMemorizationScore': e.revisionMemorizationScore,
        'revisionTajweedScore': e.revisionTajweedScore,
        'revisionFluencyScore': e.revisionFluencyScore,
        'revisionAccuracyScore': e.revisionAccuracyScore,
        'notes': e.notes,
        'recitationOutcome': e.recitationOutcome,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static SessionAttendance _sessionAttendanceFromJson(Map<String, dynamic> m) => SessionAttendance(
        id: m['id'] as int,
        sessionId: m['sessionId'] as int,
        studentId: m['studentId'] as int,
        attendanceStatus: m['attendanceStatus'] as String,
        memorizationSurahId: m['memorizationSurahId'] as int?,
        memorizationFromAyah: m['memorizationFromAyah'] as int?,
        memorizationToAyah: m['memorizationToAyah'] as int?,
        revisionSurahId: m['revisionSurahId'] as int?,
        revisionFromAyah: m['revisionFromAyah'] as int?,
        revisionToAyah: m['revisionToAyah'] as int?,
        memorizationScore: (m['memorizationScore'] as num?)?.toDouble() ?? 0.0,
        tajweedScore: (m['tajweedScore'] as num?)?.toDouble() ?? 0.0,
        fluencyScore: (m['fluencyScore'] as num?)?.toDouble() ?? 0.0,
        accuracyScore: (m['accuracyScore'] as num?)?.toDouble() ?? 0.0,
        // v8 (القسم ح.12): نسخ احتياطية أقدم لن تحتوي هذه المفاتيح.
        revisionMemorizationScore: (m['revisionMemorizationScore'] as num?)?.toDouble() ?? 0.0,
        revisionTajweedScore: (m['revisionTajweedScore'] as num?)?.toDouble() ?? 0.0,
        revisionFluencyScore: (m['revisionFluencyScore'] as num?)?.toDouble() ?? 0.0,
        revisionAccuracyScore: (m['revisionAccuracyScore'] as num?)?.toDouble() ?? 0.0,
        notes: m['notes'] as String?,
        // v7 (القسم ح.6): كان مفقوداً من هذا التسلسل منذ إضافته — إصلاح
        // عرَضي هنا بما أن هذا القسم بالذات قيد التعديل الآن لأجل v8.
        recitationOutcome: m['recitationOutcome'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- SessionMemorization ----
  static Map<String, dynamic> _memorizationToJson(SessionMemorization e) => {
        'id': e.id,
        'sessionId': e.sessionId,
        'surahId': e.surahId,
        'fromAyah': e.fromAyah,
        'toAyah': e.toAyah,
        'isFullSurah': e.isFullSurah,
      };
  static SessionMemorization _memorizationFromJson(Map<String, dynamic> m) =>
      SessionMemorization(
        sortOrder: 0,
        id: m['id'] as int,
        sessionId: m['sessionId'] as int,
        surahId: m['surahId'] as int,
        fromAyah: m['fromAyah'] as int,
        toAyah: m['toAyah'] as int,
        // القسم ح.14 (v10): غائب من نسخ احتياطية أقدم.
        isFullSurah: m['isFullSurah'] as bool? ?? false,
      );

  // ---- SessionRevision ----
  // القسم ح.14 (v10): مراجعات متعددة لكل جلسة، كل واحدة بتسميتها
  // ("قريبة"/"بعيدة"/…) وتقييمها المستقلّ (كانت هذه الدرجات على
  // SessionEvaluation قبل هذا التحديث — راجع _evaluationToJson أسفله).
  static Map<String, dynamic> _revisionToJson(SessionRevision e) => {
        'id': e.id,
        'sessionId': e.sessionId,
        'surahId': e.surahId,
        'fromAyah': e.fromAyah,
        'toAyah': e.toAyah,
        'label': e.label,
        'isFullSurah': e.isFullSurah,
        'sortOrder': e.sortOrder,
        'memorizationScore': e.memorizationScore,
        'tajweedScore': e.tajweedScore,
        'fluencyScore': e.fluencyScore,
        'accuracyScore': e.accuracyScore,
      };
  static SessionRevision _revisionFromJson(Map<String, dynamic> m) =>
      SessionRevision(
        id: m['id'] as int,
        sessionId: m['sessionId'] as int,
        surahId: m['surahId'] as int,
        fromAyah: m['fromAyah'] as int,
        toAyah: m['toAyah'] as int,
        // كل الحقول التالية غائبة من نسخ احتياطية أُخذت قبل v10 — نفس
        // القيم الافتراضية الحقيقية على الأعمدة. الدرجات القديمة نفسها
        // كانت مخزَّنة على مستوى الجلسة (SessionEvaluation.revision*Score)
        // لا هنا — `BackupService.restore()` يطبّقها بعد هذا التحويل عبر
        // خريطة sessionId، راجع `legacyRevisionScoresBySession`.
        label: m['label'] as String? ?? 'مراجعة',
        isFullSurah: m['isFullSurah'] as bool? ?? false,
        sortOrder: m['sortOrder'] as int? ?? 0,
        memorizationScore: (m['memorizationScore'] as num?)?.toDouble() ?? 0.0,
        tajweedScore: (m['tajweedScore'] as num?)?.toDouble() ?? 0.0,
        fluencyScore: (m['fluencyScore'] as num?)?.toDouble() ?? 0.0,
        accuracyScore: (m['accuracyScore'] as num?)?.toDouble() ?? 0.0,
      );

  // ---- SessionEvaluation ----
  // تقييم الحفظ الجديد فقط منذ v10 — تقييم المراجعة انتقل إلى
  // SessionRevision نفسها (راجع _revisionToJson أعلاه).
  static Map<String, dynamic> _evaluationToJson(SessionEvaluation e) => {
        'id': e.id,
        'sessionId': e.sessionId,
        'memorizationScore': e.memorizationScore,
        'tajweedScore': e.tajweedScore,
        'fluencyScore': e.fluencyScore,
        'accuracyScore': e.accuracyScore,
      };
  static SessionEvaluation _evaluationFromJson(Map<String, dynamic> m) =>
      SessionEvaluation(
        id: m['id'] as int,
        sessionId: m['sessionId'] as int,
        memorizationScore: (m['memorizationScore'] as num).toDouble(),
        tajweedScore: (m['tajweedScore'] as num).toDouble(),
        fluencyScore: (m['fluencyScore'] as num).toDouble(),
        accuracyScore: (m['accuracyScore'] as num).toDouble(),
      );

  // ---- Schedule ----
  static Map<String, dynamic> _scheduleToJson(Schedule e) => {
        'id': e.id,
        'studentId': e.studentId,
        'date': e.date.toIso8601String(),
        'time': e.time,
        'memorizationSurahId': e.memorizationSurahId,
        'memorizationFromAyah': e.memorizationFromAyah,
        'memorizationToAyah': e.memorizationToAyah,
        'revisionSurahId': e.revisionSurahId,
        'revisionFromAyah': e.revisionFromAyah,
        'revisionToAyah': e.revisionToAyah,
        'isCompleted': e.isCompleted,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static Schedule _scheduleFromJson(Map<String, dynamic> m) => Schedule(
        id: m['id'] as int,
        studentId: m['studentId'] as int,
        date: DateTime.parse(m['date'] as String),
        time: m['time'] as String,
        memorizationSurahId: m['memorizationSurahId'] as int?,
        memorizationFromAyah: m['memorizationFromAyah'] as int?,
        memorizationToAyah: m['memorizationToAyah'] as int?,
        revisionSurahId: m['revisionSurahId'] as int?,
        revisionFromAyah: m['revisionFromAyah'] as int?,
        revisionToAyah: m['revisionToAyah'] as int?,
        isCompleted: m['isCompleted'] as bool,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- Goal ----
  static Map<String, dynamic> _goalToJson(Goal e) => {
        'id': e.id,
        'studentId': e.studentId,
        'title': e.title,
        'goalType': e.goalType,
        'targetSurahId': e.targetSurahId,
        'targetJuzNumber': e.targetJuzNumber,
        'startDate': e.startDate.toIso8601String(),
        'targetDate': e.targetDate?.toIso8601String(),
        'status': e.status,
        'createdAt': e.createdAt.toIso8601String(),
      };
  static Goal _goalFromJson(Map<String, dynamic> m) => Goal(
        id: m['id'] as int,
        studentId: m['studentId'] as int,
        title: m['title'] as String,
        goalType: m['goalType'] as String,
        targetSurahId: m['targetSurahId'] as int?,
        targetJuzNumber: m['targetJuzNumber'] as int?,
        startDate: DateTime.parse(m['startDate'] as String),
        targetDate: m['targetDate'] != null
            ? DateTime.parse(m['targetDate'] as String)
            : null,
        status: m['status'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  // ---- MemorizedRange ----
  static Map<String, dynamic> _memRangeToJson(MemorizedRange e) => {
        'id': e.id,
        'studentId': e.studentId,
        'surahId': e.surahId,
        'fromAyah': e.fromAyah,
        'toAyah': e.toAyah,
        'status': e.status,
        'revisionCycleDays': e.revisionCycleDays,
        'lastRevisedAt': e.lastRevisedAt?.toIso8601String(),
        'nextReviewDate': e.nextReviewDate?.toIso8601String(),
        'createdAt': e.createdAt.toIso8601String(),
        'updatedAt': e.updatedAt.toIso8601String(),
      };
  static MemorizedRange _memRangeFromJson(Map<String, dynamic> m) =>
      MemorizedRange(
        id: m['id'] as int,
        studentId: m['studentId'] as int,
        surahId: m['surahId'] as int,
        fromAyah: m['fromAyah'] as int,
        toAyah: m['toAyah'] as int,
        status: m['status'] as String,
        revisionCycleDays: m['revisionCycleDays'] as int,
        lastRevisedAt: m['lastRevisedAt'] != null
            ? DateTime.parse(m['lastRevisedAt'] as String)
            : null,
        nextReviewDate: m['nextReviewDate'] != null
            ? DateTime.parse(m['nextReviewDate'] as String)
            : null,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );
}
