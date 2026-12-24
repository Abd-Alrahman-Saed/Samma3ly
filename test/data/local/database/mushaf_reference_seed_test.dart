import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/utils/quran_utils.dart';
import 'package:quran_mobile/data/local/database/seeds/juz_quarter_seed.dart';
import 'package:quran_mobile/data/local/database/seeds/mushaf_page_seed.dart';

import '../../../helpers/test_database.dart';

void verifySegments(List<List<int>> rows, int total, String digest) {
  var unit = 0;
  var order = 0;
  var surah = 1;
  var ayah = 1;
  var count = 0;
  for (final row in rows) {
    if (row.first != unit) {
      expect(row.first, ++unit);
      order = 0;
    }
    final segment = row.sublist(row.length - 4);
    expect(segment[0], ++order);
    expect(segment[1], surah);
    expect(segment[2], ayah);
    final last = QuranUtils.getAyahCount(surah);
    expect(segment[3], inInclusiveRange(ayah, last));
    count += segment[3] - ayah + 1;
    ayah = segment[3] + 1;
    if (ayah > last) {
      surah++;
      ayah = 1;
    }
  }
  expect(unit, total);
  expect(count, 6236);
  expect((surah, ayah), (115, 1));
  // Detect even a contiguous boundary shift away from the verified sources.
  expect(sha256.convert(utf8.encode(jsonEncode(rows))).toString(), digest);
}

void main() {
  test('all 604 pages cover every ayah once in canonical order', () {
    verifySegments([
      for (final r in mushafPageSeed) [r.$1, r.$2, r.$3, r.$4, r.$5]
    ], 604, '8b651ced715e04ad3ffac6d9ca2e23980f0d60ba8a839d5e4da0dfd126015460');
    expect(mushafPageSeed.take(2), [(1, 1, 1, 1, 7), (2, 1, 2, 1, 5)]);
    expect(mushafPageSeed.where((r) => r.$1 == 604),
        [(604, 1, 112, 1, 4), (604, 2, 113, 1, 5), (604, 3, 114, 1, 6)]);
  });

  test('240 consecutive quarters match all 30 seeded Juz starts', () async {
    verifySegments([
      for (final r in juzQuarterSeed) [r.$1, r.$2, r.$3, r.$4, r.$5, r.$6, r.$7]
    ], 240, 'ebc17056090c277072c8da22d1d31926edbb44f76e5854fc3193c96e2fd57f1b');
    final db = openTestDatabase();
    addTearDown(db.close);
    final ranges = await db.select(db.juzSurahRanges).get();
    final starts = <int, (int, int)>{};
    for (final r in juzQuarterSeed) {
      expect(r.$2, (r.$1 - 1) ~/ 8 + 1);
      expect(r.$3, (r.$1 - 1) % 8 + 1);
      if (r.$3 == 1 && r.$4 == 1) starts[r.$2] = (r.$5, r.$6);
    }
    expect(starts, hasLength(30));
    for (var j = 1; j <= 30; j++) {
      final first = ranges
          .where((r) => r.juzNumber == j)
          .reduce((a, b) => a.surahId < b.surahId ? a : b);
      expect(starts[j], (first.surahId, first.fromAyah), reason: 'Juz $j');
    }
  });
}
