import 'package:drift/drift.dart';

class OnlineRecitationDrafts extends Table {
  TextColumn get clientSubmissionId => text()();
  TextColumn get ownerCloudUserId => text()();
  TextColumn get teacherId => text().nullable()();
  TextColumn get linkId => text().nullable()();
  TextColumn get assignmentId => text().nullable()();
  TextColumn get parentSubmissionId => text().nullable()();
  IntColumn get attemptNumber => integer().withDefault(const Constant(1))();
  TextColumn get recitationType => text()();
  TextColumn get selectionMode => text()();
  TextColumn get selectionMetaJson => text()();
  TextColumn get segmentsJson => text()();
  TextColumn get portionLabelAr => text()();
  TextColumn get studentNotes => text().nullable()();
  TextColumn get localAudioPath => text()();
  IntColumn get durationSec => integer()();
  IntColumn get sizeBytes => integer()();
  TextColumn get status => text()();
  TextColumn get tusUploadUrl => text().nullable()();
  TextColumn get lastErrorAr => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {clientSubmissionId};
}
