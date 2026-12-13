import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import '../../../domain/entities/online/quran_portion.dart';
import '../../../domain/entities/online/recitation_draft.dart';
import '../../../domain/repositories/online/recitation_draft_repository.dart';
import '../../local/database/app_database.dart';
import '../../local/database/daos/recitation_draft_dao.dart';

class LocalRecitationDraftRepo implements RecitationDraftRepository {
  LocalRecitationDraftRepo(this._dao);

  final RecitationDraftDao _dao;

  @override
  Future<List<RecitationDraft>> listForOwner(String ownerCloudUserId) async {
    final rows = await _dao.listForOwner(ownerCloudUserId);
    return rows.map(_fromRow).toList();
  }

  @override
  Stream<List<RecitationDraft>> watchForOwner(String ownerCloudUserId) async* {
    yield await listForOwner(ownerCloudUserId);
  }

  @override
  Future<RecitationDraft?> getById({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  }) async {
    final row = await _dao.getById(ownerCloudUserId, clientSubmissionId);
    return row == null ? null : _fromRow(row);
  }

  Future<String?> getTusUploadUrl({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  }) async {
    final row = await _dao.getById(ownerCloudUserId, clientSubmissionId);
    return row?.tusUploadUrl;
  }

  Future<void> saveTusUploadUrl({
    required String clientSubmissionId,
    required String ownerCloudUserId,
    required String? tusUploadUrl,
  }) async {
    final row = await _dao.getById(ownerCloudUserId, clientSubmissionId);
    if (row == null) return;
    await _dao.save(
      ownerCloudUserId,
      row.copyWith(
        tusUploadUrl: Value(tusUploadUrl),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> save(RecitationDraft draft) async {
    final existing =
        await _dao.getById(draft.ownerCloudUserId, draft.clientSubmissionId);
    final row = OnlineRecitationDraft(
      clientSubmissionId: draft.clientSubmissionId,
      ownerCloudUserId: draft.ownerCloudUserId,
      teacherId: existing?.teacherId,
      linkId: draft.linkId,
      assignmentId: draft.assignmentId,
      parentSubmissionId: draft.parentSubmissionId,
      attemptNumber: existing?.attemptNumber ?? 1,
      recitationType: draft.portion.recitationType.dbValue,
      selectionMode: draft.portion.selectionMode.dbValue,
      selectionMetaJson: jsonEncode(draft.portion.toSelectionMeta()),
      segmentsJson: jsonEncode([
        for (final s in draft.portion.segments) s.toJson(),
      ]),
      portionLabelAr: draft.portion.portionLabelAr,
      studentNotes: draft.studentNotes,
      localAudioPath: draft.localAudioPath,
      durationSec: draft.audioDurationSec,
      sizeBytes: draft.audioSizeBytes,
      status: _statusToDb(draft.syncStatus),
      tusUploadUrl: existing?.tusUploadUrl,
      lastErrorAr: draft.lastError,
      createdAt: draft.createdAt,
      updatedAt: draft.updatedAt,
    );
    await _dao.save(draft.ownerCloudUserId, row);
  }

  @override
  Future<void> updateSyncStatus({
    required String clientSubmissionId,
    required String ownerCloudUserId,
    required DraftSyncStatus syncStatus,
    String? lastError,
  }) async {
    final row = await _dao.getById(ownerCloudUserId, clientSubmissionId);
    if (row == null) return;
    await _dao.save(
      ownerCloudUserId,
      row.copyWith(
        status: _statusToDb(syncStatus),
        lastErrorAr: Value(lastError),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> delete({
    required String clientSubmissionId,
    required String ownerCloudUserId,
  }) async {
    final row = await _dao.getById(ownerCloudUserId, clientSubmissionId);
    if (row != null) {
      final f = File(row.localAudioPath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
      await _dao.deleteById(ownerCloudUserId, clientSubmissionId);
    }
  }

  @override
  Future<void> deleteAllForOwner(String ownerCloudUserId) async {
    final rows = await _dao.listForOwner(ownerCloudUserId);
    for (final row in rows) {
      final f = File(row.localAudioPath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    await _dao.clearForOwner(ownerCloudUserId);
  }

  static String _statusToDb(DraftSyncStatus status) => switch (status) {
        DraftSyncStatus.draftLocal => 'draft_local',
        DraftSyncStatus.uploading => 'uploading',
        DraftSyncStatus.uploadFailed => 'upload_failed',
      };

  static DraftSyncStatus _statusFromDb(String status) => switch (status) {
        'uploading' => DraftSyncStatus.uploading,
        'upload_failed' => DraftSyncStatus.uploadFailed,
        _ => DraftSyncStatus.draftLocal,
      };

  RecitationDraft _fromRow(OnlineRecitationDraft row) {
    final meta = (jsonDecode(row.selectionMetaJson) as Map<String, dynamic>);
    final rawSegs = (jsonDecode(row.segmentsJson) as List<dynamic>);
    final segments = [
      for (final s in rawSegs)
        QuranSegment.fromJson(s as Map<String, dynamic>),
    ];
    final recType = row.recitationType == 'revision'
        ? RecitationType.revision
        : RecitationType.newMemorization;
    final selMode = switch (row.selectionMode) {
      'full_surah' => SelectionMode.fullSurah,
      'page_range' => SelectionMode.pageRange,
      'juz_quarter' => SelectionMode.juzQuarter,
      _ => SelectionMode.surahAyah,
    };

    return RecitationDraft(
      clientSubmissionId: row.clientSubmissionId,
      ownerCloudUserId: row.ownerCloudUserId,
      linkId: row.linkId,
      assignmentId: row.assignmentId,
      parentSubmissionId: row.parentSubmissionId,
      portion: QuranPortion(
        recitationType: recType,
        selectionMode: selMode,
        segments: segments,
        portionLabelAr: row.portionLabelAr,
        fromPage: meta['from_page'] as int?,
        toPage: meta['to_page'] as int?,
        juzNumber: meta['juz_number'] as int?,
        fromQuarter: meta['from_quarter'] as int?,
        toQuarter: meta['to_quarter'] as int?,
      ),
      studentNotes: row.studentNotes,
      localAudioPath: row.localAudioPath,
      audioDurationSec: row.durationSec,
      audioSizeBytes: row.sizeBytes,
      syncStatus: _statusFromDb(row.status),
      lastError: row.lastErrorAr,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
