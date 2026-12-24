import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/domain/services/backup_service.dart';
import 'package:quran_mobile/providers.dart';

void main() {
  late AppDatabase db;
  late BackupService service;
  late File file;
  late Map<String, dynamic> data;

  Future<Map<String, dynamic>> export() async {
    await service.backup(file.path);
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  Future<void> restore() async {
    await file.writeAsString(jsonEncode(data));
    await service.restore(file.path);
  }

  void legacy() {
    for (final key in [
      'backupFormatVersion',
      'groups',
      'groupMembers',
      'groupScheduleSlots',
      'scheduleExceptions',
      'juzQuarterProgress'
    ]) {
      data.remove(key);
    }
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(container.dispose);
    service = container.read(backupServiceProvider);
    final dir = await Directory.systemTemp.createTemp('backup-test');
    addTearDown(() => dir.delete(recursive: true));
    file = File('${dir.path}/backup.json');
    expect(
        (await db.customSelect('PRAGMA foreign_keys').getSingle())
            .data
            .values
            .single,
        1);
    for (final statement in [
      "INSERT INTO users(username,password_hash,full_name) VALUES ('test','synthetic','Test')",
      "INSERT INTO students(full_name,age,phone,address) VALUES ('Student',12,'','')",
      "INSERT INTO groups(name,teacher_id) VALUES ('Test group',1)",
      'INSERT INTO group_members(group_id,student_id) VALUES (1,1)',
      'INSERT INTO group_schedule_slots(group_id,weekday,effective_from) VALUES (1,2,100)',
      "INSERT INTO schedule_exceptions(group_schedule_slot_id,occurrence_date,exception_type) VALUES (1,200,'skip')",
      'INSERT INTO juz_quarter_progress(student_id,juz_number,quarter_index) VALUES (1,3,5)',
      "INSERT INTO sessions(group_id,session_type,date,time) VALUES (1,'جماعي',100,'10:00')",
      'INSERT INTO session_attendances(session_id,student_id) VALUES (1,1)',
      'INSERT INTO session_memorizations(session_id,surah_id,from_ayah,to_ayah) VALUES (1,1,1,3)',
      'INSERT INTO session_revisions(session_id,surah_id,from_ayah,to_ayah) VALUES (1,2,1,2)',
      'INSERT INTO session_evaluations(session_id,accuracy_score) VALUES (1,8)',
      "INSERT INTO schedules(student_id,date,time) VALUES (1,100,'10:00')",
      "INSERT INTO goals(student_id,title,start_date) VALUES (1,'Test',100)",
      'INSERT INTO memorized_ranges(student_id,surah_id,from_ayah,to_ayah) VALUES (1,1,1,3)',
    ]) {
      await db.customStatement(statement);
    }
    data = await export();
  });

  test('backup preserves segment order without adding v11 fields', () async {
    await db.customStatement('UPDATE session_memorizations SET sort_order=1');
    await db.customStatement('INSERT INTO session_memorizations(session_id,surah_id,from_ayah,to_ayah,sort_order) VALUES (1,2,1,4,0)');
    data = await export();
    final segments = data['memorizations'] as List;
    expect(segments.map((m) => m['surahId']), [2, 1]);
    expect(segments.first.containsKey('sortOrder'), isFalse);
    await restore();
    expect(await export(), data);
    final rows = await db.customSelect('SELECT sort_order FROM session_memorizations ORDER BY sort_order').get();
    expect(rows.map((r) => r.data['sort_order']), [0, 1]);
  });

  test('round trips all 17 populated tables with static FK dependents',
      () async {
    expect(data['backupFormatVersion'], 2);
    expect(data.values.whereType<List>(), hasLength(17));
    expect(data.values.whereType<List>(), everyElement(isNotEmpty));
    await db.customStatement(
        'CREATE TABLE page_ref (surah INTEGER REFERENCES surahs(id))');
    await db.customStatement('INSERT INTO page_ref VALUES (1)');
    await db.customStatement('DELETE FROM juz_quarter_progress');
    await db.customStatement("UPDATE groups SET name='changed'");
    await restore();
    expect(await export(), data);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('pre-v4 attendance is recovered from the individual session', () async {
    legacy();
    data.remove('sessionAttendances');
    final session = data['sessions'].single as Map;
    session.remove('groupId');
    session.remove('sessionType');
    session['studentId'] = 1;
    session['attendanceStatus'] = 'غائب';
    await restore();
    expect(
        (await db.select(db.sessionAttendances).getSingle()).attendanceStatus,
        'غائب');
    expect(await db.select(db.groups).get(), isEmpty);
  });

  test('pre-v10 scores move to the first revision only', () async {
    legacy();
    data['evaluations'].single['revisionMemorizationScore'] = 9;
    final revision = data['revisions'].single as Map;
    revision.remove('memorizationScore');
    data['revisions'].add({...revision, 'id': 2, 'memorizationScore': 5});
    await restore();
    final rows = await db.select(db.sessionRevisions).get();
    expect({for (final r in rows) r.id: r.memorizationScore}, {1: 9, 2: 5});
  });

  test('legacy v10 creates one placeholder per omitted group ID', () async {
    legacy();
    data['sessions'].add({...data['sessions'].single as Map, 'id': 2});
    await restore();
    final group = await db.select(db.groups).getSingle();
    expect(group.name, 'مجموعة مستعادة رقم 1');
    expect((await db.select(db.sessions).get()).map((r) => r.groupId), [1, 1]);
    expect(await db.select(db.juzQuarterProgress).get(), isEmpty);
  });

  test('invalid v2 session FK rolls back deletions and inserts', () async {
    final before = await export();
    data['users'].single['fullName'] = 'Replacement';
    data['sessions'].single['groupId'] = 77;
    await expectLater(restore(), throwsA(isA<DatabaseError>()));
    expect(await export(), before);
  });

  test('truncated JSON and missing v2 arrays leave data intact', () async {
    final before = await export();
    await file.writeAsString('{"users":[');
    await expectLater(
        service.restore(file.path), throwsA(isA<ValidationError>()));
    data.remove('groups');
    await expectLater(restore(), throwsA(isA<ValidationError>()));
    expect(await export(), before);
  });
}
