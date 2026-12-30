import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_assignment.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/student_badge.dart';
import 'package:quran_mobile/features/online/dashboard/data/home_snapshot_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuranPortion _portion() => const QuranPortion(
      recitationType: RecitationType.newMemorization,
      selectionMode: SelectionMode.fullSurah,
      portionLabelAr: 'سورة الفاتحة كاملة',
      segments: [
        QuranSegment(
          segmentOrder: 1,
          surahId: 1,
          fromAyah: 1,
          toAyah: 7,
          isFullSurah: true,
        ),
      ],
    );

RecitationSubmission _submission(String id) => RecitationSubmission(
      id: id,
      clientSubmissionId: 'client-$id',
      studentId: 'student-1',
      teacherId: 'teacher-1',
      linkId: 'link-1',
      portion: _portion(),
      status: SubmissionStatus.submitted,
      audioStatus: AudioStatus.available,
      audioSizeBytes: 1024,
      audioDurationSec: 30,
      submittedAt: DateTime.utc(2026, 12, 30, 10, 0),
    );

RecitationAssignment _assignment(String id) => RecitationAssignment(
      id: id,
      teacherId: 'teacher-1',
      studentId: 'student-1',
      linkId: 'link-1',
      portion: _portion(),
      status: AssignmentStatus.assigned,
      createdAt: DateTime.utc(2026, 12, 30, 10, 0),
    );

StudentProfileSummary _summary(String name) => StudentProfileSummary(
      studentId: 'student-1',
      displayName: name,
      teacherId: 'teacher-1',
      teacherDisplayName: 'الشيخ أحمد',
      linkId: 'link-1',
      rank: 2,
      totalPeers: 10,
      streakDays: 5,
      longestStreakDays: 12,
      overallScore: 88.5,
      memorizedJuzCount: 7,
      totalEvaluatedCount: 14,
      badgeCount: 2,
      earnedBadges: const [],
      lockedStreakBadges: const [],
    );

void main() {
  const cache = HomeSnapshotCache();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('round-trips teacher inbox, assignments, student submissions and summary',
      () async {
    await cache.saveTeacherInbox('t-1', [_submission('sub-1')]);
    await cache.saveTeacherAssignments('t-1', [_assignment('a-1')]);
    await cache.saveStudentRecentSubmissions('s-1', [_submission('sub-2')]);
    await cache.saveStudentAssignments('s-1', [_assignment('a-2')]);
    await cache.saveStudentSummary('s-1', _summary('أحمد'));

    final inbox = await cache.loadTeacherInbox('t-1');
    final tAssignments = await cache.loadTeacherAssignments('t-1');
    final sSubs = await cache.loadStudentRecentSubmissions('s-1');
    final sAssignments = await cache.loadStudentAssignments('s-1');
    final summary = await cache.loadStudentSummary('s-1');

    expect(inbox?.single.id, 'sub-1');
    expect(tAssignments?.single.id, 'a-1');
    expect(sSubs?.single.id, 'sub-2');
    expect(sAssignments?.single.id, 'a-2');
    expect(summary?.displayName, 'أحمد');
    expect(summary?.streakDays, 5);
  });

  test('isolates cache entries strictly by userId', () async {
    await cache.saveTeacherInbox('teacher-a', [_submission('sub-a')]);
    await cache.saveStudentSummary('student-a', _summary('طالب أ'));

    expect(await cache.loadTeacherInbox('teacher-b'), isNull);
    expect(await cache.loadStudentSummary('student-b'), isNull);
    expect((await cache.loadTeacherInbox('teacher-a'))?.single.id, 'sub-a');
  });

  test('fails closed to null when stored JSON is corrupt', () async {
    SharedPreferences.setMockInitialValues({
      'samma3ly_cache_teacher_inbox_v1_t-1': '{not-valid-json',
      'samma3ly_cache_student_summary_v1_s-1': '[]',
    });

    expect(await cache.loadTeacherInbox('t-1'), isNull);
    expect(await cache.loadStudentSummary('s-1'), isNull);
  });

  test('clearAll removes all cached snapshots across users', () async {
    await cache.saveTeacherInbox('t-1', [_submission('sub-1')]);
    await cache.saveStudentSummary('s-1', _summary('أحمد'));
    await cache.saveStudentAssignments('s-1', [_assignment('a-1')]);

    await cache.clearAll();

    expect(await cache.loadTeacherInbox('t-1'), isNull);
    expect(await cache.loadStudentSummary('s-1'), isNull);
    expect(await cache.loadStudentAssignments('s-1'), isNull);
  });
}
