import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/data/remote/supabase_evaluation_repo.dart';
import 'package:quran_mobile/data/remote/supabase_submission_repo.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/recitation_evaluation.dart';
import 'package:quran_mobile/domain/entities/online/recitation_submission.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/domain/services/online/audio_retention_formatter.dart';

void main() {
  group('SupabaseEvaluationRepo live_call RPC mapping', () {
    test('buildLiveEvaluationParams maps portion, scores, and null-timestamp notes', () {
      const portion = QuranPortion(
        recitationType: RecitationType.revision,
        selectionMode: SelectionMode.fullSurah,
        segments: [
          QuranSegment(
            segmentOrder: 1,
            surahId: 112,
            fromAyah: 1,
            toAyah: 4,
            isFullSurah: true,
          ),
        ],
        portionLabelAr: 'سورة الإخلاص',
      );

      final params = SupabaseEvaluationRepo.buildLiveEvaluationParams(
        clientSubmissionId: 'cid-1',
        studentId: 'student-1',
        portion: portion,
        recitationOutcome: 'اجتاز',
        memorizationScore: 9.5,
        tajweedScore: 9.0,
        fluencyScore: 8.5,
        accuracyScore: 9.0,
        generalNotes: '  تسميع متقن  ',
        notes: const [
          TimestampNote(
            id: 'n1',
            evaluationId: '',
            timestampMs: 5000, // forced to null on live_call RPC wire payload
            surahId: 112,
            ayahNumber: 3,
            category: 'تجويد',
            noteText: '  انتبه للقلقلة  ',
          ),
          TimestampNote(
            id: 'n2',
            evaluationId: '',
            category: 'طلاقة',
            noteText: 'استرسال ممتاز',
          ),
        ],
      );

      expect(params['p_client_submission_id'], 'cid-1');
      expect(params['p_student_id'], 'student-1');
      expect(params['p_recitation_type'], 'revision');
      expect(params['p_selection_mode'], 'full_surah');
      expect(params['p_outcome'], 'اجتاز');
      expect(params['p_mem_score'], 9.5);
      expect(params['p_general_notes'], 'تسميع متقن');

      final encodedNotes = (params['p_notes'] as List).cast<Map<String, dynamic>>();
      expect(encodedNotes, hasLength(2));
      expect(encodedNotes[0]['timestamp_ms'], isNull);
      expect(encodedNotes[0]['surah_id'], 112);
      expect(encodedNotes[0]['ayah_number'], 3);
      expect(encodedNotes[0]['note_text'], 'انتبه للقلقلة');
      expect(encodedNotes[1]['timestamp_ms'], isNull);
      expect(encodedNotes[1]['surah_id'], isNull);
    });

    test('parseLivePublishResult parses RPC response payload', () {
      final result = SupabaseEvaluationRepo.parseLivePublishResult({
        'submission_id': 'sub-live-1',
        'evaluation_id': 'eval-live-1',
        'edit_version': 1,
        'published_at': '2026-12-24T17:00:00Z',
      });

      expect(result.submissionId, 'sub-live-1');
      expect(result.evaluationId, 'eval-live-1');
      expect(result.editVersion, 1);
      expect(result.publishedAt, DateTime.utc(2026, 12, 24, 17, 0));
    });

    test('parseEvaluationRow handles NULL timestamp_ms notes without crashing', () {
      final eval = SupabaseEvaluationRepo.parseEvaluationRow({
        'id': 'eval-1',
        'submission_id': 'sub-1',
        'teacher_id': 't-1',
        'student_id': 's-1',
        'status': 'published',
        'recitation_outcome': 'اجتاز',
        'memorization_score': 9.0,
        'tajweed_score': 9.0,
        'fluency_score': 9.0,
        'accuracy_score': 9.0,
        'final_score': 9.0,
        'edit_version': 1,
        'feedback_audio_status': 'none',
        'notes': [
          {
            'id': 'n2',
            'evaluation_id': 'eval-1',
            'timestamp_ms': null,
            'surah_id': null,
            'ayah_number': null,
            'category': 'عام',
            'note_text': 'ثاني ملاحظة',
            'created_at': '2026-12-24T17:02:00Z',
          },
          {
            'id': 'n1',
            'evaluation_id': 'eval-1',
            'timestamp_ms': null,
            'surah_id': 112,
            'ayah_number': 2,
            'category': 'تجويد',
            'note_text': 'أول ملاحظة',
            'created_at': '2026-12-24T17:01:00Z',
          },
        ],
      });

      expect(eval.hasFeedbackAudio, isFalse);
      expect(eval.feedbackAudioStatus, FeedbackAudioStatus.none);
      expect(eval.timestampNotes, hasLength(2));
      expect(eval.timestampNotes[0].id, 'n1');
      expect(eval.timestampNotes[0].timestampMs, isNull);
      expect(eval.timestampNotes[0].hasTimestamp, isFalse);
      expect(eval.timestampNotes[0].position, isNull);
      expect(eval.timestampNotes[1].id, 'n2');
    });
  });

  group('SupabaseSubmissionRepo live_call row mapping', () {
    test('parseSubmissionRow parses live_call with NULL audio columns and audio_status=none', () {
      final sub = SupabaseSubmissionRepo.parseSubmissionRow({
        'id': 'sub-live-1',
        'client_submission_id': 'cid-live-1',
        'link_id': 'link-1',
        'teacher_id': 't-1',
        'student_id': 's-1',
        'submission_mode': 'live_call',
        'recitation_type': 'revision',
        'selection_mode': 'full_surah',
        'portion_label_ar': 'سورة الإخلاص',
        'status': 'evaluated',
        'audio_storage_path': null,
        'audio_size_bytes': null,
        'audio_duration_sec': null,
        'audio_mime_type': 'audio/mp4',
        'audio_status': 'none',
        'audio_expires_at': null,
        'submitted_at': '2026-12-24T17:00:00Z',
        'evaluated_at': '2026-12-24T17:00:00Z',
        'segments': [
          {
            'segment_order': 1,
            'surah_id': 112,
            'from_ayah': 1,
            'to_ayah': 4,
            'is_full_surah': true,
          },
        ],
        'evaluation': {
          'status': 'published',
          'recitation_outcome': 'اجتاز',
        },
        'student': {'display_name': 'أحمد'},
      });

      expect(sub.isLiveCall, isTrue);
      expect(sub.submissionMode, SubmissionMode.liveCall);
      expect(sub.submissionMode.arabicLabel, 'مكالمة / لايف');
      expect(sub.audioStatus, AudioStatus.none);
      expect(sub.isAudioAvailable, isFalse);
      expect(sub.audioStoragePath, isNull);
      expect(sub.audioSizeBytes, isNull);
      expect(sub.audioDurationSec, isNull);
      expect(sub.audioExpiresAt, isNull);
      expect(sub.publishedOutcome, 'اجتاز');
      expect(
        AudioRetentionFormatter.formatExpiryCountdown(
          audioStatus: sub.audioStatus,
          audioExpiresAt: sub.audioExpiresAt,
        ),
        'بدون تسجيل صوتي',
      );
    });
  });
}
