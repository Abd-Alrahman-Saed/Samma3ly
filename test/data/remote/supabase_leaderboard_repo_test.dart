import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/remote/supabase_error_mapper.dart';
import 'package:quran_mobile/data/remote/supabase_leaderboard_repo.dart';

void main() {
  group('SupabaseLeaderboardRepo.parseLeaderboardResponse', () {
    test('parses teacher caller payload with studentId and nullable overallScore', () {
      final result = SupabaseLeaderboardRepo.parseLeaderboardResponse({
        'teacher_id': 't-1',
        'teacher_display_name': 'الشيخ أحمد',
        'generated_at': '2026-12-24T18:00:00Z',
        'entries': [
          {
            'rank': 1,
            'student_id': 's-1',
            'display_name': 'باسم',
            'is_me': false,
            'streak_days': 7,
            'longest_streak_days': 14,
            'overall_score': 9.4,
            'memorized_juz_count': 15,
            'total_evaluated_count': 12,
          },
          {
            'rank': 2,
            'student_id': 's-2',
            'display_name': 'داليا',
            'is_me': false,
            'streak_days': 0,
            'longest_streak_days': 3,
            'overall_score': null,
            'memorized_juz_count': 20,
            'total_evaluated_count': 0,
          },
        ],
      });

      expect(result.teacherId, 't-1');
      expect(result.teacherDisplayName, 'الشيخ أحمد');
      expect(result.entries, hasLength(2));
      expect(result.entries[0].rank, 1);
      expect(result.entries[0].studentId, 's-1');
      expect(result.entries[0].streakDays, 7);
      expect(result.entries[0].longestStreakDays, 14);
      expect(result.entries[0].overallScore, 9.4);
      expect(result.entries[0].memorizedJuzCount, 15);
      expect(result.entries[0].totalEvaluatedCount, 12);
      expect(result.entries[1].overallScore, isNull);
    });

    test('parses student caller payload with null studentId and isMe flag', () {
      final result = SupabaseLeaderboardRepo.parseLeaderboardResponse({
        'teacher_id': 't-1',
        'teacher_display_name': 'الشيخ أحمد',
        'generated_at': '2026-12-24T18:00:00Z',
        'entries': [
          {
            'rank': 1,
            'student_id': null,
            'display_name': 'أحمد',
            'is_me': true,
            'streak_days': 4,
            'longest_streak_days': 4,
            'overall_score': 9.0,
            'memorized_juz_count': 10,
            'total_evaluated_count': 5,
          },
        ],
      });

      expect(result.entries.single.studentId, isNull);
      expect(result.entries.single.isMe, isTrue);
    });
  });

  group('SupabaseLeaderboardRepo validation & error mapping', () {
    test('setStudentMemorizedJuz rejects out-of-range juz counts client-side', () async {
      final repo = SupabaseLeaderboardRepo();
      await expectLater(
        () => repo.setStudentMemorizedJuz(studentId: 's-1', juzCount: -1),
        throwsA(isA<ValidationError>()),
      );
      await expectLater(
        () => repo.setStudentMemorizedJuz(studentId: 's-1', juzCount: 31),
        throwsA(isA<ValidationError>()),
      );
    });

    test('SupabaseErrorMapper maps INVALID_JUZ_COUNT to ValidationError', () {
      final err = SupabaseErrorMapper.mapCode('INVALID_JUZ_COUNT');
      expect(err, isA<ValidationError>());
      expect((err as ValidationError).message, contains('30'));
    });
  });
}
