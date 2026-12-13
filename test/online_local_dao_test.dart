import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/audio_cache_dao.dart';
import 'package:quran_mobile/data/local/database/daos/quran_reference_dao.dart';
import 'package:quran_mobile/data/local/database/daos/recitation_draft_dao.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
  });

  test('reference segments stay in Mushaf order across surah boundaries',
      () async {
    final dao = QuranReferenceDao(db);
    expect((await dao.page(106)).map((r) => r.surahId), [4, 5]);
    expect((await dao.quarter(1)).map((r) => r.surahId), [1, 2]);
    expect((await dao.page(604)).last.surahId, 114);
    expect((await dao.quarter(240)).last.surahId, 114);
    expect(await dao.page(605), isEmpty);
    expect(await dao.quarter(0), isEmpty);
  });

  test('draft writes cannot reassign or overwrite another account’s key',
      () async {
    final dao = RecitationDraftDao(db);
    final draft = OnlineRecitationDraft(
      clientSubmissionId: 'id',
      ownerCloudUserId: 'A',
      attemptNumber: 1,
      recitationType: 'new',
      selectionMode: 'page',
      selectionMetaJson: '{}',
      segmentsJson: '[]',
      portionLabelAr: '١',
      localAudioPath: 'a.m4a',
      durationSec: 5,
      sizeBytes: 42,
      status: 'draft',
      createdAt: now,
      updatedAt: now,
    );
    expect(await dao.save('B', draft), isFalse);
    expect(await dao.save('A', draft), isTrue);
    final updated = draft.copyWith(status: 'uploading');
    expect(await dao.save('A', updated), isTrue);
    final other = draft.copyWith(ownerCloudUserId: 'B');
    expect(await dao.save('B', other), isFalse);
    expect(await dao.save('A', other), isFalse);
    expect(await dao.getById('B', 'id'), isNull);
    expect(await dao.listForOwner('B'), isEmpty);
    expect(await dao.deleteById('B', 'id'), 0);
    expect(
        await dao.save('B', other.copyWith(clientSubmissionId: 'b')), isTrue);
    expect(await dao.clearForOwner('B'), 1);
    expect(await dao.listForOwner('A'), [updated]);
    expect(await dao.getById('A', 'id'), updated);
    expect(await dao.deleteById('A', 'id'), 1);
  });

  test('cache access and cleanup are owner-scoped and ordered by last use',
      () async {
    await db.customStatement(
        "INSERT INTO students(full_name,age,phone,address) VALUES ('Test',12,'','')");
    final dao = AudioCacheDao(db);
    final row = AudioCacheEntry(
      submissionId: 'id',
      ownerCloudUserId: 'A',
      filePath: 'a.m4a',
      sizeBytes: 42,
      lastAccessedAt: now,
      createdAt: now,
    );
    expect(await dao.save('B', row), isFalse);
    expect(await dao.save('A', row), isTrue);
    final updated =
        row.copyWith(lastAccessedAt: now.add(const Duration(days: 1)));
    expect(await dao.save('A', updated), isTrue);
    final other = row.copyWith(ownerCloudUserId: 'B');
    expect(await dao.save('B', other), isFalse);
    expect(await dao.save('A', other), isFalse);
    expect(await dao.getById('B', 'id'), isNull);
    expect(await dao.listForOwner('B'), isEmpty);
    expect(await dao.deleteById('B', 'id'), 0);
    expect(await dao.save('B', other.copyWith(submissionId: 'b')), isTrue);
    expect(await dao.clearForOwner('B'), 1);
    expect(await dao.getById('A', 'id'), updated);
    final older = row.copyWith(submissionId: 'older');
    expect(await dao.save('A', older), isTrue);
    expect(await dao.listForOwner('A'), [older, updated]);
    expect(await dao.deleteById('A', 'id'), 1);
    expect(await dao.clearForOwner('A'), 1);
    expect((await db.select(db.students).getSingle()).fullName, 'Test');
  });
}
