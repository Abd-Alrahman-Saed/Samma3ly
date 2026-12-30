import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/recitation_assignment.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/student_badge.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/entities/student.dart';
import 'package:quran_mobile/domain/repositories/online/badges_repository.dart';
import 'package:quran_mobile/domain/repositories/online/leaderboard_repository.dart';
import 'package:quran_mobile/features/goals/providers/goal_provider.dart';
import 'package:quran_mobile/features/memorization/providers/juz_quarter_progress_provider.dart';
import 'package:quran_mobile/features/online/assignments/screens/student_assignments_screen.dart';
import 'package:quran_mobile/features/online/auth/screens/student_shell_screens.dart';
import 'package:quran_mobile/features/online/badges/providers/badges_provider.dart';
import 'package:quran_mobile/features/online/badges/screens/student_portfolio_screen.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/features/students/providers/student_provider.dart';
import 'package:quran_mobile/features/students/screens/student_details_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakeBadgesRepo implements BadgesRepository {
  String? awardedCode;
  String? awardedNote;

  @override
  Future<List<BadgeDefinition>> listTeacherAwardDefinitions() async => const [
        BadgeDefinition(
          code: 'award_tajweed_master',
          kind: BadgeKind.teacherAward,
          titleAr: 'إتقان التجويد',
          descriptionAr: 'وسام تقدير على جودة التلاوة',
          iconKey: 'mic_star',
          sortOrder: 11,
        ),
      ];

  @override
  Future<StudentProfileSummary> fetchStudentProfileSummary({
    String? studentId,
  }) async =>
      _sampleSummary();

  @override
  Future<EarnedBadge> awardStudentBadge({
    required String studentId,
    required String badgeCode,
    String? noteAr,
  }) async {
    awardedCode = badgeCode;
    awardedNote = noteAr;
    return EarnedBadge(
      id: 'b-new',
      badgeCode: badgeCode,
      kind: BadgeKind.teacherAward,
      titleAr: 'إتقان التجويد',
      descriptionAr: '',
      iconKey: 'mic_star',
      noteAr: noteAr,
      earnedAt: DateTime.utc(2026, 12, 24),
    );
  }
}

class _FakeLeaderboardRepo implements LeaderboardRepository {
  int? updatedJuz;

  @override
  Future<TeacherLeaderboard> fetchTeacherLeaderboard({String? teacherId}) {
    throw UnimplementedError();
  }

  @override
  Future<int> setStudentMemorizedJuz({
    required String studentId,
    required int juzCount,
  }) async {
    updatedJuz = juzCount;
    return juzCount;
  }
}

StudentProfileSummary _sampleSummary() => StudentProfileSummary(
      studentId: 's-1',
      displayName: 'عمر',
      teacherId: 't-1',
      teacherDisplayName: 'الشيخ أحمد',
      linkId: 'l-1',
      rank: 1,
      totalPeers: 5,
      streakDays: 5,
      longestStreakDays: 10,
      overallScore: 9.4,
      memorizedJuzCount: 12,
      totalEvaluatedCount: 8,
      badgeCount: 2,
      nextStreakMilestone: const NextStreakMilestone(
        code: 'streak_7',
        titleAr: 'أسبوع من المواظبة',
        descriptionAr: '7 أيام متتالية',
        iconKey: 'flame_silver',
        streakThreshold: 7,
        daysRemaining: 2,
      ),
      earnedBadges: [
        EarnedBadge(
          id: 'b-1',
          badgeCode: 'award_tajweed_master',
          kind: BadgeKind.teacherAward,
          titleAr: 'إتقان التجويد',
          descriptionAr: 'وسام تقدير',
          iconKey: 'mic_star',
          awardedByName: 'الشيخ أحمد',
          noteAr: 'أحسنت في أحكام المد',
          earnedAt: DateTime.utc(2026, 12, 24),
        ),
        EarnedBadge(
          id: 'b-2',
          badgeCode: 'streak_3',
          kind: BadgeKind.streak,
          titleAr: 'بداية موفقة',
          descriptionAr: '3 أيام متتالية',
          iconKey: 'flame_bronze',
          streakThreshold: 3,
          earnedAt: DateTime.utc(2026, 12, 22),
        ),
      ],
      lockedStreakBadges: const [
        BadgeDefinition(
          code: 'streak_7',
          kind: BadgeKind.streak,
          titleAr: 'أسبوع من المواظبة',
          descriptionAr: '7 أيام متتالية',
          iconKey: 'flame_silver',
          streakThreshold: 7,
          sortOrder: 2,
        ),
      ],
    );

class _FixedStudentActiveLinkNotifier extends StudentActiveLinkNotifier {
  _FixedStudentActiveLinkNotifier(this._link);
  final TeacherStudentLink? _link;

  @override
  Future<TeacherStudentLink?> build() async => _link;
}

class _FixedStudentProfileSummaryNotifier
    extends StudentProfileSummaryNotifier {
  _FixedStudentProfileSummaryNotifier(this._summary);
  final StudentProfileSummary? _summary;

  @override
  Future<StudentProfileSummary?> build(String? arg) async => _summary;
}

class _FixedStudentAssignmentsNotifier extends StudentAssignmentsNotifier {
  _FixedStudentAssignmentsNotifier(this._items);
  final List<RecitationAssignment> _items;

  @override
  Future<List<RecitationAssignment>> build() async => _items;
}

class _FixedStudentRecentSubmissionsNotifier
    extends StudentHomeRecentSubmissionsNotifier {
  _FixedStudentRecentSubmissionsNotifier(this._items);
  final List<RecitationSubmission> _items;

  @override
  Future<List<RecitationSubmission>> build() async => _items;
}

void main() {
  testWidgets(
    'StudentProfileScreen renders compact portfolio entry card without duplicated full portfolio dump',
    (tester) async {
      final summary = _sampleSummary();
      const activeLink = TeacherStudentLink(
        id: 'l-1',
        teacherId: 't-1',
        studentId: 's-1',
        status: LinkStatus.active,
        teacherDisplayName: 'الشيخ أحمد',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studentActiveLinkProvider.overrideWith(
              () => _FixedStudentActiveLinkNotifier(activeLink),
            ),
            studentProfileSummaryProvider.overrideWith(
              () => _FixedStudentProfileSummaryNotifier(summary),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentProfileScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Compact portfolio entry card summarizes key metrics and links to /student/portfolio.
      expect(find.byKey(const Key('profile_open_portfolio_btn')), findsOneWidget);
      expect(find.textContaining('بورتفوليو الإنجازات والشارات'), findsOneWidget);
      expect(find.textContaining('#1'), findsOneWidget);
      expect(find.textContaining('5 يوم'), findsOneWidget);
      expect(find.textContaining('2 شارة'), findsOneWidget);
      // Duplicated full Portfolio dump is intentionally omitted from StudentProfileScreen (AC-7).
      expect(find.text('إتقان التجويد'), findsNothing);
      expect(find.text('أسبوع من المواظبة (7 يوم)'), findsNothing);
      expect(find.byKey(const Key('profile_edit_juz_tile')), findsNothing);
    },
  );

  testWidgets(
    'StudentPortfolioScreen renders dedicated portfolio with rank, streak, badges and editable memorized juz',
    (tester) async {
      final summary = _sampleSummary();
      final fakeLbRepo = _FakeLeaderboardRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studentProfileSummaryProvider.overrideWith(
              () => _FixedStudentProfileSummaryNotifier(summary),
            ),
            leaderboardRepositoryProvider.overrideWithValue(fakeLbRepo),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentPortfolioScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('بورتفوليو الإنجازات'), findsOneWidget);
      expect(find.byKey(const Key('student_portfolio_header')), findsOneWidget);
      expect(find.text('ترتيبك #1 من 5'), findsOneWidget);
      expect(find.text('إتقان التجويد'), findsOneWidget);
      expect(find.text('بداية موفقة'), findsOneWidget);
      expect(find.byKey(const Key('award_badge_action_btn')), findsNothing);
      expect(find.byKey(const Key('profile_edit_juz_tile')), findsOneWidget);

      // Student can update their own memorized juz directly from Portfolio.
      await tester.tap(find.byKey(const Key('profile_edit_juz_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('juz_increment_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('juz_save_btn')));
      await tester.pumpAndSettle();
      expect(fakeLbRepo.updatedJuz, 13);

      await tester.scrollUntilVisible(
        find.byKey(const Key('portfolio_open_leaderboard_btn')),
        200,
      );
      expect(
        find.byKey(const Key('portfolio_open_leaderboard_btn')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'StudentHomePlaceholderScreen shows motivating top streak banner, portfolio shortcut, and omits bottom-bar duplicates',
    (tester) async {
      final summary = _sampleSummary();
      const activeLink = TeacherStudentLink(
        id: 'l-1',
        teacherId: 't-1',
        studentId: 's-1',
        status: LinkStatus.active,
        teacherDisplayName: 'الشيخ أحمد',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studentActiveLinkProvider.overrideWith(
              () => _FixedStudentActiveLinkNotifier(activeLink),
            ),
            studentProfileSummaryProvider.overrideWith(
              () => _FixedStudentProfileSummaryNotifier(summary),
            ),
            studentAssignmentsProvider.overrideWith(
              () => _FixedStudentAssignmentsNotifier(const []),
            ),
            studentHomeRecentSubmissionsProvider.overrideWith(
              () => _FixedStudentRecentSubmissionsNotifier(const []),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentHomePlaceholderScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('student_home_streak_banner')), findsOneWidget);
      expect(find.text('سلسلة مواظبتك: 5 يوم'), findsOneWidget);
      expect(find.textContaining('متبقي 2 يوم'), findsOneWidget);
      expect(find.byKey(const Key('student_home_portfolio_btn')), findsOneWidget);
      // Redundant shortcuts already in BottomBar are removed from Home.
      expect(find.text('المهام'), findsNothing);
      expect(find.text('تسميعاتي'), findsNothing);
      expect(find.text('الإشعارات'), findsNothing);
    },
  );

  testWidgets(
    'StudentDetailsScreen (teacher view) displays shared profile, awards badge, edits juz, and hides legacy sessions/schedules',
    (tester) async {
      final fakeBadgesRepo = _FakeBadgesRepo();
      final fakeLbRepo = _FakeLeaderboardRepo();
      final summary = _sampleSummary();
      const localStudent = Student(id: 42, fullName: 'عمر', age: 15);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studentByIdProvider(42).overrideWith((ref) async => localStudent),
            surahListProvider.overrideWith((ref) async => const []),
            studentCloudIdProvider(42).overrideWith((ref) async => 's-1'),
            studentProfileSummaryProvider.overrideWith(
              () => _FixedStudentProfileSummaryNotifier(summary),
            ),
            juzQuarterProgressProvider(42)
                .overrideWith((ref) async => const <(int, int)>{}),
            goalsByStudentProvider(42).overrideWith((ref) async => const []),
            badgesRepositoryProvider.overrideWithValue(fakeBadgesRepo),
            teacherAwardDefinitionsProvider.overrideWith(
              (ref) => fakeBadgesRepo.listTeacherAwardDefinitions(),
            ),
            leaderboardRepositoryProvider.overrideWithValue(fakeLbRepo),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentDetailsScreen(studentId: 42),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الترتيب #1 من 5'), findsOneWidget);
      expect(find.byKey(const Key('award_badge_action_btn')), findsOneWidget);
      expect(find.byKey(const Key('profile_edit_juz_tile')), findsOneWidget);

      // Legacy offline sessions & schedules UI removed; Goals & Memorization kept.
      expect(find.text('جلسة جديدة'), findsNothing);
      expect(find.text('جدولة'), findsNothing);
      expect(find.text('الجلسات القادمة'), findsNothing);
      expect(find.text('الجلسات السابقة'), findsNothing);
      expect(find.text('هدف جديد'), findsOneWidget);
      expect(find.text('الأهداف'), findsOneWidget);

      // Edit memorized juz right from StudentDetailsScreen.
      await tester.tap(find.byKey(const Key('profile_edit_juz_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('juz_increment_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('juz_save_btn')));
      await tester.pumpAndSettle();
      expect(fakeLbRepo.updatedJuz, 13);

      // Award a motivational badge right from StudentDetailsScreen.
      await tester.tap(find.byKey(const Key('award_badge_action_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('badge_option_award_tajweed_master')),
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('award_badge_note_field')),
        'ما شاء الله',
      );
      await tester.tap(find.byKey(const Key('award_badge_submit_btn')));
      await tester.pumpAndSettle();

      expect(fakeBadgesRepo.awardedCode, 'award_tajweed_master');
      expect(fakeBadgesRepo.awardedNote, 'ما شاء الله');
    },
  );

  testWidgets(
    'Exclusive Founder Badge renders Legend of Samma3ly crown pill and permanent privilege card when isFounder is true',
    (tester) async {
      final founderProfile = OnlineProfile(
        id: 'founder-1',
        displayName: 'عبدالرحمن',
        isTeacher: true,
        isStudent: true,
        isFounder: true,
        createdAt: DateTime.utc(2026, 12, 24),
        updatedAt: DateTime.utc(2026, 12, 24),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineProfileProvider.overrideWithValue(founderProfile),
            studentProfileSummaryProvider.overrideWith(
              () => _FixedStudentProfileSummaryNotifier(null),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentPortfolioScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('founder_privilege_card')), findsOneWidget);
      expect(find.text('Legend of Samma3ly'), findsOneWidget);
      expect(find.text('The one who started the journey.'), findsOneWidget);
    },
  );
}
