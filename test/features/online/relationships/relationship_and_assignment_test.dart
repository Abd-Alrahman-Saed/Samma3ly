import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_assignment.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/repositories/online/assignment_repository.dart';
import 'package:quran_mobile/domain/repositories/online/relationship_repository.dart';
import 'package:quran_mobile/features/online/assignments/screens/student_assignments_screen.dart';
import 'package:quran_mobile/features/online/portion_picker/quran_portion_picker.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';

class FakeRelationshipRepo implements RelationshipRepository {
  FakeRelationshipRepo({this.failRespond = false});

  final bool failRespond;
  final List<String> approvedLinkIds = [];

  @override
  Future<void> cancelConnectionRequest(String linkId) async {}

  @override
  Future<InviteCode?> fetchActiveInviteCode() async => null;

  @override
  Future<TeacherStudentLink?> fetchStudentActiveOrPendingLink() async => null;

  @override
  Future<InviteCode> generateInviteCode() async =>
      InviteCode(code: 'ABCD2345', createdAt: DateTime.now());

  @override
  Future<List<TeacherStudentLink>> listStudentLinkHistory() async => const [];

  @override
  Future<List<TeacherStudentLink>> listTeacherLinks({LinkStatus? status}) async =>
      const [];

  @override
  Future<String> lookupInviteCode(String code) async => 'أستاذ محمد';

  @override
  Future<TeacherStudentLink> redeemInviteCode(String code) async =>
      const TeacherStudentLink(
        id: 'l-1',
        teacherId: 't-1',
        studentId: 's-1',
        status: LinkStatus.pending,
      );

  @override
  Future<TeacherStudentLink> respondConnectionRequest({
    required String linkId,
    required bool approve,
    String? reason,
  }) async {
    if (failRespond) {
      throw const AppError.network(message: 'simulated rpc failure');
    }
    if (approve) approvedLinkIds.add(linkId);
    return TeacherStudentLink(
      id: linkId,
      teacherId: 't-1',
      studentId: 'cloud-student-1',
      status: approve ? LinkStatus.active : LinkStatus.rejected,
    );
  }

  @override
  Future<void> terminateLink(String linkId) async {}
}

class FakeAssignmentRepo implements AssignmentRepository {
  FakeAssignmentRepo(this.items);
  final List<RecitationAssignment> items;

  @override
  Future<void> cancelAssignment(String assignmentId) async {}

  @override
  Future<List<RecitationAssignment>> listStudentAssignments({
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  }) async =>
      items;

  @override
  Future<List<RecitationAssignment>> listTeacherAssignments({
    String? studentId,
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  }) async =>
      items;

  @override
  Future<RecitationAssignment> upsertAssignment({
    String? assignmentId,
    required String studentId,
    required QuranPortion portion,
    DateTime? dueDate,
    String? instructions,
  }) async =>
      items.first;
}

void main() {
  test('TS-017: 1-to-1 local student linking enforces uniqueness and reuses returning student', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final fakeRel = FakeRelationshipRepo();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        relationshipRepositoryProvider.overrideWithValue(fakeRel),
      ],
    );
    addTearDown(container.dispose);

    final studentDao = container.read(studentDaoProvider);
    final localId = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'عبدالله',
        age: 14,
        phone: '01099999999',
        address: 'الجيزة',
      ),
    );

    const pendingLink = TeacherStudentLink(
      id: 'link-1',
      teacherId: 't-1',
      studentId: 'cloud-student-1',
      status: LinkStatus.pending,
      studentDisplayName: 'عبدالله أونلاين',
    );

    final svc = container.read(relationshipApprovalServiceProvider);
    await svc.approveAndBindLocalStudent(
      link: pendingLink,
      existingLocalStudentId: localId,
    );

    expect(fakeRel.approvedLinkIds, ['link-1']);
    final linked = await studentDao.getById(localId);
    expect(linked!.cloudStudentId, 'cloud-student-1');
    expect(linked.cloudLinkId, 'link-1');

    // Reconnection auto-detects the returning student.
    final returning = await svc.findReturningLocalStudent('cloud-student-1');
    expect(returning?.id, localId);

    // Attempting to bind a different cloud student to the same local student is blocked.
    const otherLink = TeacherStudentLink(
      id: 'link-2',
      teacherId: 't-1',
      studentId: 'cloud-student-2',
      status: LinkStatus.pending,
    );
    await expectLater(
      svc.approveAndBindLocalStudent(
        link: otherLink,
        existingLocalStudentId: localId,
      ),
      throwsA(isA<ConflictError>()),
    );

    // Silent auto-create is rejected when createNew is false and no existingLocalStudentId is selected.
    await expectLater(
      svc.approveAndBindLocalStudent(link: otherLink),
      throwsA(isA<ValidationError>()),
    );

    // Returning student cannot be silently forked via createNew: true.
    await expectLater(
      svc.approveAndBindLocalStudent(
        link: pendingLink,
        createNew: true,
        newLocalStudentName: 'نسخة مكررة',
      ),
      throwsA(isA<ConflictError>()),
    );
  });

  test('TS-017 regression: failed server approval leaves zero orphan local students', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        relationshipRepositoryProvider
            .overrideWithValue(FakeRelationshipRepo(failRespond: true)),
      ],
    );
    addTearDown(container.dispose);

    const link = TeacherStudentLink(
      id: 'link-fail',
      teacherId: 't-1',
      studentId: 'cloud-fail',
      status: LinkStatus.pending,
    );

    await expectLater(
      container.read(relationshipApprovalServiceProvider).approveAndBindLocalStudent(
            link: link,
            createNew: true,
            newLocalStudentName: 'طالب جديد',
          ),
      throwsA(isA<NetworkError>()),
    );

    expect(await container.read(studentDaoProvider).count(), 0);
  });

  testWidgets('TS-018: QuranPortionPicker resolves Page 604 multi-surah preview', (tester) async {
    QuranPortion? latest;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: QuranPortionPicker(
                onChanged: (p) => latest = p,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('صفحات المصحف'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '604');
    await tester.enterText(fields.at(1), '604');
    await tester.pumpAndSettle();

    expect(latest, isNotNull);
    expect(latest!.selectionMode, SelectionMode.pageRange);
    expect(latest!.segments, hasLength(3));
    expect(find.textContaining('عدد المقاطع: 3'), findsOneWidget);
  });

  testWidgets('QuranPortionPicker displays canonical Arabic surah names without surahNames map', (tester) async {
    QuranPortion? latest;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: QuranPortionPicker(
                initialPortion: const QuranPortion(
                  recitationType: RecitationType.newMemorization,
                  selectionMode: SelectionMode.fullSurah,
                  segments: [
                    QuranSegment(
                      segmentOrder: 1,
                      surahId: 102,
                      fromAyah: 1,
                      toAyah: 8,
                      isFullSurah: true,
                    ),
                  ],
                  portionLabelAr: 'سورة التكاثر (كاملة)',
                ),
                onChanged: (p) => latest = p,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('102. سورة التكاثر'), findsOneWidget);
    expect(find.text('102. سورة 102'), findsNothing);
    expect(latest, isNotNull);
    expect(latest!.portionLabelAr, 'سورة التكاثر (كاملة)');
  });

  testWidgets('TS-018: StudentAssignmentsScreen launches pre-filled recorder with StudentRecordArgs', (tester) async {
    const samplePortion = QuranPortion(
      recitationType: RecitationType.newMemorization,
      selectionMode: SelectionMode.fullSurah,
      segments: [
        QuranSegment(
          segmentOrder: 1,
          surahId: 112,
          fromAyah: 1,
          toAyah: 4,
          isFullSurah: true,
        ),
      ],
      portionLabelAr: 'الإخلاص (كاملة)',
    );
    final fakeAssignments = FakeAssignmentRepo([
      const RecitationAssignment(
        id: 'assign-1',
        linkId: 'link-1',
        teacherId: 't-1',
        studentId: 's-1',
        portion: samplePortion,
        status: AssignmentStatus.assigned,
        instructions: 'ركز على التجويد',
      ),
    ]);

    StudentRecordArgs? receivedArgs;
    final router = GoRouter(
      initialLocation: '/student/assignments',
      routes: [
        GoRoute(
          path: '/student/assignments',
          builder: (_, __) => const StudentAssignmentsScreen(),
        ),
        GoRoute(
          path: '/student/record',
          builder: (_, state) {
            receivedArgs = state.extra as StudentRecordArgs?;
            return const Scaffold(body: Text('RECORD_SCREEN'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assignmentRepositoryProvider.overrideWithValue(fakeAssignments),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الإخلاص (كاملة)'), findsOneWidget);
    await tester.tap(find.text('ابدأ التسميع'));
    await tester.pumpAndSettle();

    expect(find.text('RECORD_SCREEN'), findsOneWidget);
    expect(receivedArgs, isNotNull);
    expect(receivedArgs!.assignmentId, 'assign-1');
    expect(receivedArgs!.portion!.portionLabelAr, 'الإخلاص (كاملة)');
  });
}
