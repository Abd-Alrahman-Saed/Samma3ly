import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/juz_quarter_progress_dao.dart';
import 'package:quran_mobile/data/local/database/daos/student_dao.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/domain/repositories/online/leaderboard_repository.dart';
import 'package:quran_mobile/domain/services/juz_quarter_progress_service.dart';
import 'package:quran_mobile/domain/services/online/memorized_juz_sync_service.dart';

class _FakeLeaderboardRepo implements LeaderboardRepository {
  final List<(String studentId, int juzCount)> calls = [];
  bool shouldThrow = false;

  @override
  Future<TeacherLeaderboard> fetchTeacherLeaderboard({String? teacherId}) {
    throw UnimplementedError();
  }

  @override
  Future<int> setStudentMemorizedJuz({
    required String studentId,
    required int juzCount,
  }) async {
    if (shouldThrow) {
      throw const AppError.network();
    }
    calls.add((studentId, juzCount));
    return juzCount;
  }
}

void main() {
  group('JuzQuarterProgressService.completedJuzCount', () {
    test('counts only juz with all 8 quarters completed', () {
      expect(JuzQuarterProgressService.completedJuzCount(const {}), 0);

      final partial = <(int, int)>{
        for (var q = 1; q <= 7; q++) (1, q),
      };
      expect(JuzQuarterProgressService.completedJuzCount(partial), 0);

      final twoCompleteAndOnePartial = <(int, int)>{
        for (var q = 1; q <= 8; q++) (1, q),
        for (var q = 1; q <= 8; q++) (30, q),
        (2, 1),
        (2, 2),
      };
      expect(
        JuzQuarterProgressService.completedJuzCount(twoCompleteAndOnePartial),
        2,
      );
    });
  });

  group('MemorizedJuzSyncService', () {
    late AppDatabase db;
    late StudentDao studentDao;
    late JuzQuarterProgressService quarterService;
    late _FakeLeaderboardRepo repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      studentDao = StudentDao(db);
      quarterService = JuzQuarterProgressService(JuzQuarterProgressDao(db));
      repo = _FakeLeaderboardRepo();
    });

    tearDown(() async {
      await db.close();
    });

    test('skips unlinked local student without calling repo', () async {
      final id = await studentDao.insert(
        StudentsCompanion.insert(
          fullName: 'طالب محلي',
          age: 12,
          phone: '',
          address: '',
          totalCompletedJuz: const Value(5),
        ),
      );
      final svc = MemorizedJuzSyncService(
        studentDao: studentDao,
        juzQuarterProgressService: quarterService,
        leaderboardRepo: repo,
        isTeacherAuthenticated: () => true,
      );

      final synced = await svc.syncForLocalStudent(id);
      expect(synced, isNull);
      expect(repo.calls, isEmpty);
    });

    test('skips when caller is not authenticated as teacher', () async {
      final id = await studentDao.insert(
        StudentsCompanion.insert(
          fullName: 'طالب مرتبط',
          age: 12,
          phone: '',
          address: '',
          totalCompletedJuz: const Value(4),
        ),
      );
      await studentDao.linkCloudStudent(
        localStudentId: id,
        cloudStudentId: 'cloud-s-1',
        cloudLinkId: 'link-1',
      );
      final svc = MemorizedJuzSyncService(
        studentDao: studentDao,
        juzQuarterProgressService: quarterService,
        leaderboardRepo: repo,
        isTeacherAuthenticated: () => false,
      );

      final synced = await svc.syncForLocalStudent(id);
      expect(synced, isNull);
      expect(repo.calls, isEmpty);
    });

    test('syncs max(completedJuzFromQuarters, totalCompletedJuz) to Supabase', () async {
      final id = await studentDao.insert(
        StudentsCompanion.insert(
          fullName: 'أحمد',
          age: 14,
          phone: '',
          address: '',
          totalCompletedJuz: const Value(2),
        ),
      );
      await studentDao.linkCloudStudent(
        localStudentId: id,
        cloudStudentId: 'cloud-s-1',
        cloudLinkId: 'link-1',
      );
      // Mark 3 full juz in JuzQuarterProgress (1, 2, 30) -> max(3, 2) = 3.
      for (final juz in [1, 2, 30]) {
        for (var q = 1; q <= 8; q++) {
          await quarterService.setQuarterCompleted(id, juz, q, true);
        }
      }

      final svc = MemorizedJuzSyncService(
        studentDao: studentDao,
        juzQuarterProgressService: quarterService,
        leaderboardRepo: repo,
        isTeacherAuthenticated: () => true,
      );

      final synced = await svc.syncForLocalStudent(id);
      expect(synced, 3);
      expect(repo.calls, [('cloud-s-1', 3)]);
    });

    test('swallows network/offline errors without throwing', () async {
      final id = await studentDao.insert(
        StudentsCompanion.insert(
          fullName: 'باسم',
          age: 15,
          phone: '',
          address: '',
          totalCompletedJuz: const Value(6),
        ),
      );
      await studentDao.linkCloudStudent(
        localStudentId: id,
        cloudStudentId: 'cloud-s-2',
        cloudLinkId: 'link-2',
      );
      repo.shouldThrow = true;

      final svc = MemorizedJuzSyncService(
        studentDao: studentDao,
        juzQuarterProgressService: quarterService,
        leaderboardRepo: repo,
        isTeacherAuthenticated: () => true,
      );

      final synced = await svc.syncForLocalStudent(id);
      expect(synced, isNull);
    });
  });
}
