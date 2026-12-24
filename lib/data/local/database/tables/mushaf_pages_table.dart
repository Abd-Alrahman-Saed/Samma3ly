import 'package:drift/drift.dart';
import 'surahs_table.dart';

class MushafPages extends Table {
  IntColumn get pageNumber => integer()();
  IntColumn get segmentOrder => integer()();
  IntColumn get surahId => integer().references(Surahs, #id)();
  IntColumn get fromAyah => integer()();
  IntColumn get toAyah => integer()();

  @override
  Set<Column> get primaryKey => {pageNumber, segmentOrder};
}
