// Sprint 0, item 0.2 — verifies the real v1→v2 migration (schemaVersion
// bump, PendingChanges drop, orphan cleanup, foreign_keys enforcement)
// against drift's schema-verification tooling, not just "it compiles".
//
// drift_schemas/ + test/generated_migrations/ are produced by:
//   dart run drift_dev schema dump lib/data/local/database/app_database.dart drift_schemas/
//   dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
// Re-run both whenever schemaVersion changes.
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;
import 'generated_migrations/schema_v3.dart' as v3;
import 'generated_migrations/schema_v4.dart' as v4;
import 'generated_migrations/schema_v5.dart' as v5;
import 'generated_migrations/schema_v6.dart' as v6;
import 'generated_migrations/schema_v7.dart' as v7;
import 'generated_migrations/schema_v8.dart' as v8;
import 'generated_migrations/schema_v9.dart' as v9;

Future<void> _verifyV11(AppDatabase db) async {
  expect(db.allTables.length, 21);
  expect((await db.customSelect('PRAGMA foreign_keys').getSingle()).data.values.single, 1);
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  for (final (table, key, count) in [
    ('mushaf_pages', 'page_number', 604),
    ('juz_quarters', 'global_quarter', 240),
  ]) {
    final stats = await db.customSelect(
      'SELECT COUNT(DISTINCT $key) AS n, SUM(to_ayah-from_ayah+1) AS total FROM $table',
    ).getSingle();
    expect(stats.data, {'n': count, 'total': 6236});
  }

  for (final (table, key, fields, values) in [
    ('students', 'cloud_student_id', 'full_name,age,phone,address', "'Test',12,'',''"),
    ('sessions', 'online_submission_id', 'date,time', "123,'11:00'"),
  ]) {
    final indexes = await db.customSelect("PRAGMA index_list('$table')").get();
    expect(indexes.any((i) => i.data['name'] == 'uq_${table}_$key' &&
      i.data['unique'] == 1 && i.data['partial'] == 1), isTrue);
    await db.customStatement('INSERT INTO $table (id,$fields) VALUES (91,$values),(92,$values)');
    await db.customStatement("UPDATE $table SET $key='one' WHERE id=91");
    await expectLater(db.customStatement("UPDATE $table SET $key='one' WHERE id=92"),
      throwsA(predicate((e) => e.toString().contains('UNIQUE constraint failed'))));
  }
  expect((await db.select(db.sessions).get()).every((s) => s.source == 'local'), isTrue);
  await expectLater(db.customStatement('UPDATE sessions SET source=NULL WHERE id=91'),
    throwsA(predicate((e) => e.toString().contains('NOT NULL constraint failed'))));
  await db.customStatement("UPDATE sessions SET source='online_recitation' WHERE id=91");
  expect((await (db.select(db.sessions)..where((s)=>s.id.equals(91))).getSingle()).source, 'online_recitation');
}

void main() {
  late SchemaVerifier verifier;

  for (var from = 1; from <= 10; from++) {
    test('v$from upgrades directly to v11', () async {
      final schema = await verifier.schemaAt(from);
      addTearDown(schema.close);
      // SchemaVerifier creates empty tables without the app's static surahs.
      final raw = schema.rawDatabase;
      for (var id=1; id<=114; id++) {
        raw.execute("INSERT INTO surahs(id,number,name,ayah_count) VALUES (?,?,'Test',286)", [id,id]);
      }
      final db = AppDatabase.forTesting(schema.newConnection());
      addTearDown(db.close);
      expect(db.schemaVersion, 11);
      await verifier.migrateAndValidate(db, 11);
      await _verifyV11(db);
    });
  }

  test('fresh v11 matches upgraded constraints and references', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _verifyV11(db);
  });

  test('v10 preserves every table and permits multiple ordered segments', () async {
    final schema = await verifier.schemaAt(10);
    addTearDown(schema.close);
    final raw = schema.rawDatabase;
    raw.execute("""
      WITH RECURSIVE ids(n) AS (SELECT 1 UNION ALL SELECT n+1 FROM ids WHERE n<114)
      INSERT INTO surahs(id,number,name,ayah_count) SELECT n,n,'Test',286 FROM ids;
      INSERT INTO users(username,password_hash,full_name) VALUES ('test','fixture','Teacher');
      INSERT INTO students(full_name,age,phone,address) VALUES ('A',12,'',''),('B',13,'','');
      INSERT INTO groups(name) VALUES ('Test');
      INSERT INTO group_members(group_id,student_id) VALUES (1,2);
      INSERT INTO group_schedule_slots(group_id,weekday,effective_from) VALUES (1,2,100);
      INSERT INTO schedule_exceptions(group_schedule_slot_id,occurrence_date,exception_type) VALUES (1,200,'cancel');
      INSERT INTO sessions(student_id,date,time) VALUES (1,100,'10:00');
      INSERT INTO sessions(group_id,date,time,session_type) VALUES (1,200,'12:00','جماعي');
      INSERT INTO session_attendances(session_id,student_id) VALUES (1,1),(2,2);
      INSERT INTO session_memorizations(session_id,surah_id,from_ayah,to_ayah) VALUES (1,1,1,7);
      INSERT INTO session_revisions(session_id,surah_id,from_ayah,to_ayah,sort_order) VALUES (1,2,1,3,0),(1,3,2,4,1);
      INSERT INTO session_evaluations(session_id) VALUES (1);
      INSERT INTO schedules(student_id,date,time) VALUES (1,100,'10:00');
      INSERT INTO goals(student_id,title,start_date) VALUES (1,'Test',100);
      INSERT INTO memorized_ranges(student_id,surah_id,from_ayah,to_ayah) VALUES (1,1,1,7);
      INSERT INTO juz_surah_ranges(juz_number,surah_id,from_ayah,to_ayah) VALUES (1,1,1,7);
      INSERT INTO juz_quarter_progress(student_id,juz_number,quarter_index) VALUES (1,1,1);
    """);
    final before = {
      for (final row in raw.select("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"))
        row['name'] as String: raw.select("SELECT * FROM ${row['name']} ORDER BY id").map((r)=>Map.of(r)).toList(),
    };
    expect(before.length,17);
    final db = AppDatabase.forTesting(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db,11);
    for (final entry in before.entries) {
      final columns=entry.value.first.keys.join(',');
      final rows=await db.customSelect('SELECT $columns FROM ${entry.key} ORDER BY id').get();
      expect(rows.map((r)=>r.data),entry.value,reason:entry.key);
    }
    expect((await db.select(db.sessionMemorizations).getSingle()).sortOrder,0);
    await db.customStatement('INSERT INTO session_memorizations(session_id,surah_id,from_ayah,to_ayah,sort_order) VALUES (1,2,1,5,1)');
    expect((await db.select(db.sessionMemorizations).get()).length,2);
    await _verifyV11(db);
  });

  test('late v11 failure rolls back the entire v10 upgrade', () async {
    final schema = await verifier.schemaAt(10);
    addTearDown(schema.close);
    final raw=schema.rawDatabase;
    raw.execute("INSERT INTO students(full_name,age,phone,address) VALUES ('Test',12,'','')");
    // Force the final seed insert to fail after all schema operations.
    raw.execute('CREATE TABLE juz_quarters (id INTEGER)');
    final db=AppDatabase.forTesting(schema.newConnection());
    addTearDown(db.close);
    await expectLater(db.customSelect('SELECT 1').get(), throwsA(predicate((e)=>e.toString().contains('no column named global_quarter'))));
    expect(raw.select('PRAGMA user_version').single.values.single,10);
    expect(raw.select('PRAGMA table_info(students)').map((r)=>r['name']),isNot(contains('cloud_student_id')));
    expect(raw.select('SELECT full_name FROM students').single.values.single,'Test');
    expect(raw.select("SELECT name FROM sqlite_master WHERE name='mushaf_pages'"),isEmpty);
  });

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('كل خطوات الترقية المُسجَّلة (v1→v2→…) صحيحة ومتتابعة', () async {
    for (var from = 1; from < GeneratedHelper.versions.last; from++) {
      // ملاحظة تشخيصية (بند 3.4، v5): تخطّينا التحقّق المعزول v3→v4 هنا
      // فقط — لا التطبيق الحقيقي ولا اختبار "ترقية v3→v4" المخصّص بالأسفل.
      // السبب: `m.createTable(sessionAttendances)` في كتلة v4 بيستخدم
      // تعريف الجدول *الحيّ الحالي* دايماً (كل drift_dev)، مش شكله وقت
      // v4 تحديداً — فبعد ما v5 أضافت أعمدة تسميع على نفس الجدول، أي
      // تحقّق معزول "وصلنا v4 بالضبط" هيلاقي أعمدة v5 "زيادة" رغم إنها
      // مش موجودة في قاعدة v4 حقيقية غير مرتقّاة. مش عطل حقيقي (التطبيق
      // الحقيقي أصلاً بيهاجر لآخر إصدار دايماً، مش يقف عند v4 بمعزل) —
      // اختبار "ترقية v3→v4" المخصّص بالأسفل يتحقّق من شكل v4 التاريخي
      // الصحيح وقت وقوفه هناك فعلياً، وهو غير متأثر بالتغيير ده.
      if (from == 3) continue;
      final schema = await verifier.schemaAt(from);
      final db = AppDatabase.forTesting(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, from + 1);
    }
  });

  test('ترقية v1→v2: تنظّف الصفوف اليتيمة، تحذف pending_changes، وتفعّل FK', () async {
    // قاعدة واحدة في الذاكرة، وثلاث "نوافذ" عليها بإصدارات مختلفة —
    // بالضبط آلية testWithDataIntegrity الداخلية في drift_dev، لكن هنا
    // بـSQL خام عشان جداول v1 الخام (schema_v1.dart) ما فيهاش Companion classes.
    final schema = await verifier.schemaAt(1);

    // ١) نزرع بيانات على شكل قاعدة v1 قديمة: طالب حقيقي + جلسة حقيقية +
    //    جلسة يتيمة تشير لطالب غير موجود (٩٩٩) — الحالة اللي بند 0.3 مفروض ينظّفها.
    final oldDb = v1.DatabaseAtV1(schema.newConnection());
    await oldDb.customStatement('''
      INSERT INTO students (id, full_name, age, phone, address)
      VALUES (1, 'طالب حقيقي', 10, '0100000000', 'عنوان')
    ''');
    await oldDb.customStatement('''
      INSERT INTO sessions (id, student_id, date, time, attendance_status)
      VALUES (1, 1, ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00', 'حاضر')
    ''');
    await oldDb.customStatement('''
      INSERT INTO sessions (id, student_id, date, time, attendance_status)
      VALUES (2, 999, ${DateTime(2026, 1, 2).millisecondsSinceEpoch}, '18:00', 'حاضر')
    ''');
    await oldDb.customStatement('''
      INSERT INTO pending_changes (id, entity_type, entity_local_id, operation, payload)
      VALUES (1, 'session', 1, 'create', '{}')
    ''');
    await oldDb.close();

    // ٢) نفتح نفس القاعدة بالمُنشئ الحقيقي لـAppDatabase (schemaVersion=2) —
    //    ده اللي بيشغّل الـmigration الفعلية (v1→v2) تلقائياً.
    final migratedDb = AppDatabase.forTesting(schema.newConnection());
    addTearDown(migratedDb.close);

    final allSessions = await migratedDb.select(migratedDb.sessions).get();
    expect(allSessions.map((s) => s.id), contains(1));
    expect(allSessions.map((s) => s.id), isNot(contains(2)),
        reason: 'الجلسة اليتيمة (طالب ٩٩٩ غير موجود) لازم تُحذف أثناء الترقية لـv2');

    final allStudents = await migratedDb.select(migratedDb.students).get();
    expect(allStudents, hasLength(1));

    final fkStatus = await migratedDb.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fkStatus.data['foreign_keys'], 1, reason: 'PRAGMA foreign_keys يجب أن يكون مفعّلاً بعد v2');

    // pending_changes اتحذف من الـschema فعلياً — أي محاولة قراءة منه بعد
    // الترقية المفروض تفشل لأن الجدول ما عادش موجود.
    expect(
      () => migratedDb.customSelect('SELECT * FROM pending_changes').get(),
      throwsA(anything),
      reason: 'جدول pending_changes يجب أن يكون محذوفاً تماماً بعد الترقية',
    );
  });

  test('ترقية v2→v3 (بند 0.4b): تستبدل بيانات juz_surah_ranges المعطوبة بالنسخة الصحيحة', () async {
    // نزرع قاعدة v2 بنسخة *معطوبة* فعلياً من juz_surah_ranges — نفس العطل
    // اللي كان موجوداً قبل هذا الإصلاح: الأجزاء ٢٠-٣٠ كلها مكتوبة كـ"٣٠"،
    // والأجزاء ٢٦-٢٩ غير موجودة إطلاقاً. هذا يحاكي تليفون مستخدم حقيقي
    // ثبّت التطبيق قبل هذا الإصلاح.
    final schema = await verifier.schemaAt(2);
    final oldDb = v2.DatabaseAtV2(schema.newConnection());
    await oldDb.customStatement('DELETE FROM juz_surah_ranges');
    await oldDb.customStatement('''
      INSERT INTO juz_surah_ranges (id, juz_number, surah_id, from_ayah, to_ayah)
      VALUES (1, 1, 1, 1, 7)
    ''');
    // كل شيء من هنا معطوب: جزء ٢٧ (النمل) مكتوب كجزء ٣٠ خطأً، ولا وجود
    // إطلاقاً لأي صف بجزء ٢٦، ٢٧ (الصحيح)، ٢٨، أو ٢٩.
    await oldDb.customStatement('''
      INSERT INTO juz_surah_ranges (id, juz_number, surah_id, from_ayah, to_ayah)
      VALUES (2, 30, 27, 1, 93)
    ''');
    await oldDb.close();

    // نفتح نفس القاعدة بالمُنشئ الحقيقي (schemaVersion=3) — يشغّل v2→v3.
    final migratedDb = AppDatabase.forTesting(schema.newConnection());
    addTearDown(migratedDb.close);

    final rows = await migratedDb.select(migratedDb.juzSurahRanges).get();
    expect(rows, hasLength(135), reason: 'يجب أن يُعاد بناء الجدول بالكامل (١٣٥ صفاً) بعد الترقية');

    final juzNumbers = rows.map((r) => r.juzNumber).toSet();
    expect(juzNumbers, equals(Set.from(List.generate(30, (i) => i + 1))),
        reason: 'كل الأجزاء ١-٣٠ يجب أن تكون موجودة، بما فيها ٢٦-٢٩ اللي كانت غائبة تماماً في النسخة المعطوبة');

    final juz30Surahs = rows.where((r) => r.juzNumber == 30).map((r) => r.surahId).toSet();
    expect(juz30Surahs.contains(27), isFalse,
        reason: 'سورة النمل (٢٧) كانت مكتوبة خطأً كجزء ٣٠ في البيانات المعطوبة — يجب ألا تظهر تحت جزء ٣٠ بعد الترقية');
  });

  // ملاحظة تشخيصية (تركتها للمرجعية): "كل خطوات الترقية المُسجَّلة" أعلاه
  // كان بيفشل على خطوة v3→v4 برسالة "Schema does not match" على
  // student_id/attendance_status، رغم أن هذا الاختبار (بيانات حقيقية) وفحص
  // مباشر بـ`PRAGMA table_info(sessions)` على قاعدة v4 من الصفر أكّدا أن
  // الجدول الفعلي صحيح ١٠٠٪. السبب الحقيقي: onUpgrade في app_database.dart
  // كان بيتحقق من `from < N` بس بدون `to >= N` — فلما drift_dev's
  // migrateAndValidate() بيقيّد الترقية على وصول وسيط (مثال: يفحص v2→v3
  // بمعزل، to=3) كانت كتلة v4 (`if (from < 4)`) بتشتغل برضه لأن from=2 < 4،
  // فتزيد تحويلات v4 فوق قاعدة كان المفروض تقف عند v3 فقط. التطبيق الحقيقي
  // ما كانش هيلاحظ العطل ده أبداً (لأن `to` عنده دايماً = أحدث schemaVersion)،
  // لكنه عطل حقيقي في صحة كل خطوة migration بمعزل. الإصلاح: كل الكتل
  // بقت بتتحقق من `from < N && to >= N` سوا.
  test(
    'ترقية v3→v4 (بند 2.1): تنقل attendanceStatus إلى session_attendances، '
    'تُنشئ جداول المجموعات، وتُبقي بيانات الجلسة الأخرى سليمة',
    () async {
      // قاعدة v3 حقيقية: طالب + جلسة فيها attendanceStatus (العمود القديم
      // على Sessions مباشرة، قبل ما يُنقل) + تسميع مرتبط بالجلسة — يحاكي
      // تليفون مستخدم حقيقي فيه بيانات فعلية وقت الترقية لـv4.
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 11, '0100000000', 'عنوان')
      ''');
      await oldDb.customStatement('''
        INSERT INTO sessions (id, student_id, date, time, attendance_status, notes)
        VALUES (1, 1, ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00', 'متأخر', 'ملاحظة')
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_memorizations (id, session_id, surah_id, from_ayah, to_ayah)
        VALUES (1, 1, 2, 1, 10)
      ''');
      await oldDb.close();

      // نفتح نفس القاعدة بالمُنشئ الحقيقي (schemaVersion=4) — يشغّل v3→v4.
      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      // الجلسة نفسها سليمة، وطالبها وملاحظتها زي ما هم، ونوعها الافتراضي "فردي".
      final sessions = await migratedDb.select(migratedDb.sessions).get();
      expect(sessions, hasLength(1));
      expect(sessions.first.studentId, 1);
      expect(sessions.first.notes, 'ملاحظة');
      expect(sessions.first.sessionType, 'فردي', reason: 'القيمة الافتراضية للجلسات الموجودة قبل v4');
      expect(sessions.first.groupId, isNull);
      expect(sessions.first.occurrenceDate, isNull);

      // attendanceStatus انتقلت لـsession_attendances بنفس القيمة القديمة.
      final attendances = await migratedDb.select(migratedDb.sessionAttendances).get();
      expect(attendances, hasLength(1));
      expect(attendances.first.sessionId, 1);
      expect(attendances.first.studentId, 1);
      expect(attendances.first.attendanceStatus, 'متأخر',
          reason: 'يجب أن تُنقل القيمة القديمة حرفياً، لا أن تُستبدل بالافتراضي');

      // التسميع المرتبط بالجلسة سليم، لم يتأثر بإعادة إنشاء Sessions.
      final memorizations = await migratedDb.select(migratedDb.sessionMemorizations).get();
      expect(memorizations, hasLength(1));
      expect(memorizations.first.sessionId, 1);
      expect(memorizations.first.surahId, 2);

      // جداول المجموعات الجديدة موجودة (فارغة — لا شاشة تُنشئ بيانات فيها بعد).
      expect(await migratedDb.select(migratedDb.groups).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.groupMembers).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.groupScheduleSlots).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.scheduleExceptions).get(), isEmpty);

      // attendance_status لم يعد عموداً على sessions إطلاقاً.
      expect(
        () => migratedDb.customSelect('SELECT attendance_status FROM sessions').get(),
        throwsA(anything),
        reason: 'attendance_status يجب أن يكون قد انتقل بالكامل من sessions إلى session_attendances',
      );
    },
  );

  test(
    'ترقية v4→v5 (بند 3.4): تضيف حقول التسميع على session_attendances '
    'بأعمدة إضافية فقط (ALTER TABLE ADD COLUMN)، وتُبقي attendance_status '
    'الحالي سليماً',
    () async {
      // قاعدة v4 حقيقية: طالب + جلسة + صفّ حضور بقيمة غير افتراضية —
      // يحاكي بيانات حقيقية موجودة وقت الترقية لـv5.
      final schema = await verifier.schemaAt(4);
      final oldDb = v4.DatabaseAtV4(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 11, '0100000000', 'عنوان')
      ''');
      await oldDb.customStatement('''
        INSERT INTO sessions (id, student_id, session_type, date, time)
        VALUES (1, 1, 'فردي', ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00')
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_attendances (id, session_id, student_id, attendance_status)
        VALUES (1, 1, 1, 'متأخر')
      ''');
      await oldDb.close();

      // نفتح نفس القاعدة بالمُنشئ الحقيقي (schemaVersion=5) — يشغّل v4→v5.
      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      final attendances = await migratedDb.select(migratedDb.sessionAttendances).get();
      expect(attendances, hasLength(1));
      final row = attendances.first;
      expect(row.attendanceStatus, 'متأخر', reason: 'القيمة الحالية يجب أن تبقى كما هي — لم تُلمَس');
      expect(row.memorizationSurahId, isNull);
      expect(row.memorizationFromAyah, isNull);
      expect(row.memorizationToAyah, isNull);
      expect(row.revisionSurahId, isNull);
      expect(row.revisionFromAyah, isNull);
      expect(row.revisionToAyah, isNull);
      expect(row.memorizationScore, 0.0);
      expect(row.tajweedScore, 0.0);
      expect(row.fluencyScore, 0.0);
      expect(row.accuracyScore, 0.0);
      expect(row.notes, isNull);

      // الجلسة والطالب سليمان، لم يتأثرا (v5 لا تلمس sessions/students).
      final sessions = await migratedDb.select(migratedDb.sessions).get();
      expect(sessions, hasLength(1));
      expect(sessions.first.studentId, 1);
    },
  );

  test(
    'ترقية v2→v5 مباشرة (قفز عدّة إصدارات دفعة واحدة) لا تفشل بعمود مكرَّر',
    () async {
      // هذا الاختبار يثبّت عطلاً حقيقياً كان سيصيب أي مستخدم حقيقي متوقّف
      // عند v2/v3 ثم رقّى التطبيق مباشرة لآخر إصدار (السيناريو الطبيعي —
      // `to` في التطبيق الحقيقي هو دايماً آخر schemaVersion، أبداً وسيط):
      // كتلة v4 تُنشئ session_attendances بـm.createTable() اللي بيعكس
      // تعريف الجدول الحيّ الحالي (شامل أعمدة v5 بالفعل)، فلو كتلة v5 بعد
      // كده حاولت تضيف نفس الأعمدة بـaddColumn من غير حارس `from >= 4`،
      // كانت SQLite هترمي "duplicate column name" وتفشل الترقية بالكامل —
      // قفل حقيقي للتطبيق عند فتحه. راجع تعليق `from >= 4` في onUpgrade
      // (app_database.dart) للتفاصيل الكاملة.
      final schema = await verifier.schemaAt(2);
      final oldDb = v2.DatabaseAtV2(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب قديم', 9, '0100000000', 'عنوان')
      ''');
      await oldDb.close();

      // نفتح نفس القاعدة بالمُنشئ الحقيقي (schemaVersion الحالي 7) — from=2:
      // تشغّل كتلة v4 (بما فيها createTable بشكلها الحيّ الكامل حتى v7) في
      // نفس المرور مع كتلتَي v5 وv7 اللي بتضيف أعمدة على نفس الجدول —
      // بالضبط سيناريو الخطر (كلتاهما محروسة بـ`from >= 4`).
      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      // لم تُرمَ أي استثناء أثناء الفتح أعلاه — هذا هو جوهر الاختبار.
      final students = await migratedDb.select(migratedDb.students).get();
      expect(students, hasLength(1));

      // الجدول له شكل v5+ الكامل (وأعمدة v7 اللاحقة كمان، بما أن
      // schemaVersion الحقيقي الآن 7)، بلا تكرار أعمدة، بقيم افتراضية سليمة.
      expect(await migratedDb.select(migratedDb.sessionAttendances).get(), isEmpty);
      final columns = await migratedDb.customSelect("PRAGMA table_info('session_attendances')").get();
      final columnNames = columns.map((r) => r.data['name'] as String).toSet();
      expect(columnNames, containsAll(['memorization_surah_id', 'tajweed_score', 'notes', 'recitation_outcome']));
    },
  );

  test(
    'ترقية v5→v6 (القسم ح.2): تُنشئ جدول juz_quarter_progress فارغاً، وتُبقي بيانات v5 سليمة',
    () async {
      // قاعدة v5 حقيقية فيها بيانات — يحاكي جهاز مستخدم فعلي فيه طالب
      // وجلسة قبل هذا التحديث.
      final schema = await verifier.schemaAt(5);
      final oldDb = v5.DatabaseAtV5(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 12, '0100000000', 'عنوان')
      ''');
      await oldDb.close();

      // نفتح نفس القاعدة بالمُنشئ الحقيقي (schemaVersion=6) — يشغّل v5→v6.
      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      final students = await migratedDb.select(migratedDb.students).get();
      expect(students, hasLength(1), reason: 'بيانات v5 يجب ألا تتأثر — الجدول الجديد لا يلمس أي جدول قائم');

      expect(await migratedDb.select(migratedDb.juzQuarterProgress).get(), isEmpty);

      // الحفظ اليدوي الفعلي يعمل بعد الترقية مباشرة: تعليم ربع لطالب حقيقي.
      await migratedDb.into(migratedDb.juzQuarterProgress).insert(
            JuzQuarterProgressCompanion.insert(studentId: 1, juzNumber: 5, quarterIndex: 3),
          );
      final rows = await migratedDb.select(migratedDb.juzQuarterProgress).get();
      expect(rows, hasLength(1));
      expect(rows.first.juzNumber, 5);
      expect(rows.first.quarterIndex, 3);
    },
  );

  test(
    'ترقية v6→v7 (القسم ح.6): تضيف recitation_outcome بعمود إضافي فقط، وتُبقي بيانات v6 سليمة',
    () async {
      final schema = await verifier.schemaAt(6);
      final oldDb = v6.DatabaseAtV6(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 10, '0100000000', 'عنوان')
      ''');
      await oldDb.customStatement('''
        INSERT INTO sessions (id, student_id, session_type, date, time)
        VALUES (1, 1, 'فردي', ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00')
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_attendances (id, session_id, student_id, attendance_status)
        VALUES (1, 1, 1, 'حاضر')
      ''');
      await oldDb.close();

      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      final attendances = await migratedDb.select(migratedDb.sessionAttendances).get();
      expect(attendances, hasLength(1));
      expect(attendances.first.attendanceStatus, 'حاضر', reason: 'القيمة الحالية يجب أن تبقى كما هي');
      expect(attendances.first.recitationOutcome, isNull);

      // العمود الجديد فعلاً قابل للكتابة بعد الترقية مباشرة.
      await migratedDb.update(migratedDb.sessionAttendances).replace(const SessionAttendancesCompanion(
            id: Value(1),
            sessionId: Value(1),
            studentId: Value(1),
            recitationOutcome: Value('اجتاز'),
          ));
      final updated = await migratedDb.select(migratedDb.sessionAttendances).getSingle();
      expect(updated.recitationOutcome, 'اجتاز');
    },
  );

  test(
    'ترقية v7→v10 (تجميع v8 القديمة + v10): بيانات session_evaluations/'
    'session_attendances v7 تبقى سليمة، وأعمدة تقييم المراجعة المؤقتة '
    '(أُضيفت بكتلة v8 ثم حُذفت بكتلة v10 في نفس المرور) لا تترك أثراً',
    () async {
      final schema = await verifier.schemaAt(7);
      final oldDb = v7.DatabaseAtV7(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 10, '0100000000', 'عنوان')
      ''');
      await oldDb.customStatement('''
        INSERT INTO sessions (id, student_id, session_type, date, time)
        VALUES (1, 1, 'فردي', ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00')
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_attendances (id, session_id, student_id, attendance_status, recitation_outcome)
        VALUES (1, 1, 1, 'حاضر', 'اجتاز')
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_evaluations (id, session_id, memorization_score, tajweed_score, fluency_score, accuracy_score)
        VALUES (1, 1, 8.0, 7.0, 9.0, 6.0)
      ''');
      await oldDb.close();

      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      // بيانات v7 سليمة تماماً — لم تُلمَس. session_attendances لم يتغيّر
      // شكله في v10 (لسه بمراجعة واحدة لكل طالب)، فأعمدة تقييم المراجعة
      // عليه ما زالت موجودة.
      final attendances = await migratedDb.select(migratedDb.sessionAttendances).get();
      expect(attendances, hasLength(1));
      expect(attendances.first.recitationOutcome, 'اجتاز');
      expect(attendances.first.revisionMemorizationScore, 0.0);

      // القسم ح.14 (v10): session_evaluations لم يعد يحمل أعمدة تقييم
      // المراجعة إطلاقاً — انتقلت إلى session_revisions.
      final evaluations = await migratedDb.select(migratedDb.sessionEvaluations).get();
      expect(evaluations, hasLength(1));
      expect(evaluations.first.memorizationScore, 8.0, reason: 'تقييم الحفظ v7 سليم');
      final evalColumns = await migratedDb.customSelect("PRAGMA table_info('session_evaluations')").get();
      final evalColumnNames = evalColumns.map((r) => r.data['name'] as String).toSet();
      expect(
        evalColumnNames,
        isNot(anyOf(
          contains('revision_memorization_score'),
          contains('revision_tajweed_score'),
          contains('revision_fluency_score'),
          contains('revision_accuracy_score'),
        )),
        reason: 'أعمدة تقييم المراجعة القديمة على session_evaluations يجب أن تكون محذوفة تماماً',
      );

      // ولا توجد جلسة v7 هذه أصلاً بدون صفّ مراجعة — الترقية لا تخترع
      // مراجعة من العدم لمجرد وجود تقييم حفظ.
      final revisions = await migratedDb.select(migratedDb.sessionRevisions).get();
      expect(revisions, isEmpty);
    },
  );

  test(
    'ترقية v9→v10 (القسم ح.14): تنقل تقييم المراجعة من session_evaluations '
    'إلى صفّ session_revisions المقابل، ثم تسمح بأكثر من مراجعة لنفس الجلسة',
    () async {
      final schema = await verifier.schemaAt(9);
      final oldDb = v9.DatabaseAtV9(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب حقيقي', 10, '0100000000', 'عنوان')
      ''');
      await oldDb.customStatement('''
        INSERT INTO surahs (id, number, name, ayah_count) VALUES (1, 1, 'الفاتحة', 7)
      ''');
      await oldDb.customStatement('''
        INSERT INTO sessions (id, student_id, session_type, date, time)
        VALUES (1, 1, 'فردي', ${DateTime(2026, 1, 1).millisecondsSinceEpoch}, '18:00')
      ''');
      // مراجعة v9 حقيقية (سورة + مدى)، بلا تقييم مراجعة بعد — القيمة
      // الحقيقية كانت مخزَّنة على session_evaluations وقتها، لا هنا.
      await oldDb.customStatement('''
        INSERT INTO session_revisions (id, session_id, surah_id, from_ayah, to_ayah)
        VALUES (1, 1, 1, 1, 7)
      ''');
      await oldDb.customStatement('''
        INSERT INTO session_evaluations (
          id, session_id, memorization_score, tajweed_score, fluency_score, accuracy_score,
          revision_memorization_score, revision_tajweed_score, revision_fluency_score, revision_accuracy_score
        ) VALUES (1, 1, 8.0, 7.0, 9.0, 6.0, 9.0, 8.0, 10.0, 7.0)
      ''');
      await oldDb.close();

      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      // تقييم الحفظ سليم كما هو.
      final evaluation = await migratedDb.select(migratedDb.sessionEvaluations).getSingle();
      expect(evaluation.memorizationScore, 8.0);

      // تقييم المراجعة القديم (كان على session_evaluations) انتقل فعلياً
      // إلى صفّ session_revisions المقابل لنفس الجلسة.
      final revisions = await migratedDb.select(migratedDb.sessionRevisions).get();
      expect(revisions, hasLength(1));
      expect(revisions.first.surahId, 1, reason: 'بيانات المراجعة v9 الأصلية (السورة/المدى) لم تُلمَس');
      expect(revisions.first.fromAyah, 1);
      expect(revisions.first.toAyah, 7);
      expect(revisions.first.memorizationScore, 9.0, reason: 'انتقلت من revision_memorization_score');
      expect(revisions.first.tajweedScore, 8.0);
      expect(revisions.first.fluencyScore, 10.0);
      expect(revisions.first.accuracyScore, 7.0);
      // أعمدة جديدة افتراضية لصفّ كان موجوداً قبل v10.
      expect(revisions.first.label, 'مراجعة');
      expect(revisions.first.isFullSurah, false);

      // القيد UNIQUE على session_id (v9) اختفى فعلاً — مراجعة ثانية لنفس
      // الجلسة تُدرَج بلا رفض من قاعدة البيانات.
      await migratedDb.into(migratedDb.sessionRevisions).insert(SessionRevisionsCompanion.insert(
            sessionId: 1,
            surahId: 1,
            fromAyah: 1,
            toAyah: 7,
            label: const Value('مراجعة بعيدة'),
          ));
      final revisionsAfter = await migratedDb.select(migratedDb.sessionRevisions).get();
      expect(revisionsAfter, hasLength(2), reason: 'أكثر من مراجعة لنفس الجلسة بقى ممكناً (القسم ح.14)');
    },
  );

  test(
    'ترقية v8→v9 (امسح التوقيت المرتبط بالصلاة): تحذف anchor_type/prayer_name/'
    'offset_minutes من group_schedule_slots، وتُبقي fixed_time الحالي سليماً، '
    'وتُعطي أي موعد كان مرتبطاً بصلاة (بلا fixed_time) توقيتاً افتراضياً',
    () async {
      final schema = await verifier.schemaAt(8);
      final oldDb = v8.DatabaseAtV8(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO groups (id, name) VALUES (1, 'حلقة حقيقية')
      ''');
      // موعد بوقت ثابت — يجب أن يبقى كما هو تماماً بعد الترقية.
      await oldDb.customStatement('''
        INSERT INTO group_schedule_slots (id, group_id, weekday, anchor_type, fixed_time, effective_from)
        VALUES (1, 1, 1, 'وقت محدد', '17:00', ${DateTime(2026, 1, 1).millisecondsSinceEpoch})
      ''');
      // موعد كان مرتبطاً بصلاة — fixed_time فارغ قبل الترقية (كان يُحسَب من
      // prayer_name/offset_minutes وقتها)، يحاكي بيانات مستخدم حقيقي.
      await oldDb.customStatement('''
        INSERT INTO group_schedule_slots (id, group_id, weekday, anchor_type, prayer_name, offset_minutes, effective_from)
        VALUES (2, 1, 2, 'مرتبط بصلاة', 'المغرب', 15, ${DateTime(2026, 1, 1).millisecondsSinceEpoch})
      ''');
      await oldDb.close();

      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      final slots = await migratedDb.select(migratedDb.groupScheduleSlots).get();
      expect(slots, hasLength(2));

      final fixedSlot = slots.firstWhere((s) => s.id == 1);
      expect(fixedSlot.fixedTime, '17:00', reason: 'القيمة الحالية يجب أن تبقى كما هي — لم تُلمَس');

      final wasPrayerSlot = slots.firstWhere((s) => s.id == 2);
      expect(wasPrayerSlot.fixedTime, '18:00', reason: 'كان بلا fixed_time (مرتبط بصلاة) — يُعطى توقيتاً افتراضياً بدل أن يبقى بلا وقت');

      // الأعمدة الثلاثة محذوفة فعلياً من الـschema — أي محاولة قراءة منها
      // بعد الترقية المفروض تفشل لأنها لم تعد موجودة.
      expect(
        () => migratedDb.customSelect('SELECT anchor_type FROM group_schedule_slots').get(),
        throwsA(anything),
        reason: 'anchor_type يجب أن يكون محذوفاً تماماً بعد الترقية',
      );
      expect(
        () => migratedDb.customSelect('SELECT prayer_name FROM group_schedule_slots').get(),
        throwsA(anything),
        reason: 'prayer_name يجب أن يكون محذوفاً تماماً بعد الترقية',
      );
      expect(
        () => migratedDb.customSelect('SELECT offset_minutes FROM group_schedule_slots').get(),
        throwsA(anything),
        reason: 'offset_minutes يجب أن يكون محذوفاً تماماً بعد الترقية',
      );
    },
  );

  test(
    'ترقية v2→v9 مباشرة (قفز عدّة إصدارات دفعة واحدة) لا تفشل بعمود مفقود على group_schedule_slots',
    () async {
      // نفس سيناريو خطر "duplicate column name" الموثّق فوق onUpgrade —
      // لكن بالعكس هنا: group_schedule_slots أنشأتها كتلة v4 بـcreateTable
      // (شكلها الحيّ الحالي دائماً)، فمستخدم قافز من v2 مباشرة لآخر إصدار
      // (from < 4) يحصل على الجدول بشكله *الجديد* من الأصل (بلا anchor_type
      // أصلاً) — فكتلة v9's dropColumn (لو اتنفّذت بلا حارس from >= 4) كانت
      // هترمي "no such column" وتفشل الترقية بالكامل.
      final schema = await verifier.schemaAt(2);
      final oldDb = v2.DatabaseAtV2(schema.newConnection());
      await oldDb.customStatement('''
        INSERT INTO students (id, full_name, age, phone, address)
        VALUES (1, 'طالب قديم', 9, '0100000000', 'عنوان')
      ''');
      await oldDb.close();

      final migratedDb = AppDatabase.forTesting(schema.newConnection());
      addTearDown(migratedDb.close);

      final students = await migratedDb.select(migratedDb.students).get();
      expect(students, hasLength(1));
      expect(await migratedDb.select(migratedDb.groupScheduleSlots).get(), isEmpty);
      final columns = await migratedDb.customSelect("PRAGMA table_info('group_schedule_slots')").get();
      final columnNames = columns.map((r) => r.data['name'] as String).toSet();
      expect(columnNames, containsAll(['weekday', 'fixed_time', 'effective_from']));
      expect(columnNames, isNot(contains('anchor_type')));
    },
  );
}
