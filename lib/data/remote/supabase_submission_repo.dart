import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/quran_portion.dart';
import '../../domain/entities/online/quota_status.dart';
import '../../domain/entities/online/recitation_submission.dart';
import '../../domain/repositories/online/submission_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseSubmissionRepo implements SubmissionRepository {
  SupabaseSubmissionRepo({SupabaseClient? clientOverride})
      : _clientOverride = clientOverride;

  final SupabaseClient? _clientOverride;

  SupabaseClient _requireClient() {
    final c = _clientOverride ?? SupabaseClientFactory.clientOrNull;
    if (c == null) {
      throw const AppError.network(
        message: 'الميزات السحابية غير مفعلة في هذه النسخة.',
      );
    }
    return c;
  }

  String _requireUid(SupabaseClient client) {
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();
    return uid;
  }

  @override
  Future<UploadInitiationResult> initiateUpload({
    required String clientSubmissionId,
    required String teacherId,
    required String linkId,
    required QuranPortion portion,
    required int expectedSizeBytes,
    required int durationSec,
    String? assignmentId,
    String? parentSubmissionId,
    String? studentNotes,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'initiate-upload',
        body: {
          'client_submission_id': clientSubmissionId,
          'teacher_id': teacherId,
          'link_id': linkId,
          'assignment_id': assignmentId,
          'parent_submission_id': parentSubmissionId,
          'size_bytes': expectedSizeBytes,
          'duration_sec': durationSec,
          'recitation_type': portion.recitationType.dbValue,
          'selection_mode': portion.selectionMode.dbValue,
          'selection_meta': portion.toSelectionMeta(),
          'segments': [
            for (final s in portion.segments)
              {
                'surah_id': s.surahId,
                'from_ayah': s.fromAyah,
                'to_ayah': s.toAyah,
                'is_full_surah': s.isFullSurah,
              },
          ],
          'student_notes': studentNotes,
        },
      );
      if (res.status != 200) {
        throw FunctionException(status: res.status, details: res.data);
      }
      final data = res.data as Map<String, dynamic>;
      return UploadInitiationResult(
        alreadyFinalized: (data['already_finalized'] as bool?) ?? false,
        submissionId: data['submission_id'] as String?,
        uploadMode: data['upload_mode'] as String?,
        signedUploadUrl: data['signed_upload_url'] as String?,
        storagePath: data['storage_path'] as String?,
        token: (data['signed_token'] ?? data['token']) as String?,
        objectPresent: (data['object_present'] as bool?) ?? false,
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<String> finalizeSubmission({
    required String clientSubmissionId,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'finalize-submission',
        body: {'client_submission_id': clientSubmissionId},
      );
      if (res.status != 200 && res.status != 201) {
        throw FunctionException(status: res.status, details: res.data);
      }
      final data = res.data as Map<String, dynamic>;
      return data['submission_id'] as String;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<String> getSignedAudioUrl(String submissionId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'get-audio-url',
        body: {'submission_id': submissionId},
      );
      if (res.status != 200) {
        throw FunctionException(status: res.status, details: res.data);
      }
      final data = res.data as Map<String, dynamic>;
      return data['signed_url'] as String;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> withdrawSubmission(String submissionId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'lifecycle-action',
        body: {
          'action': 'withdraw_submission',
          'submission_id': submissionId,
        },
      );
      if (res.status != 200) {
        throw FunctionException(status: res.status, details: res.data);
      }
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<RecitationSubmission?> getSubmissionById(String submissionId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final row = await client
          .from('recitation_submissions')
          .select(
            '*, segments:recitation_submission_segments(*), evaluation:recitation_evaluations(recitation_outcome, status), student:profiles!recitation_submissions_student_id_fkey(display_name), teacher:profiles!recitation_submissions_teacher_id_fkey(display_name)',
          )
          .eq('id', submissionId)
          .maybeSingle();
      return row == null ? null : _fromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<RecitationSubmission>> listStudentSubmissions({
    SubmissionStatus? status,
    int offset = 0,
    int limit = 20,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      var query = client
          .from('recitation_submissions')
          .select(
            '*, segments:recitation_submission_segments(*), evaluation:recitation_evaluations(recitation_outcome, status), student:profiles!recitation_submissions_student_id_fkey(display_name), teacher:profiles!recitation_submissions_teacher_id_fkey(display_name)',
          )
          .eq('student_id', uid);
      if (status != null) query = query.eq('status', _statusToDb(status));
      final rows = await query
          .order('submitted_at', ascending: false)
          .range(offset, offset + limit - 1);
      return rows.map<RecitationSubmission>(_fromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<RecitationSubmission>> listTeacherInbox({
    SubmissionStatus? status,
    String? studentId,
    RecitationType? recitationType,
    int offset = 0,
    int limit = 20,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      var query = client
          .from('recitation_submissions')
          .select(
            '*, segments:recitation_submission_segments(*), evaluation:recitation_evaluations(recitation_outcome, status), student:profiles!recitation_submissions_student_id_fkey(display_name), teacher:profiles!recitation_submissions_teacher_id_fkey(display_name)',
          )
          .eq('teacher_id', uid);
      if (status != null) query = query.eq('status', _statusToDb(status));
      if (studentId != null) query = query.eq('student_id', studentId);
      if (recitationType != null) {
        query = query.eq('recitation_type', recitationType.dbValue);
      }
      final rows = await query
          .order('submitted_at', ascending: false)
          .range(offset, offset + limit - 1);
      return rows.map<RecitationSubmission>(_fromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<QuotaStatus> fetchStudentQuotaStatus() async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final now = DateTime.now().toUtc();
      final utcDayStart =
          DateTime.utc(now.year, now.month, now.day).toIso8601String();
      final monthAgo = now.subtract(const Duration(days: 30)).toIso8601String();
      final recentRows = await client
          .from('recitation_submissions')
          .select('submitted_at')
          .eq('student_id', uid)
          .eq('submission_mode', 'audio_recording')
          .not('status', 'in', '(withdrawn,cancelled)')
          .gte('submitted_at', monthAgo);

      final pendingRows = await client
          .from('recitation_submissions')
          .select('id')
          .eq('student_id', uid)
          .eq('submission_mode', 'audio_recording')
          .inFilter('status', ['submitted', 'in_review']);

      var today = 0;
      for (final r in recentRows) {
        final submittedAt = r['submitted_at'] as String;
        if (submittedAt.compareTo(utcDayStart) >= 0) today++;
      }

      return QuotaStatus(
        usedToday: today,
        maxPerDay: 4,
        usedLast30Days: recentRows.length,
        maxPer30Days: 125,
        pendingCount: pendingRows.length,
        maxPending: 5,
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  static String _statusToDb(SubmissionStatus s) => switch (s) {
        SubmissionStatus.submitted => 'submitted',
        SubmissionStatus.inReview => 'in_review',
        SubmissionStatus.evaluated => 'evaluated',
        SubmissionStatus.withdrawn => 'withdrawn',
        SubmissionStatus.cancelled => 'cancelled',
        SubmissionStatus.expired => 'expired',
      };

  static SubmissionStatus _statusFromDb(String s) => switch (s) {
        'in_review' => SubmissionStatus.inReview,
        'evaluated' => SubmissionStatus.evaluated,
        'withdrawn' => SubmissionStatus.withdrawn,
        'cancelled' => SubmissionStatus.cancelled,
        'expired' => SubmissionStatus.expired,
        _ => SubmissionStatus.submitted,
      };

  static AudioStatus _audioStatusFromDb(String s) => switch (s) {
        'expired' => AudioStatus.expired,
        'deleted' => AudioStatus.deleted,
        'none' => AudioStatus.none,
        _ => AudioStatus.available,
      };

  static SubmissionMode _submissionModeFromDb(String? s) => switch (s) {
        'live_call' => SubmissionMode.liveCall,
        _ => SubmissionMode.audioRecording,
      };

  RecitationSubmission _fromRow(Map<String, dynamic> row) =>
      parseSubmissionRow(row);

  @visibleForTesting
  static RecitationSubmission parseSubmissionRow(Map<String, dynamic> row) {
    final rawSegs = (row['segments'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
      ..sort(
        (a, b) => (a['segment_order'] as int).compareTo(b['segment_order'] as int),
      );
    final segments = [
      for (final s in rawSegs)
        QuranSegment(
          segmentOrder: s['segment_order'] as int,
          surahId: s['surah_id'] as int,
          fromAyah: s['from_ayah'] as int,
          toAyah: s['to_ayah'] as int,
          isFullSurah: (s['is_full_surah'] as bool?) ?? false,
        ),
    ];

    final recType = (row['recitation_type'] as String) == 'revision'
        ? RecitationType.revision
        : RecitationType.newMemorization;
    final selMode = switch (row['selection_mode'] as String) {
      'full_surah' => SelectionMode.fullSurah,
      'page_range' => SelectionMode.pageRange,
      'juz_quarter' => SelectionMode.juzQuarter,
      _ => SelectionMode.surahAyah,
    };

    return RecitationSubmission(
      id: row['id'] as String,
      clientSubmissionId: row['client_submission_id'] as String,
      linkId: row['link_id'] as String,
      teacherId: row['teacher_id'] as String,
      studentId: row['student_id'] as String,
      studentDisplayName:
          (row['student'] as Map<String, dynamic>?)?['display_name'] as String?,
      teacherDisplayName:
          (row['teacher'] as Map<String, dynamic>?)?['display_name'] as String?,
      assignmentId: row['assignment_id'] as String?,
      parentSubmissionId: row['parent_submission_id'] as String?,
      attemptNumber: (row['attempt_number'] as int?) ?? 1,
      submissionMode:
          _submissionModeFromDb(row['submission_mode'] as String?),
      portion: QuranPortion(
        recitationType: recType,
        selectionMode: selMode,
        segments: segments,
        portionLabelAr: (row['portion_label_ar'] as String?) ?? '',
        fromPage: row['from_page'] as int?,
        toPage: row['to_page'] as int?,
        juzNumber: row['juz_number'] as int?,
        fromQuarter: row['from_quarter'] as int?,
        toQuarter: row['to_quarter'] as int?,
      ),
      studentNotes: row['student_notes'] as String?,
      status: _statusFromDb((row['status'] as String?) ?? 'submitted'),
      audioStoragePath: row['audio_storage_path'] as String?,
      audioSizeBytes: row['audio_size_bytes'] as int?,
      audioDurationSec: row['audio_duration_sec'] as int?,
      audioMimeType: (row['audio_mime_type'] as String?) ?? 'audio/mp4',
      audioStatus:
          _audioStatusFromDb((row['audio_status'] as String?) ?? 'available'),
      audioExpiresAt: row['audio_expires_at'] != null
          ? DateTime.parse(row['audio_expires_at'] as String)
          : null,
      reminderStage: (row['reminder_stage'] as int?) ?? 0,
      submittedAt: DateTime.parse(row['submitted_at'] as String),
      reviewStartedAt: row['review_started_at'] != null
          ? DateTime.tryParse(row['review_started_at'] as String)
          : null,
      evaluatedAt: row['evaluated_at'] != null
          ? DateTime.tryParse(row['evaluated_at'] as String)
          : null,
      updatedAt: row['updated_at'] != null
          ? DateTime.tryParse(row['updated_at'] as String)
          : null,
      publishedOutcome: _extractPublishedOutcome(row['evaluation']),
    );
  }

  static String? _extractPublishedOutcome(dynamic raw) {
    Map<String, dynamic>? evalMap;
    if (raw is Map<String, dynamic>) {
      evalMap = raw;
    } else if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
      evalMap = raw.first as Map<String, dynamic>;
    }
    if (evalMap == null) return null;
    if (evalMap['status'] != 'published') return null;
    return evalMap['recitation_outcome'] as String?;
  }
}
