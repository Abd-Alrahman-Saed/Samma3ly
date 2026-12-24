import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/repositories/online/leaderboard_repository.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/features/online/relationships/screens/teacher_online_students_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakeLeaderboardRepo implements LeaderboardRepository {
  final List<(String studentId, int juzCount)> saved = [];

  @override
  Future<TeacherLeaderboard> fetchTeacherLeaderboard({String? teacherId}) {
    throw UnimplementedError();
  }

  @override
  Future<int> setStudentMemorizedJuz({
    required String studentId,
    required int juzCount,
  }) async {
    saved.add((studentId, juzCount));
    return juzCount;
  }
}

void main() {
  testWidgets(
      'TeacherOnlineStudentsScreen displays memorizedJuzCount and saves manual edits',
      (tester) async {
    final fakeRepo = _FakeLeaderboardRepo();
    const activeLink = TeacherStudentLink(
      id: 'link-1',
      teacherId: 'teacher-1',
      studentId: 'student-1',
      status: LinkStatus.active,
      studentDisplayName: 'أحمد علي',
      memorizedJuzCount: 7,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          teacherRelationshipsProvider.overrideWith(
            (ref) async => const TeacherRelationshipsState(
              activeLinks: [activeLink],
            ),
          ),
          leaderboardRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TeacherOnlineStudentsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أحمد علي'), findsOneWidget);
    expect(find.textContaining('محفوظ: 7 جزء'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit_juz_student-1')));
    await tester.pumpAndSettle();

    expect(find.text('7 / 30'), findsOneWidget);
    await tester.tap(find.byKey(const Key('juz_increment_btn')));
    await tester.tap(find.byKey(const Key('juz_increment_btn')));
    await tester.pumpAndSettle();
    expect(find.text('9 / 30'), findsOneWidget);

    await tester.tap(find.byKey(const Key('juz_save_btn')));
    await tester.pumpAndSettle();

    expect(fakeRepo.saved, [('student-1', 9)]);
  });
}
