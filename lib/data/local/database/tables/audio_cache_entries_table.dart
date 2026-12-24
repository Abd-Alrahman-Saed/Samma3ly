import 'package:drift/drift.dart';

class AudioCacheEntries extends Table {
  TextColumn get submissionId => text()();
  TextColumn get ownerCloudUserId => text()();
  TextColumn get filePath => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get lastAccessedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {submissionId};
}
