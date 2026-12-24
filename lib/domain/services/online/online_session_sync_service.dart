import 'package:drift/drift.dart';
import '../../../data/local/database/app_database.dart';
import '../../../data/local/database/daos/session_dao.dart';
import '../../../data/local/database/daos/student_dao.dart';
import '../../entities/online/quran_portion.dart';
import '../../entities/online/recitation_evaluation.dart';
import '../../entities/online/recitation_submission.dart';
import '../progress_service.dart';
import 'memorized_juz_sync_service.dart';
import 'quran_portion_resolver.dart';

class OnlineSyncResult {
  const OnlineSyncResult({
    required this.synced,
    this.localStudentId,
    this.localSessionId,
    this.suggestedQuarters = const [],
  });

  const OnlineSyncResult.skippedUnlinked()
      : synced = false,
        localStudentId = null,
        localSessionId = null,
        suggestedQuarters = const [];

  final bool synced;
  final int? localStudentId;
  final int? localSessionId;
  final List<QuarterIntersection> suggestedQuarters;
}

/// Idempotent local `Session` upsert upon online evaluation publication/edit
/// (`TECHNICAL_SPECIFICATION.md §8.1`, `FR-050`–`FR-053`, `RULE-016`, `RULE-017`).
class OnlineSessionSyncService {
  OnlineSessionSyncService({
    required AppDatabase db,
    required StudentDao studentDao,
    required SessionDao sessionDao,
    required ProgressService progressService,
    QuranPortionResolver portionResolver = const QuranPortionResolver(),
    MemorizedJuzSyncService? memorizedJuzSyncService,
  })  : _db = db,
        _studentDao = studentDao,
        _sessionDao = sessionDao,
        _progressService = progressService,
        _portionResolver = portionResolver,
        _memorizedJuzSyncService = memorizedJuzSyncService;

  final AppDatabase _db;
  final StudentDao _studentDao;
  final SessionDao _sessionDao;
  final ProgressService _progressService;
  final QuranPortionResolver _portionResolver;
  final MemorizedJuzSyncService? _memorizedJuzSyncService;

  Future<OnlineSyncResult> syncPublishedEvaluation({
    required RecitationSubmission submission,
    required RecitationEvaluation evaluation,
  }) async {
    if (!evaluation.isPublished || evaluation.recitationOutcome == null) {
      return const OnlineSyncResult.skippedUnlinked();
    }

    final localStudent =
        await _studentDao.findByCloudStudentId(submission.studentId);
    if (localStudent == null) {
      return const OnlineSyncResult.skippedUnlinked();
    }

    final publishedAt = (evaluation.publishedAt ?? DateTime.now()).toLocal();
    final sessionDate =
        DateTime(publishedAt.year, publishedAt.month, publishedAt.day);
    final timeStr =
        '${publishedAt.hour.toString().padLeft(2, '0')}:${publishedAt.minute.toString().padLeft(2, '0')}';

    final sessionId = await _db.transaction<int>(() async {
      final existing =
          await _sessionDao.getByOnlineSubmissionId(submission.id);
      int sid;
      if (existing != null) {
        sid = existing.id;
        await (_db.update(_db.sessions)..where((t) => t.id.equals(sid))).write(
          SessionsCompanion(
            date: Value(sessionDate),
            time: Value(timeStr),
            notes: Value(evaluation.generalNotes),
          ),
        );
      } else {
        sid = await _db.into(_db.sessions).insert(
              SessionsCompanion.insert(
                studentId: Value(localStudent.id),
                sessionType: const Value('فردي'),
                source: const Value('online_recitation'),
                onlineSubmissionId: Value(submission.id),
                date: sessionDate,
                time: timeStr,
                notes: Value(evaluation.generalNotes),
              ),
            );
      }

      // Upsert SessionAttendances with attendanceStatus='حاضر' and outcome.
      final existingAtt = await _sessionDao.getAttendance(sid, localStudent.id);
      if (existingAtt != null) {
        await (_db.update(_db.sessionAttendances)
              ..where((t) => t.id.equals(existingAtt.id)))
            .write(
          SessionAttendancesCompanion(
            attendanceStatus: const Value('حاضر'),
            recitationOutcome: Value(evaluation.recitationOutcome),
          ),
        );
      } else {
        await _sessionDao.insertAttendance(
          SessionAttendancesCompanion.insert(
            sessionId: sid,
            studentId: localStudent.id,
            attendanceStatus: const Value('حاضر'),
            recitationOutcome: Value(evaluation.recitationOutcome),
          ),
        );
      }

      final segments = submission.portion.segments;
      if (submission.portion.recitationType == RecitationType.newMemorization) {
        await _sessionDao.replaceMemorizations(
          sid,
          [
            for (var i = 0; i < segments.length; i++)
              SessionMemorizationsCompanion.insert(
                sessionId: sid,
                surahId: segments[i].surahId,
                fromAyah: segments[i].fromAyah,
                toAyah: segments[i].toAyah,
                isFullSurah: Value(segments[i].isFullSurah),
                sortOrder: Value(i),
              ),
          ],
        );
        await (_db.delete(_db.sessionRevisions)
              ..where((t) => t.sessionId.equals(sid)))
            .go();
        await (_db.delete(_db.sessionEvaluations)
              ..where((t) => t.sessionId.equals(sid)))
            .go();
        if (evaluation.hasScores) {
          await _db.into(_db.sessionEvaluations).insert(
                SessionEvaluationsCompanion.insert(
                  sessionId: sid,
                  memorizationScore: Value(evaluation.memorizationScore!),
                  tajweedScore: Value(evaluation.tajweedScore!),
                  fluencyScore: Value(evaluation.fluencyScore!),
                  accuracyScore: Value(evaluation.accuracyScore!),
                ),
              );
        }
      } else {
        // Revision: clear memorizations & session-level evaluations; store segments in SessionRevisions.
        await (_db.delete(_db.sessionMemorizations)
              ..where((t) => t.sessionId.equals(sid)))
            .go();
        await (_db.delete(_db.sessionEvaluations)
              ..where((t) => t.sessionId.equals(sid)))
            .go();
        await (_db.delete(_db.sessionRevisions)
              ..where((t) => t.sessionId.equals(sid)))
            .go();
        for (var i = 0; i < segments.length; i++) {
          final attachScores = i == 0 && evaluation.hasScores;
          await _db.into(_db.sessionRevisions).insert(
                SessionRevisionsCompanion.insert(
                  sessionId: sid,
                  surahId: segments[i].surahId,
                  fromAyah: segments[i].fromAyah,
                  toAyah: segments[i].toAyah,
                  isFullSurah: Value(segments[i].isFullSurah),
                  label: const Value('مراجعة أونلاين'),
                  sortOrder: Value(i),
                  memorizationScore:
                      Value(attachScores ? evaluation.memorizationScore! : 0.0),
                  tajweedScore:
                      Value(attachScores ? evaluation.tajweedScore! : 0.0),
                  fluencyScore:
                      Value(attachScores ? evaluation.fluencyScore! : 0.0),
                  accuracyScore:
                      Value(attachScores ? evaluation.accuracyScore! : 0.0),
                ),
              );
        }
      }

      return sid;
    });

    // Update ProgressService ONLY for new_memorization (يُعاد is excluded via RULE-017).
    List<QuarterIntersection> suggestions = const [];
    if (submission.portion.recitationType == RecitationType.newMemorization) {
      await _progressService.syncStudentProgress(localStudent.id);
      await _progressService.syncGoalProgress(localStudent.id);
      await _memorizedJuzSyncService?.syncForLocalStudent(localStudent.id);
      if (evaluation.isPassed) {
        suggestions = _portionResolver
            .findIntersectingQuarters(submission.portion.segments);
      }
    }

    return OnlineSyncResult(
      synced: true,
      localStudentId: localStudent.id,
      localSessionId: sessionId,
      suggestedQuarters: suggestions,
    );
  }
}
