import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/features/online/leaderboard/providers/leaderboard_provider.dart';
import 'package:quran_mobile/features/online/leaderboard/screens/leaderboard_screen.dart';

void main() {
  Widget wrap(Widget child, List<Override> overrides) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    );
  }

  group('LeaderboardScreen', () {
    testWidgets('renders podium, ranked list, metrics, and highlights is_me row',
        (tester) async {
      final leaderboard = TeacherLeaderboard(
        teacherId: 'teacher-1',
        teacherDisplayName: 'الشيخ أحمد',
        generatedAt: DateTime.utc(2026, 12, 24, 18),
        entries: const [
          LeaderboardEntry(
            rank: 1,
            displayName: 'باسم',
            isMe: false,
            streakDays: 10,
            longestStreakDays: 10,
            overallScore: 9.5,
            memorizedJuzCount: 15,
            totalEvaluatedCount: 8,
            badgeCount: 4,
          ),
          LeaderboardEntry(
            rank: 2,
            displayName: 'أحمد',
            isMe: true,
            streakDays: 4,
            longestStreakDays: 9,
            overallScore: 9.0,
            memorizedJuzCount: 10,
            totalEvaluatedCount: 6,
            badgeCount: 2,
          ),
          LeaderboardEntry(
            rank: 3,
            displayName: 'داليا',
            isMe: false,
            streakDays: 0,
            longestStreakDays: 2,
            overallScore: null,
            memorizedJuzCount: 20,
            totalEvaluatedCount: 0,
          ),
        ],
      );

      await tester.pumpWidget(
        wrap(
          const LeaderboardScreen(),
          [
            teacherLeaderboardProvider.overrideWith((ref) async => leaderboard),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لوحة الترتيب'), findsOneWidget);
      expect(find.text('حلقة الشيخ أحمد'), findsOneWidget);
      expect(find.byKey(const Key('leaderboard_podium')), findsOneWidget);
      expect(find.byKey(const Key('leaderboard_row_me')), findsOneWidget);
      expect(find.text('أنت'), findsOneWidget);
      // Single-line 3-stat ranking cards (Design v2, AC-7): streak, score, memorized juz.
      expect(find.text('10 يوم'), findsOneWidget);
      expect(find.text('4 يوم'), findsOneWidget);
      expect(find.text('9.5/10'), findsWidgets);
      expect(find.text('15/30 جزء'), findsOneWidget);
      expect(find.text('10/30 جزء'), findsOneWidget);
      expect(find.text('8 تقييم'), findsNothing);
      expect(find.text('4 شارة'), findsNothing);

      await tester.scrollUntilVisible(find.text('بدون تقييم'), 200);
      expect(find.text('بدون تقييم'), findsOneWidget);
    });

    testWidgets('shows unlinked empty state when leaderboard is null',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          const LeaderboardScreen(),
          [
            teacherLeaderboardProvider.overrideWith((ref) async => null),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا يوجد ارتباط نشط بحلقة حالياً'), findsOneWidget);
    });

    testWidgets('shows empty circle state when entries are empty',
        (tester) async {
      final emptyLb = TeacherLeaderboard(
        teacherId: 'teacher-1',
        teacherDisplayName: 'الشيخ أحمد',
        generatedAt: DateTime.utc(2026, 12, 24, 18),
        entries: const [],
      );

      await tester.pumpWidget(
        wrap(
          const LeaderboardScreen(),
          [
            teacherLeaderboardProvider.overrideWith((ref) async => emptyLb),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا يوجد طلاب في الحلقة بعد'), findsOneWidget);
    });

    testWidgets('shows retry button on error', (tester) async {
      await tester.pumpWidget(
        wrap(
          const LeaderboardScreen(),
          [
            teacherLeaderboardProvider.overrideWith(
              (ref) async => throw Exception('offline'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تعذر تحميل لوحة الترتيب حالياً.'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });
  });
}
