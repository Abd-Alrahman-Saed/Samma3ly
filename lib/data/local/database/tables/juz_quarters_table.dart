import 'package:drift/drift.dart';
import 'surahs_table.dart';

class JuzQuarters extends Table {
  IntColumn get globalQuarter => integer()();
  IntColumn get juzNumber => integer()();
  IntColumn get quarterIndex => integer()();
  IntColumn get segmentOrder => integer()();
  IntColumn get surahId => integer().references(Surahs, #id)();
  IntColumn get fromAyah => integer()();
  IntColumn get toAyah => integer()();

  @override
  Set<Column> get primaryKey => {globalQuarter, segmentOrder};
}
