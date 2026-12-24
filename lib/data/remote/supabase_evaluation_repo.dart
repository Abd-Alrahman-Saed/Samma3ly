import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/quran_portion.dart';
import '../../domain/entities/online/recitation_evaluation.dart';
import '../../domain/entities/online/timestamp_note.dart';
import '../../domain/repositories/online/evaluation_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseEvaluationRepo implements EvaluationRepository {
  SupabaseEvaluationRepo({SupabaseClient? clientOverride})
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
  Future<void> startSubmissionReview(String submissionId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_start_submission_review',
        params: {'p_submission_id': submissionId},
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<RecitationEvaluation?> getEvaluationForSubmission(
    String submissionId,
  ) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final row = await client
          .from('recitation_evaluations')
          .select('*, notes:evaluation_timestamp_notes(*)')
          .eq('submission_id', submissionId)
          .maybeSingle();
      return row == null ? null : _fromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<RecitationEvaluation> saveDraftEvaluation({
    required String submissionId,
    required String studentId,
    String? recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    List<TimestampNote>? timestampNotes,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      await startSubmissionReview(submissionId);
      final evalRow = await client
          .from('recitation_evaluations')
          .upsert(
            {
              'submission_id': submissionId,
              'teacher_id': uid,
              'student_id': studentId,
              'status': 'draft',
              'recitation_outcome': recitationOutcome,
              'memorization_score': memorizationScore,
              'tajweed_score': tajweedScore,
              'fluency_score': fluencyScore,
              'accuracy_score': accuracyScore,
              'general_notes': generalNotes?.trim().isEmpty == true
                  ? null
                  : generalNotes?.trim(),
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            onConflict: 'submission_id',
          )
          .select()
          .single();

      final evalId = evalRow['id'] as String;
      if (timestampNotes != null) {
        await client
            .from('evaluation_timestamp_notes')
            .delete()
            .eq('evaluation_id', evalId);
        if (timestampNotes.isNotEmpty) {
          await client.from('evaluation_timestamp_notes').insert([
            for (final n in timestampNotes)
              {
                'evaluation_id': evalId,
                'timestamp_ms': n.timestampMs,
                'surah_id': n.surahId,
                'ayah_number': n.ayahNumber,
                'category': n.category,
                'note_text': n.noteText.trim(),
              },
          ]);
        }
      }

      final full = await getEvaluationForSubmission(submissionId);
      if (full == null) {
        throw const AppError.unknown(message: 'تعذر حفظ المسودة.');
      }
      return full;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<FeedbackUploadInitiationResult> initiateFeedbackUpload({
    required String submissionId,
    required String clientFeedbackId,
    required int expectedSizeBytes,
    required int durationSec,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'initiate-feedback-upload',
        body: {
          'submission_id': submissionId,
          'client_feedback_id': clientFeedbackId,
          'size_bytes': expectedSizeBytes,
          'duration_sec': durationSec,
        },
      );
      if (res.status != 200) {
        throw FunctionException(status: res.status, details: res.data);
      }
      final data = res.data as Map<String, dynamic>;
      return FeedbackUploadInitiationResult(
        alreadyVerified: (data['already_verified'] as bool?) ?? false,
        signedUploadUrl: data['signed_upload_url'] as String?,
        storagePath: data['storage_path'] as String?,
        objectPresent: (data['object_present'] as bool?) ?? false,
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> finalizeFeedbackUpload({
    required String clientFeedbackId,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'finalize-feedback-upload',
        body: {'client_feedback_id': clientFeedbackId},
      );
      if (res.status != 200 && res.status != 201) {
        throw FunctionException(status: res.status, details: res.data);
      }
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<String> getFeedbackAudioUrl(String evaluationId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'get-audio-url',
        body: {
          'kind': 'feedback',
          'evaluation_id': evaluationId,
        },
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
  Future<RecitationEvaluation> publishEvaluation({
    required String submissionId,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> timestampNotes,
    String? feedbackIntentId,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_publish_evaluation',
        params: {
          'p_submission_id': submissionId,
          'p_outcome': recitationOutcome,
          'p_mem_score': memorizationScore,
          'p_tajweed_score': tajweedScore,
          'p_fluency_score': fluencyScore,
          'p_accuracy_score': accuracyScore,
          'p_general_notes': generalNotes?.trim().isEmpty == true
              ? null
              : generalNotes?.trim(),
          'p_timestamp_notes': _encodeNotes(timestampNotes),
          if (feedbackIntentId != null)
            'p_feedback_intent_id': feedbackIntentId,
        },
      );
      final full = await getEvaluationForSubmission(submissionId);
      if (full == null) {
        throw const AppError.unknown(message: 'تعذر تحميل التقييم المنشور.');
      }
      return full;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<RecitationEvaluation> editPublishedEvaluation({
    required String evaluationId,
    required int expectedVersion,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> timestampNotes,
    String? feedbackIntentId,
    bool removeFeedbackAudio = false,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_edit_published_evaluation',
        params: {
          'p_evaluation_id': evaluationId,
          'p_expected_version': expectedVersion,
          'p_outcome': recitationOutcome,
          'p_mem_score': memorizationScore,
          'p_tajweed_score': tajweedScore,
          'p_fluency_score': fluencyScore,
          'p_accuracy_score': accuracyScore,
          'p_general_notes': generalNotes?.trim().isEmpty == true
              ? null
              : generalNotes?.trim(),
          'p_timestamp_notes': _encodeNotes(timestampNotes),
          if (feedbackIntentId != null)
            'p_feedback_intent_id': feedbackIntentId,
          if (removeFeedbackAudio) 'p_remove_feedback_audio': true,
        },
      );
      final row = await client
          .from('recitation_evaluations')
          .select('*, notes:evaluation_timestamp_notes(*)')
          .eq('id', evaluationId)
          .single();
      return _fromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<LiveEvaluationPublishResult> publishLiveEvaluation({
    required String clientSubmissionId,
    required String studentId,
    required QuranPortion portion,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> notes,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_publish_live_evaluation',
        params: buildLiveEvaluationParams(
          clientSubmissionId: clientSubmissionId,
          studentId: studentId,
          portion: portion,
          recitationOutcome: recitationOutcome,
          memorizationScore: memorizationScore,
          tajweedScore: tajweedScore,
          fluencyScore: fluencyScore,
          accuracyScore: accuracyScore,
          generalNotes: generalNotes,
          notes: notes,
        ),
      );
      return parseLivePublishResult(raw as Map<String, dynamic>);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @visibleForTesting
  static Map<String, dynamic> buildLiveEvaluationParams({
    required String clientSubmissionId,
    required String studentId,
    required QuranPortion portion,
    required String recitationOutcome,
    double? memorizationScore,
    double? tajweedScore,
    double? fluencyScore,
    double? accuracyScore,
    String? generalNotes,
    required List<TimestampNote> notes,
  }) {
    return {
      'p_client_submission_id': clientSubmissionId,
      'p_student_id': studentId,
      'p_recitation_type': portion.recitationType.dbValue,
      'p_selection_mode': portion.selectionMode.dbValue,
      'p_selection_meta': portion.toSelectionMeta(),
      'p_segments': [
        for (final s in portion.segments)
          {
            'surah_id': s.surahId,
            'from_ayah': s.fromAyah,
            'to_ayah': s.toAyah,
            'is_full_surah': s.isFullSurah,
          },
      ],
      'p_outcome': recitationOutcome,
      'p_mem_score': memorizationScore,
      'p_tajweed_score': tajweedScore,
      'p_fluency_score': fluencyScore,
      'p_accuracy_score': accuracyScore,
      'p_general_notes':
          generalNotes?.trim().isEmpty == true ? null : generalNotes?.trim(),
      'p_notes': [
        for (final n in notes)
          {
            'timestamp_ms': null,
            'note_text': n.noteText.trim(),
            'surah_id': n.surahId,
            'ayah_number': n.ayahNumber,
            'category': n.category,
          },
      ],
    };
  }

  @visibleForTesting
  static LiveEvaluationPublishResult parseLivePublishResult(
    Map<String, dynamic> data,
  ) {
    return LiveEvaluationPublishResult(
      submissionId: data['submission_id'] as String,
      evaluationId: data['evaluation_id'] as String,
      editVersion: (data['edit_version'] as int?) ?? 1,
      publishedAt: DateTime.parse(data['published_at'] as String),
    );
  }

  static List<Map<String, dynamic>> _encodeNotes(List<TimestampNote> notes) => [
        for (final n in notes)
          {
            'timestamp_ms': n.timestampMs,
            'note_text': n.noteText.trim(),
            'surah_id': n.surahId,
            'ayah_number': n.ayahNumber,
            'category': n.category,
          },
      ];

  static FeedbackAudioStatus _parseFeedbackStatus(String? raw) => switch (raw) {
        'available' => FeedbackAudioStatus.available,
        'expired' => FeedbackAudioStatus.expired,
        'deleted' => FeedbackAudioStatus.deleted,
        _ => FeedbackAudioStatus.none,
      };

  RecitationEvaluation _fromRow(Map<String, dynamic> row) =>
      parseEvaluationRow(row);

  @visibleForTesting
  static RecitationEvaluation parseEvaluationRow(Map<String, dynamic> row) {
    final rawNotes = (row['notes'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
      ..sort((a, b) {
        final at = a['timestamp_ms'] as int?;
        final bt = b['timestamp_ms'] as int?;
        if (at != null && bt != null) return at.compareTo(bt);
        if (at != null) return -1;
        if (bt != null) return 1;
        final ac = (a['created_at'] as String?) ?? '';
        final bc = (b['created_at'] as String?) ?? '';
        return ac.compareTo(bc);
      });

    return RecitationEvaluation(
      id: row['id'] as String,
      submissionId: row['submission_id'] as String,
      teacherId: row['teacher_id'] as String,
      studentId: row['student_id'] as String,
      status: (row['status'] as String) == 'published'
          ? EvaluationStatus.published
          : EvaluationStatus.draft,
      recitationOutcome: row['recitation_outcome'] as String?,
      memorizationScore: (row['memorization_score'] as num?)?.toDouble(),
      tajweedScore: (row['tajweed_score'] as num?)?.toDouble(),
      fluencyScore: (row['fluency_score'] as num?)?.toDouble(),
      accuracyScore: (row['accuracy_score'] as num?)?.toDouble(),
      finalScore: (row['final_score'] as num?)?.toDouble(),
      generalNotes: row['general_notes'] as String?,
      editVersion: (row['edit_version'] as int?) ?? 0,
      publishedAt: row['published_at'] != null
          ? DateTime.tryParse(row['published_at'] as String)
          : null,
      editedAt: row['edited_at'] != null
          ? DateTime.tryParse(row['edited_at'] as String)
          : null,
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String)
          : null,
      updatedAt: row['updated_at'] != null
          ? DateTime.tryParse(row['updated_at'] as String)
          : null,
      timestampNotes: [
        for (final n in rawNotes)
          TimestampNote(
            id: n['id'] as String,
            evaluationId: n['evaluation_id'] as String,
            timestampMs: n['timestamp_ms'] as int?,
            surahId: n['surah_id'] as int?,
            ayahNumber: n['ayah_number'] as int?,
            category: (n['category'] as String?) ?? 'عام',
            noteText: n['note_text'] as String,
            createdAt: n['created_at'] != null
                ? DateTime.tryParse(n['created_at'] as String)
                : null,
          ),
      ],
      feedbackAudioStatus:
          _parseFeedbackStatus(row['feedback_audio_status'] as String?),
      feedbackAudioDurationSec: row['feedback_audio_duration_sec'] as int?,
      feedbackAudioSizeBytes: row['feedback_audio_size_bytes'] as int?,
      feedbackAudioExpiresAt: row['feedback_audio_expires_at'] != null
          ? DateTime.tryParse(row['feedback_audio_expires_at'] as String)
          : null,
    );
  }
}
