// Emit INSERT statements only. No connection, migration or file writes.
// Run: dart run tool/verify_quran_datasets.dart
import 'dart:io';

import 'package:quran_mobile/data/local/database/seeds/juz_quarter_seed.dart';
import 'package:quran_mobile/data/local/database/seeds/mushaf_page_seed.dart';

void main() {
  final pages = mushafPageSeed.map((r) => [r.$1, r.$2, r.$3, r.$4, r.$5]);
  final quarters =
      juzQuarterSeed.map((r) => [r.$1, r.$2, r.$3, r.$4, r.$5, r.$6, r.$7]);

  stdout.writeln('INSERT INTO public.mushaf_pages '
      '(page_number, segment_order, surah_id, from_ayah, to_ayah) VALUES');
  writeRows(pages);
  stdout.writeln('INSERT INTO public.juz_quarters '
      '(global_quarter, juz_number, quarter_index, segment_order, surah_id, from_ayah, to_ayah) VALUES');
  writeRows(quarters);
}

void writeRows(Iterable<List<int>> rows) {
  final values = rows.map((row) => '(${row.join(', ')})');
  stdout.writeln('${values.join(',\n')};');
}
