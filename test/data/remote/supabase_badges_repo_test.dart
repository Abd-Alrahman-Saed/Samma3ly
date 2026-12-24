import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/remote/supabase_badges_repo.dart';
import 'package:quran_mobile/data/remote/supabase_error_mapper.dart';
import 'package:quran_mobile/data/remote/supabase_leaderboard_repo.dart';
import 'package:quran_mobile/domain/entities/online/online_notification.dart';
import 'package:quran_mobile/features/online/notifications/notification_deep_link.dart';

void main() {
  group('SupabaseBadgesRepo parsing & validation', () {
    test('parseProfileSummary parses earned, locked, next milestone and stats',
        () {
      final summary = SupabaseBadgesRepo.parseProfileSummary({
        'student_id': 's-1',
        'display_name': 'عمر',
        'teacher_id': 't-1',
        'teacher_display_name': 'الشيخ أحمد',
        'link_id': 'l-1',
        'rank': 1,
        'total_peers': 8,
        'streak_days': 5,
        'longest_streak_days': 12,
        'overall_score': 9.4,
        'memorized_juz_count': 10,
        'total_evaluated_count': 14,
        'badge_count': 2,
        'next_streak_milestone': {
          'code': 'streak_7',
          'title_ar': 'أسبوع من المواظبة',
          'description_ar': '7 أيام متتالية',
          'icon_key': 'flame_silver',
          'streak_threshold': 7,
          'days_remaining': 2,
        },
        'earned_badges': [
          {
            'id': 'b-1',
            'badge_code': 'award_tajweed_master',
            'kind': 'teacher_award',
            'title_ar': 'إتقان التجويد',
            'description_ar': 'وسام تقدير',
            'icon_key': 'mic_star',
            'streak_threshold': null,
            'awarded_by_name': 'الشيخ أحمد',
            'note_ar': 'أحسنت في أحكام المد',
            'earned_at': '2026-12-24T12:00:00Z',
          },
          {
            'id': 'b-2',
            'badge_code': 'streak_3',
            'kind': 'streak',
            'title_ar': 'بداية موفقة',
            'description_ar': '3 أيام متتالية',
            'icon_key': 'flame_bronze',
            'streak_threshold': 3,
            'awarded_by_name': null,
            'note_ar': null,
            'earned_at': '2026-12-22T12:00:00Z',
          },
        ],
        'locked_streak_badges': [
          {
            'code': 'streak_7',
            'kind': 'streak',
            'title_ar': 'أسبوع من المواظبة',
            'description_ar': '7 أيام متتالية',
            'icon_key': 'flame_silver',
            'streak_threshold': 7,
            'sort_order': 2,
          },
        ],
      });

      expect(summary.rank, 1);
      expect(summary.totalPeers, 8);
      expect(summary.streakDays, 5);
      expect(summary.longestStreakDays, 12);
      expect(summary.overallScore, 9.4);
      expect(summary.memorizedJuzCount, 10);
      expect(summary.badgeCount, 2);
      expect(summary.nextStreakMilestone?.code, 'streak_7');
      expect(summary.nextStreakMilestone?.daysRemaining, 2);
      expect(summary.earnedBadges, hasLength(2));
      expect(summary.earnedBadges.first.isTeacherAward, isTrue);
      expect(summary.earnedBadges.first.noteAr, 'أحسنت في أحكام المد');
      expect(summary.earnedBadges.last.isStreak, isTrue);
      expect(summary.lockedStreakBadges, hasLength(1));
      expect(summary.lockedStreakBadges.first.streakThreshold, 7);
    });

    test('awardStudentBadge rejects notes longer than 200 characters locally',
        () async {
      final repo = SupabaseBadgesRepo();
      await expectLater(
        repo.awardStudentBadge(
          studentId: 's-1',
          badgeCode: 'award_star_of_week',
          noteAr: 'أ' * 201,
        ),
        throwsA(isA<ValidationError>()),
      );
    });

    test('SupabaseErrorMapper maps INVALID_BADGE and INVALID_NOTE', () {
      expect(SupabaseErrorMapper.mapCode('INVALID_BADGE'), isA<ValidationError>());
      expect(SupabaseErrorMapper.mapCode('INVALID_NOTE'), isA<ValidationError>());
    });

    test('SupabaseLeaderboardRepo parses badge_count on entries', () {
      final lb = SupabaseLeaderboardRepo.parseLeaderboardResponse({
        'teacher_id': 't-1',
        'teacher_display_name': 'الشيخ أحمد',
        'generated_at': '2026-12-24T12:00:00Z',
        'entries': [
          {
            'rank': 1,
            'student_id': null,
            'display_name': 'عمر',
            'is_me': true,
            'streak_days': 7,
            'longest_streak_days': 14,
            'overall_score': 9.5,
            'memorized_juz_count': 12,
            'total_evaluated_count': 10,
            'badge_count': 4,
          },
        ],
      });
      expect(lb.entries.single.badgeCount, 4);
    });

    test('NotificationDeepLink maps badge_earned to /student/portfolio', () {
      expect(
        NotificationDeepLink.parseType('badge_earned'),
        NotificationEventType.badgeEarned,
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.badgeEarned,
          entityId: '11111111-1111-1111-1111-111111111111',
        ),
        '/student/portfolio',
      );
    });
  });
}
