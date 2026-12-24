import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/juz_quarters_table.dart';
import '../tables/mushaf_pages_table.dart';

part 'quran_reference_dao.g.dart';

@DriftAccessor(tables: [MushafPages, JuzQuarters])
class QuranReferenceDao extends DatabaseAccessor<AppDatabase>
    with _$QuranReferenceDaoMixin {
  QuranReferenceDao(super.db);

  Future<List<MushafPage>> page(int number) => (select(mushafPages)
        ..where((t) => t.pageNumber.equals(number))
        ..orderBy([(t) => OrderingTerm.asc(t.segmentOrder)]))
      .get();

  Future<List<JuzQuarter>> quarter(int number) => (select(juzQuarters)
        ..where((t) => t.globalQuarter.equals(number))
        ..orderBy([(t) => OrderingTerm.asc(t.segmentOrder)]))
      .get();
}
