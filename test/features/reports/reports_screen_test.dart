import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/domain/entities/online/recitation_assignment.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/dashboard/teacher_online_dashboard_section.dart';
import 'package:quran_mobile/features/online/leaderboard/providers/leaderboard_provider.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/features/reports/screens/reports_screen.dart';

class _FixedInboxNotifier extends TeacherDashboardPendingInboxNotifier {
  _FixedInboxNotifier(this._items);
  final List<RecitationSubmission> _items;

  @override
  Future<List<RecitationSubmission>> build() async => _items;
}

class _FixedAssignmentsNotifier extends TeacherAssignmentsNotifier {
  _FixedAssignmentsNotifier(this._items);
  final List<RecitationAssignment> _items;

  @override
  Future<List<RecitationAssignment>> build() async => _items;
}

Widget _harness({
  required TeacherLeaderboard leaderboard,
  required TeacherRelationshipsState relationships,
  List<RecitationSubmission> pendingInbox = const [],
  List<RecitationAssignment> assignments = const [],
}) {
  return ProviderScope(
    overrides: [
      teacherLeaderboardProvider.overrideWith((_) async => leaderboard),
      teacherRelationshipsProvider.overrideWith((_) async => relationships),
      teacherDashboardPendingInboxProvider.overrideWith(
        () => _FixedInboxNotifier(pendingInbox),
      ),
      teacherAssignmentsProvider.overrideWith(
        () => _FixedAssignmentsNotifier(assignments),
      ),
    ],
    child: const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ReportsScreen(),
      ),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('ar'));

  final sampleLeaderboard = TeacherLeaderboard(
    teacherId: 't-1',
    teacherDisplayName: 'الشيخ أحمد',
    generatedAt: DateTime(2026, 12, 25),
    entries: const [
      LeaderboardEntry(
        rank: 1,
        studentId: 's-1',
        displayName: 'يوسف محمد',
        streakDays: 7,
        overallScore: 9.6,
        totalEvaluatedCount: 8,
        badgeCount: 3,
      ),
      LeaderboardEntry(
        rank: 2,
        studentId: 's-2',
        displayName: 'سارة علي',
        streakDays: 4,
        overallScore: 8.8,
        totalEvaluatedCount: 5,
        badgeCount: 2,
      ),
    ],
  );

  final sampleRelationships = TeacherRelationshipsState(
    activeLinks: [
      TeacherStudentLink(
        id: 'l-1',
        teacherId: 't-1',
        studentId: 's-1',
        studentDisplayName: 'يوسف محمد',
        status: LinkStatus.active,
        createdAt: DateTime(2026, 12, 1),
      ),
      TeacherStudentLink(
        id: 'l-2',
        teacherId: 't-1',
        studentId: 's-2',
        studentDisplayName: 'سارة علي',
        status: LinkStatus.active,
        createdAt: DateTime(2026, 12, 2),
      ),
    ],
  );

  testWidgets(
      'شاشة التقارير تعرض بيانات الأونلاين فقط بلا جلسات أو صفحات/أجزاء محفوظة أوفلاين',
      (tester) async {
    await tester.pumpWidget(
      _harness(
        leaderboard: sampleLeaderboard,
        relationships: sampleRelationships,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('الطلاب الأونلاين'), findsOneWidget);
    expect(find.text('التقييمات المكتملة'), findsOneWidget);
    expect(find.text('متوسط التقييم'), findsOneWidget);
    expect(find.text('بانتظار التقييم'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // 2 online students
    expect(find.text('13'), findsOneWidget); // 8 + 5 evaluations
    expect(find.text('9.2/10'), findsOneWidget); // (9.6 + 8.8) / 2

    // Offline & memorized-juz metrics are intentionally absent.
    expect(find.text('الجلسات'), findsNothing);
    expect(find.text('الصفحات المحفوظة'), findsNothing);
    expect(find.text('الأجزاء المحفوظة'), findsNothing);
    expect(find.text('اتجاه الحضور الأسبوعي'), findsNothing);

    // Top online students rendered (scroll into view for 600px test viewport).
    await tester.dragUntilVisible(
      find.text('أفضل 5 طلاب أونلاين'),
      find.byType(Scrollable).first,
      const Offset(0, -250),
    );
    expect(find.text('أفضل 5 طلاب أونلاين'), findsOneWidget);
    expect(find.text('يوسف محمد'), findsOneWidget);
    expect(find.text('سارة علي'), findsOneWidget);
  });

  testWidgets('اختيار طالب أونلاين يعرض بطاقة تقريره بدون أجزاء محفوظة',
      (tester) async {
    await tester.pumpWidget(
      _harness(
        leaderboard: sampleLeaderboard,
        relationships: sampleRelationships,
      ),
    );
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('اختر طالباً لعرض تقريره'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await tester.tap(find.text('اختر طالباً لعرض تقريره'));
    await tester.pumpAndSettle();

    expect(find.text('اختر طالباً'), findsOneWidget);
    await tester.tap(find.text('يوسف محمد').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.dragUntilVisible(
      find.text('الشارات'),
      find.byType(Scrollable).first,
      const Offset(0, -250),
    );
    expect(find.text('الترتيب #1 في الحلقة'), findsOneWidget);
    expect(find.text('7 يوم'), findsOneWidget);
    expect(find.text('3 شارة'), findsOneWidget);
    expect(find.byTooltip('مشاركة تقرير الطالب'), findsOneWidget);
    expect(find.text('الأجزاء المحفوظة'), findsNothing);
  });
}
