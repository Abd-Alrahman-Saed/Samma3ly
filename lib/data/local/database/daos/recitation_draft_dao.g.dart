// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recitation_draft_dao.dart';

// ignore_for_file: type=lint
mixin _$RecitationDraftDaoMixin on DatabaseAccessor<AppDatabase> {
  $OnlineRecitationDraftsTable get onlineRecitationDrafts =>
      attachedDatabase.onlineRecitationDrafts;
  RecitationDraftDaoManager get managers => RecitationDraftDaoManager(this);
}

class RecitationDraftDaoManager {
  final _$RecitationDraftDaoMixin _db;
  RecitationDraftDaoManager(this._db);
  $$OnlineRecitationDraftsTableTableManager get onlineRecitationDrafts =>
      $$OnlineRecitationDraftsTableTableManager(
          _db.attachedDatabase, _db.onlineRecitationDrafts);
}
