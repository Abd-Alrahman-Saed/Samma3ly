import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/recitation_assignment.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/features/more/screens/more_screen.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/auth/providers/online_auth_provider.dart';
import 'package:quran_mobile/features/online/notifications/providers/notifications_provider.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';

void main() {
  testWidgets(
    'MoreScreen shows online-only features and hides legacy offline modules',
    (tester) async {
      final teacherProfile = OnlineProfile(
        id: 't-1',
        displayName: 'الشيخ أحمد',
        isTeacher: true,
        isStudent: false,
        createdAt: DateTime.utc(2026, 12, 24),
        updatedAt: DateTime.utc(2026, 12, 24),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineProfileProvider.overrideWithValue(teacherProfile),
            unreadNotificationsCountProvider.overrideWithValue(2),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MoreScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bottom-nav duplicates intentionally omitted from MoreScreen (Design v2).
      expect(find.text('صندوق التسميع الأونلاين'), findsNothing);
      expect(find.text('الطلاب وكود الدعوة'), findsNothing);
      expect(find.text('مهام التسميع الأونلاين'), findsOneWidget);
      expect(find.text('تقييم مكالمة مباشرة'), findsOneWidget);
      expect(find.text('لوحة ترتيب الحلقة'), findsOneWidget);
      expect(find.text('الإشعارات السحابية'), findsOneWidget);
      expect(find.text('الإعدادات'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('contact_developer_card')),
        200,
      );
      expect(find.text('تواصل مع المطور'), findsOneWidget);
      expect(find.text('01029711249'), findsOneWidget);
      expect(find.text('abdalrahman.saed.tech@gmail.com'), findsOneWidget);

      // Legacy offline items removed.
      expect(find.text('الحلقات'), findsNothing);
      expect(find.text('الجلسات'), findsNothing);
      expect(find.text('الجداول'), findsNothing);
      expect(find.text('الأهداف'), findsNothing);
      expect(find.text('التقويم الأسبوعي'), findsNothing);
      expect(find.text('قائمة المراجعة'), findsNothing);
    },
  );

  testWidgets(
    'TeacherAssignmentsScreen student dropdown handles very long names without overflow',
    (tester) async {
      const relState = TeacherRelationshipsState(
        activeLinks: [
          TeacherStudentLink(
            id: 'l-1',
            teacherId: 't-1',
            studentId: 's-1',
            status: LinkStatus.active,
            studentDisplayName:
                'عبد الرحمن محمد أحمد إبراهيم السيد الطويل جداً للاختبار بدون أوفر فلو',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            teacherAssignmentsProvider.overrideWith(
              () => _FixedTeacherAssignmentsNotifier(const []),
            ),
            teacherRelationshipsProvider.overrideWith((ref) async => relState),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: TeacherAssignmentsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('مهمة جديدة'));
      await tester.pumpAndSettle();

      expect(find.text('إنشاء مهمة تسميع جديدة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FixedTeacherAssignmentsNotifier extends TeacherAssignmentsNotifier {
  _FixedTeacherAssignmentsNotifier(this._items);
  final List<RecitationAssignment> _items;

  @override
  Future<List<RecitationAssignment>> build() async => _items;
}
