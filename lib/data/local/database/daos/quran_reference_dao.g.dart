// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quran_reference_dao.dart';

// ignore_for_file: type=lint
mixin _$QuranReferenceDaoMixin on DatabaseAccessor<AppDatabase> {
  $SurahsTable get surahs => attachedDatabase.surahs;
  $MushafPagesTable get mushafPages => attachedDatabase.mushafPages;
  $JuzQuartersTable get juzQuarters => attachedDatabase.juzQuarters;
  QuranReferenceDaoManager get managers => QuranReferenceDaoManager(this);
}

class QuranReferenceDaoManager {
  final _$QuranReferenceDaoMixin _db;
  QuranReferenceDaoManager(this._db);
  $$SurahsTableTableManager get surahs =>
      $$SurahsTableTableManager(_db.attachedDatabase, _db.surahs);
  $$MushafPagesTableTableManager get mushafPages =>
      $$MushafPagesTableTableManager(_db.attachedDatabase, _db.mushafPages);
  $$JuzQuartersTableTableManager get juzQuarters =>
      $$JuzQuartersTableTableManager(_db.attachedDatabase, _db.juzQuarters);
}
