import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/student_badge.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/repositories/online/badges_repository.dart';
import 'package:quran_mobile/features/online/badges/providers/badges_provider.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/features/students/screens/student_list_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakeBadgesRepo implements BadgesRepository {
  String? awardedStudentId;
  String? awardedCode;
  String? awardedNote;

  @override
  Future<List<BadgeDefinition>> listTeacherAwardDefinitions() async => const [
        BadgeDefinition(
          code: 'award_star_of_week',
          kind: BadgeKind.teacherAward,
          titleAr: 'نجم الأسبوع',
          descriptionAr: 'تكريم خاص لتميزك في الحلقة',
          iconKey: 'star_trophy',
          sortOrder: 12,
        ),
      ];

  @override
  Future<StudentProfileSummary> fetchStudentProfileSummary({
    String? studentId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<EarnedBadge> awardStudentBadge({
    required String studentId,
    required String badgeCode,
    String? noteAr,
  }) async {
    awardedStudentId = studentId;
    awardedCode = badgeCode;
    awardedNote = noteAr;
    return EarnedBadge(
      id: 'b-1',
      badgeCode: badgeCode,
      kind: BadgeKind.teacherAward,
      titleAr: 'نجم الأسبوع',
      descriptionAr: '',
      iconKey: 'star_trophy',
      noteAr: noteAr,
      earnedAt: DateTime.utc(2026, 12, 24),
    );
  }
}

void main() {
  testWidgets(
    'Unified StudentListScreen shows online-only students, invite code, search and award badge',
    (tester) async {
      final fakeBadgesRepo = _FakeBadgesRepo();
      final state = TeacherRelationshipsState(
        activeInviteCode: InviteCode(
          code: 'ABCD2345',
          createdAt: DateTime.utc(2026, 12, 24),
        ),
        activeLinks: const [
          TeacherStudentLink(
            id: 'l-1',
            teacherId: 't-1',
            studentId: 's-1',
            status: LinkStatus.active,
            studentDisplayName: 'عمر خالد',
            memorizedJuzCount: 8,
          ),
          TeacherStudentLink(
            id: 'l-2',
            teacherId: 't-1',
            studentId: 's-2',
            status: LinkStatus.active,
            studentDisplayName: 'يوسف علي',
            memorizedJuzCount: 3,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            teacherRelationshipsProvider.overrideWith((ref) async => state),
            badgesRepositoryProvider.overrideWithValue(fakeBadgesRepo),
            teacherAwardDefinitionsProvider.overrideWith(
              (ref) => fakeBadgesRepo.listTeacherAwardDefinitions(),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: StudentListScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Invite code & active online students shown; no legacy offline banner.
      expect(find.text('ABCD2345'), findsOneWidget);
      expect(find.text('عمر خالد'), findsOneWidget);
      expect(find.text('يوسف علي'), findsOneWidget);
      expect(find.text('طلاب الأونلاين وكود الدعوة'), findsNothing);

      // Search filters active online students.
      await tester.enterText(
        find.byKey(const Key('online_students_search_field')),
        'عمر',
      );
      await tester.pump();
      expect(find.text('عمر خالد'), findsOneWidget);
      expect(find.text('يوسف علي'), findsNothing);

      // Award badge button opens AwardBadgeBottomSheet and awards badge.
      await tester.tap(find.byKey(const Key('award_badge_s-1')));
      await tester.pumpAndSettle();

      expect(find.text('منح شارة / جائزة — عمر خالد'), findsOneWidget);
      await tester.tap(find.byKey(const Key('badge_option_award_star_of_week')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('award_badge_note_field')),
        'بارك الله فيك',
      );
      await tester.tap(find.byKey(const Key('award_badge_submit_btn')));
      await tester.pumpAndSettle();

      expect(fakeBadgesRepo.awardedStudentId, 's-1');
      expect(fakeBadgesRepo.awardedCode, 'award_star_of_week');
      expect(fakeBadgesRepo.awardedNote, 'بارك الله فيك');
    },
  );
}
