import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/data/local/database/app_database.dart' as db;
import 'package:quran_mobile/domain/entities/session.dart';
import 'package:quran_mobile/providers.dart';

void main() {
  late db.AppDatabase database;
  late ProviderContainer container;
  final session =
      Session(studentId: 1, date: DateTime(2026), memorizations: const [
    SessionMemorization(surahId: 1, toAyah: 7, isFullSurah: true),
    SessionMemorization(surahId: 2, toAyah: 13),
  ]);

  setUp(() async {
    database = db.AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)]);
    addTearDown(container.dispose);
    await database.customStatement(
        "INSERT INTO students(full_name,age,phone,address,cloud_student_id,cloud_link_id) VALUES ('Test',12,'','','student','link')");
  });

  test('legacy domain JSON keeps its single range', () {
    final restored = Session.fromJson({
      'date': '2026-01-01',
      'memorization': {'surahId': 2, 'fromAyah': 3, 'toAyah': 8},
    });
    expect(restored.memorizations.single.surahId, 2);
    expect(restored.memorization!.toAyah, 8);
  });

  test('repository maps many, one and zero segments to a single session',
      () async {
    final repo = container.read(sessionRepositoryProvider);
    final saved = await repo.create(session);
    expect(saved.memorizations.map((m) => m.surahId), [1, 2]);
    expect(saved.memorization!.isFullSurah, isTrue);
    expect(await repo.getAll(), [saved]);
    final dashboard =
        await container.read(dashboardServiceProvider).getDashboardData();
    expect(dashboard.totalPagesMemorized, 1);
    final single = await repo
        .update(saved.copyWith(memorizations: [saved.memorizations.last]));
    expect(single.memorization!.surahId, 2);
    final empty = await repo.update(single.copyWith(memorizations: []));
    expect(empty.memorization, isNull);
    expect(await repo.getAll(), [empty]);
  });

  test('invalid second segment rolls back edits to the session and first row',
      () async {
    final repo = container.read(sessionRepositoryProvider);
    final saved = await repo.create(session);
    await expectLater(
        repo.update(saved.copyWith(notes: 'changed', memorizations: const [
          SessionMemorization(surahId: 3),
          SessionMemorization(surahId: 999),
        ])),
        throwsA(predicate(
            (e) => e.toString().contains('FOREIGN KEY constraint failed'))));
    expect(await repo.getById(saved.id), saved);
  });

  test('single-range edits preserve later segments in sort order', () async {
    final dao = container.read(sessionDaoProvider);
    final saved =
        await container.read(sessionRepositoryProvider).create(session);
    await database.customStatement(
        'UPDATE session_memorizations SET sort_order=1-sort_order');
    expect(
        (await dao.getMemorizationsBySession(saved.id)).map((m) => m.surahId),
        [2, 1]);
    await dao.saveFirstMemorization(
        saved.id, const db.SessionMemorizationsCompanion(toAyah: Value(5)));
    final rows = await dao.getMemorizationsBySession(saved.id);
    expect(rows.map((m) => m.toAyah), [5, 7]);
    await dao.saveFirstMemorization(saved.id, null);
    expect(await dao.getMemorizationsBySession(saved.id), [rows.last]);
  });

  test('partial edits, profile and progress retain cloud links', () async {
    final repo = container.read(sessionRepositoryProvider);
    final saved = await repo.create(session);
    await database.customStatement(
        "UPDATE sessions SET online_submission_id='submission', source='online_recitation'");
    await repo.update(saved.copyWith(notes: 'edited'));
    final dao = container.read(sessionDaoProvider);
    await dao.updateEntry(
        db.SessionsCompanion(id: Value(saved.id), time: const Value('14:30')));
    final row = (await dao.getById(saved.id))!;
    expect(row.notes, 'edited');
    expect(row.time, '14:30');
    expect(row.onlineSubmissionId, 'submission');
    expect(row.source, 'online_recitation');
    expect((await repo.getById(saved.id))!.memorizations, saved.memorizations);
    final students = container.read(studentRepositoryProvider);
    await students
        .update((await students.getById(1))!.copyWith(fullName: 'Updated'));
    await container.read(progressServiceProvider).syncStudentProgress(1);
    final student = (await container.read(studentDaoProvider).getById(1))!;
    expect(student.fullName, 'Updated');
    expect(student.cloudStudentId, 'student');
    expect(student.cloudLinkId, 'link');
    await database.customStatement(
        "INSERT INTO users(username,password_hash,full_name,cloud_user_id) VALUES ('test','fixture','Teacher','owner')");
    final users = container.read(userDaoProvider);
    await users.updateEntry(
        const db.UsersCompanion(id: Value(1), fullName: Value('Changed')));
    expect((await users.getById(1))!.cloudUserId, 'owner');
  });
}
