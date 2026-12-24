import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/quran_portion.dart';
import 'package:quran_mobile/domain/entities/online/timestamp_note.dart';
import 'package:quran_mobile/features/online/evaluation/data/live_evaluation_draft_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const store = LiveEvaluationDraftStore();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves, restores, and clears a live-call evaluation draft per teacher', () async {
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

    final draft = LiveEvaluationDraft(
      clientSubmissionId: 'cid-live-draft-1',
      studentId: 'student-1',
      portion: portion,
      outcome: 'اجتاز',
      includeScores: true,
      memScore: 9.0,
      tajweedScore: 8.5,
      fluencyScore: 9.5,
      accuracyScore: 9.0,
      generalNotes: 'مكالمة ممتازة',
      notes: const [
        TimestampNote(
          id: 'n1',
          evaluationId: '',
          surahId: 112,
          ayahNumber: 2,
          category: 'تجويد',
          noteText: 'انتبه للمد',
        ),
      ],
      updatedAt: DateTime.utc(2026, 12, 24, 18, 0),
    );

    await store.save('teacher-a', draft);

    // Scoped per teacher: teacher-b sees nothing.
    expect(await store.load('teacher-b'), isNull);

    final restored = await store.load('teacher-a');
    expect(restored, isNotNull);
    expect(restored!.clientSubmissionId, 'cid-live-draft-1');
    expect(restored.studentId, 'student-1');
    expect(restored.portion?.portionLabelAr, 'سورة الإخلاص');
    expect(restored.portion?.recitationType, RecitationType.revision);
    expect(restored.outcome, 'اجتاز');
    expect(restored.memScore, 9.0);
    expect(restored.tajweedScore, 8.5);
    expect(restored.generalNotes, 'مكالمة ممتازة');
    expect(restored.notes, hasLength(1));
    expect(restored.notes.first.timestampMs, isNull);
    expect(restored.notes.first.surahId, 112);
    expect(restored.notes.first.ayahNumber, 2);

    await store.clear('teacher-a');
    expect(await store.load('teacher-a'), isNull);
  });

  test('returns null cleanly on corrupted stored payload', () async {
    SharedPreferences.setMockInitialValues({
      'live_call_eval_draft_v1_teacher-a': '{not valid json',
    });
    expect(await store.load('teacher-a'), isNull);
  });
}
