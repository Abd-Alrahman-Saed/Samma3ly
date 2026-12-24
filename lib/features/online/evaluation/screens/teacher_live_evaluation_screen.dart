import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/grade_utils.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/online_status_banner.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_evaluation.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';
import '../../../../domain/entities/online/timestamp_note.dart';
import '../../../../domain/services/online/online_session_sync_service.dart';
import '../../../../domain/services/online/quran_portion_resolver.dart';
import '../../../../online_providers.dart';
import '../../../../providers.dart';
import '../../../dashboard/providers/dashboard_provider.dart';
import '../../../sessions/providers/session_provider.dart';
import '../../../students/providers/student_provider.dart';
import '../../dashboard/teacher_online_dashboard_section.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../portion_picker/quran_portion_picker.dart';
import '../../relationships/providers/relationship_provider.dart';
import '../data/live_evaluation_draft_store.dart';

class TeacherLiveEvaluationScreen extends ConsumerStatefulWidget {
  const TeacherLiveEvaluationScreen({
    super.key,
    this.onPublished,
  });

  final Future<OnlineSyncResult?> Function(
    RecitationSubmission submission,
    RecitationEvaluation evaluation,
  )? onPublished;

  @override
  ConsumerState<TeacherLiveEvaluationScreen> createState() =>
      _TeacherLiveEvaluationScreenState();
}

class _TeacherLiveEvaluationScreenState
    extends ConsumerState<TeacherLiveEvaluationScreen> {
  static const _uuid = Uuid();
  static const _categories = ['تجويد', 'حفظ', 'طلاقة', 'تشكيل', 'عام'];
  static const _resolver = QuranPortionResolver();

  late String _clientSubmissionId;
  String? _selectedStudentId;
  QuranPortion? _portion;
  int _pickerEpoch = 0;

  final _generalNotesCtrl = TextEditingController();
  bool _includeScores = true;
  double _memScore = 8.0;
  double _tajweedScore = 8.0;
  double _fluencyScore = 8.0;
  double _accuracyScore = 8.0;
  String? _outcome;
  List<TimestampNote> _notes = [];

  bool _draftLoaded = false;
  bool _restoredDraftBanner = false;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _clientSubmissionId = _uuid.v4();
    _portion = _defaultRevisionPortion();
    _generalNotesCtrl.addListener(_persistDraft);
    _restoreDraft();
  }

  @override
  void dispose() {
    _generalNotesCtrl.removeListener(_persistDraft);
    _generalNotesCtrl.dispose();
    super.dispose();
  }

  QuranPortion _defaultRevisionPortion() => _resolver.resolveSurahAyah(
        recitationType: RecitationType.revision,
        surahId: 1,
        fromAyah: 1,
        toAyah: 7,
      );

  String? get _teacherId =>
      ref.read(onlineProfileProvider)?.id ??
      ref.read(cloudAuthRepositoryProvider).currentUserId;

  Future<void> _restoreDraft() async {
    final teacherId = _teacherId;
    if (teacherId == null || teacherId.isEmpty) {
      if (mounted) setState(() => _draftLoaded = true);
      return;
    }
    final draft =
        await ref.read(liveEvaluationDraftStoreProvider).load(teacherId);
    if (!mounted) return;
    if (draft != null) {
      _generalNotesCtrl.removeListener(_persistDraft);
      _generalNotesCtrl.text = draft.generalNotes;
      _generalNotesCtrl.addListener(_persistDraft);
      setState(() {
        _clientSubmissionId = draft.clientSubmissionId;
        _selectedStudentId = draft.studentId;
        _portion = draft.portion ?? _defaultRevisionPortion();
        _pickerEpoch++;
        _outcome = draft.outcome;
        _includeScores = draft.includeScores;
        _memScore = draft.memScore;
        _tajweedScore = draft.tajweedScore;
        _fluencyScore = draft.fluencyScore;
        _accuracyScore = draft.accuracyScore;
        _notes = List.of(draft.notes);
        _restoredDraftBanner = true;
        _draftLoaded = true;
      });
    } else {
      setState(() => _draftLoaded = true);
    }
  }

  Future<void> _persistDraft() async {
    if (!_draftLoaded || _publishing) return;
    final teacherId = _teacherId;
    if (teacherId == null || teacherId.isEmpty) return;
    await ref.read(liveEvaluationDraftStoreProvider).save(
          teacherId,
          LiveEvaluationDraft(
            clientSubmissionId: _clientSubmissionId,
            studentId: _selectedStudentId,
            portion: _portion,
            outcome: _outcome,
            includeScores: _includeScores,
            memScore: _memScore,
            tajweedScore: _tajweedScore,
            fluencyScore: _fluencyScore,
            accuracyScore: _accuracyScore,
            generalNotes: _generalNotesCtrl.text,
            notes: _notes,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> _discardDraft() async {
    final teacherId = _teacherId;
    if (teacherId != null && teacherId.isNotEmpty) {
      await ref.read(liveEvaluationDraftStoreProvider).clear(teacherId);
    }
    if (!mounted) return;
    _generalNotesCtrl.removeListener(_persistDraft);
    _generalNotesCtrl.clear();
    _generalNotesCtrl.addListener(_persistDraft);
    setState(() {
      _clientSubmissionId = _uuid.v4();
      _selectedStudentId = null;
      _portion = _defaultRevisionPortion();
      _pickerEpoch++;
      _outcome = null;
      _includeScores = true;
      _memScore = 8.0;
      _tajweedScore = 8.0;
      _fluencyScore = 8.0;
      _accuracyScore = 8.0;
      _notes = [];
      _restoredDraftBanner = false;
    });
    AppSnackbar.success(context, 'تم مسح مسودة التقييم المباشر.');
  }

  bool _isAyahInPortion(int surahId, int ayahNumber, QuranPortion? portion) {
    if (portion == null) return false;
    return portion.segments.any(
      (seg) =>
          seg.surahId == surahId &&
          ayahNumber >= seg.fromAyah &&
          ayahNumber <= seg.toAyah,
    );
  }

  void _onPortionChanged(QuranPortion? next) {
    final sanitizedNotes = [
      for (final n in _notes)
        if (n.surahId != null &&
            n.ayahNumber != null &&
            !_isAyahInPortion(n.surahId!, n.ayahNumber!, next))
          n.copyWith(surahId: null, ayahNumber: null)
        else
          n,
    ];
    setState(() {
      _portion = next;
      _notes = sanitizedNotes;
    });
    _persistDraft();
  }

  Future<void> _addOrEditNote({
    int? editIndex,
    required Map<int, String> surahNames,
  }) async {
    final existing = editIndex != null ? _notes[editIndex] : null;
    final segments = _portion?.segments ?? const <QuranSegment>[];
    final result = await showDialog<_LiveNoteDialogResult>(
      context: context,
      builder: (_) => _LiveNoteDialog(
        existing: existing,
        segments: segments,
        surahNames: surahNames,
        categories: _categories,
      ),
    );
    if (result == null || !mounted) return;

    final nextNote = TimestampNote(
      id: existing?.id ?? _uuid.v4(),
      evaluationId: '',
      timestampMs: null,
      surahId: result.surahId,
      ayahNumber: result.ayahNumber,
      category: result.category,
      noteText: result.noteText,
      createdAt: existing?.createdAt ?? DateTime.now().toUtc(),
    );

    setState(() {
      if (editIndex != null) {
        _notes = [
          for (var i = 0; i < _notes.length; i++)
            if (i == editIndex) nextNote else _notes[i],
        ];
      } else {
        _notes = [..._notes, nextNote];
      }
    });
    _persistDraft();
  }

  (double?, double?, double?, double?) _parseScores() {
    if (!_includeScores) return (null, null, null, null);
    double round1(double v) => (v.clamp(0.0, 10.0) * 10).roundToDouble() / 10.0;
    return (
      round1(_memScore),
      round1(_tajweedScore),
      round1(_fluencyScore),
      round1(_accuracyScore),
    );
  }

  Future<void> _publish(List<TeacherStudentLink> activeLinks) async {
    if (_publishing) return;
    if (_selectedStudentId == null) {
      AppSnackbar.error(context, 'اختر الطالب أولاً.');
      return;
    }
    final link = activeLinks.cast<TeacherStudentLink?>().firstWhere(
          (l) => l?.studentId == _selectedStudentId,
          orElse: () => null,
        );
    if (link == null) {
      AppSnackbar.error(context, 'الطالب المختار غير مرتبط بنشاط حالياً.');
      return;
    }
    final portion = _portion;
    if (portion == null || portion.segments.isEmpty) {
      AppSnackbar.error(context, 'حدد مقطع التسميع بشكل صحيح أولاً.');
      return;
    }
    if (_outcome == null) {
      AppSnackbar.error(context, 'اختر نتيجة التسميع (اجتاز أو يُعاد) أولاً.');
      return;
    }

    final scores = _parseScores();
    final finalScore = scores.$1 != null
        ? (((scores.$1! + scores.$2! + scores.$3! + scores.$4!) / 4.0) * 10)
                .roundToDouble() /
            10.0
        : null;

    setState(() => _publishing = true);
    try {
      final result = await ref
          .read(evaluationRepositoryProvider)
          .publishLiveEvaluation(
            clientSubmissionId: _clientSubmissionId,
            studentId: link.studentId,
            portion: portion,
            recitationOutcome: _outcome!,
            memorizationScore: scores.$1,
            tajweedScore: scores.$2,
            fluencyScore: scores.$3,
            accuracyScore: scores.$4,
            generalNotes: _generalNotesCtrl.text.trim(),
            notes: _notes,
          );

      final submission = RecitationSubmission(
        id: result.submissionId,
        clientSubmissionId: _clientSubmissionId,
        linkId: link.id,
        teacherId: link.teacherId,
        studentId: link.studentId,
        studentDisplayName: link.studentDisplayName,
        submissionMode: SubmissionMode.liveCall,
        portion: portion,
        status: SubmissionStatus.evaluated,
        audioStatus: AudioStatus.none,
        submittedAt: result.publishedAt,
        evaluatedAt: result.publishedAt,
        publishedOutcome: _outcome,
      );

      final evaluation = RecitationEvaluation(
        id: result.evaluationId,
        submissionId: result.submissionId,
        teacherId: link.teacherId,
        studentId: link.studentId,
        status: EvaluationStatus.published,
        recitationOutcome: _outcome,
        memorizationScore: scores.$1,
        tajweedScore: scores.$2,
        fluencyScore: scores.$3,
        accuracyScore: scores.$4,
        finalScore: finalScore,
        generalNotes: _generalNotesCtrl.text.trim().isEmpty
            ? null
            : _generalNotesCtrl.text.trim(),
        editVersion: result.editVersion,
        publishedAt: result.publishedAt,
        timestampNotes: _notes,
        feedbackAudioStatus: FeedbackAudioStatus.none,
      );

      final syncFn = widget.onPublished ??
          (sub, eval) => ref
              .read(onlineSessionSyncServiceProvider)
              .syncPublishedEvaluation(submission: sub, evaluation: eval);
      final syncRes = await syncFn(submission, evaluation);

      final teacherId = _teacherId;
      if (teacherId != null && teacherId.isNotEmpty) {
        await ref.read(liveEvaluationDraftStoreProvider).clear(teacherId);
      }

      ref.invalidate(dashboardProvider);
      ref.invalidate(sessionListProvider);
      ref.invalidate(teacherDashboardPendingInboxProvider);
      ref.read(teacherInboxRefreshTickProvider.notifier).state++;

      if (!mounted) return;
      if (syncRes != null &&
          syncRes.synced &&
          syncRes.suggestedQuarters.isNotEmpty &&
          syncRes.localStudentId != null) {
        await _showQuarterSuggestionsDialog(
          syncRes.localStudentId!,
          syncRes.suggestedQuarters,
        );
      }
      if (!mounted) return;
      AppSnackbar.success(
        context,
        'تم نشر تقييم المكالمة ومزامنته مع سجل الطالب.',
      );
      context.pop(true);
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر نشر تقييم المكالمة.',
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _showQuarterSuggestionsDialog(
    int localStudentId,
    List<QuarterIntersection> suggestions,
  ) async {
    final selected = {for (final q in suggestions) q: true};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('تحديث الأرباع المحفوظة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'تم حفظ التقييم بنجاح. هل ترغب في تحديد الأرباع التالية كمكتملة؟',
                ),
                const SizedBox(height: 8),
                for (final q in suggestions)
                  CheckboxListTile(
                    value: selected[q] ?? false,
                    title: Text('الجزء ${q.juzNumber} — الربع ${q.quarterIndex}'),
                    onChanged: (v) => setDlg(() => selected[q] = v ?? false),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('تخطي'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final quarterSvc = ref.read(juzQuarterProgressServiceProvider);
    for (final entry in selected.entries) {
      if (entry.value) {
        await quarterSvc.setQuarterCompleted(
          localStudentId,
          entry.key.juzNumber,
          entry.key.quarterIndex,
          true,
        );
      }
    }
    await ref
        .read(memorizedJuzSyncServiceProvider)
        .syncForLocalStudent(localStudentId);
  }

  @override
  Widget build(BuildContext context) {
    final relAsync = ref.watch(teacherRelationshipsProvider);
    final surahsAsync = ref.watch(surahListProvider);
    final surahNames = <int, String>{
      for (final s in surahsAsync.valueOrNull ?? const []) s.id: s.name,
    };

    final liveAvg = _includeScores
        ? (((_memScore + _tajweedScore + _fluencyScore + _accuracyScore) / 4.0) *
                    10)
                .roundToDouble() /
            10.0
        : null;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('تقييم مكالمة / تسميع لايف'),
        actions: [
          IconButton(
            tooltip: 'مسح المسودة',
            icon: const Icon(Icons.restart_alt),
            onPressed: _publishing ? null : _discardDraft,
          ),
        ],
      ),
      body: Column(
        children: [
          const OnlineStatusBanner(),
          Expanded(
            child: relAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        e is AppError
                            ? e.message
                            : 'تعذر تحميل قائمة الطلاب المرتبطين.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(teacherRelationshipsProvider),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (relState) {
                final activeLinks = relState.activeLinks;
                if (activeLinks.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.phone_in_talk_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'لا يوجد طلاب أونلاين مرتبطون بعد',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'اربط طلابك بكود الدعوة أولاً لتسجيل تقييمات المكالمات المباشرة.',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () =>
                                context.push('/online/teacher/students'),
                            child: const Text('إدارة طلاب أونلاين'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final effectiveStudentId = activeLinks
                        .any((l) => l.studentId == _selectedStudentId)
                    ? _selectedStudentId
                    : null;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_restoredDraftBanner) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F3EE),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.restore,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'تم استعادة مسودة التقييم المباشر المحفوظة تلقائياً.',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12.5,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _discardDraft,
                              child: const Text('بدء جديد'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // 1. Active linked student selector
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'الطالب',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              key: ValueKey('student-$effectiveStudentId'),
                              initialValue: effectiveStudentId,
                              isExpanded: true,
                              hint: const Text(
                                'اختر طالباً من المرتبطين',
                                overflow: TextOverflow.ellipsis,
                              ),
                              items: [
                                for (final link in activeLinks)
                                  DropdownMenuItem(
                                    value: link.studentId,
                                    child: Text(
                                      link.studentDisplayName ??
                                          'طالب ${link.studentId.length <= 6 ? link.studentId : link.studentId.substring(0, 6)}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) {
                                setState(() => _selectedStudentId = v);
                                _persistDraft();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 2. Portion picker (defaults to revision; supports revision & new_memorization)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'مقطع التسميع',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            QuranPortionPicker(
                              key: ValueKey(_pickerEpoch),
                              initialPortion:
                                  _portion ?? _defaultRevisionPortion(),
                              surahNames: surahNames,
                              onChanged: _onPortionChanged,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 3. Live notes (no timestamps, optional surah/ayah)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'ملاحظات أثناء المكالمة (${_notes.length})',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () =>
                                      _addOrEditNote(surahNames: surahNames),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('إضافة ملاحظة'),
                                ),
                              ],
                            ),
                            if (_notes.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text(
                                  'سجّل ملاحظات التجويد أو الحفظ بسرعة أثناء المكالمة — تُحفظ تلقائياً.',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else
                              for (var i = 0; i < _notes.length; i++)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Chip(label: Text(_notes[i].category)),
                                  title: Text(_notes[i].noteText),
                                  subtitle: _notes[i].surahId != null &&
                                          _notes[i].ayahNumber != null
                                      ? Text(
                                          '${surahNames[_notes[i].surahId!] ?? "سورة ${_notes[i].surahId}"} • آية ${_notes[i].ayahNumber}',
                                          style: const TextStyle(fontSize: 12),
                                        )
                                      : null,
                                  onTap: () => _addOrEditNote(
                                    editIndex: i,
                                    surahNames: surahNames,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () {
                                      setState(() => _notes.removeAt(i));
                                      _persistDraft();
                                    },
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 4. Outcome
                    const Text(
                      'قرار التسميع (إلزامي)',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'اجتاز', label: Text('اجتاز')),
                        ButtonSegment(value: 'يُعاد', label: Text('يُعاد')),
                      ],
                      selected: _outcome == null ? const {} : {_outcome!},
                      emptySelectionAllowed: true,
                      onSelectionChanged: (s) {
                        setState(() => _outcome = s.isEmpty ? null : s.first);
                        _persistDraft();
                      },
                    ),
                    const SizedBox(height: 12),
                    // 5. 4-criteria scores
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'تقييم رقمي (4 معايير)',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: _includeScores,
                      onChanged: (v) {
                        setState(() => _includeScores = v);
                        _persistDraft();
                      },
                    ),
                    if (_includeScores) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              if (liveAvg != null) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'الدرجة النهائية',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${liveAvg.toStringAsFixed(1)} / 10 (${GradeUtils.scoreToGrade(liveAvg)})',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                              ],
                              _LiveScoreSlider(
                                label: 'الحفظ',
                                value: _memScore,
                                onChanged: (v) {
                                  setState(() => _memScore = v);
                                  _persistDraft();
                                },
                              ),
                              _LiveScoreSlider(
                                label: 'التجويد',
                                value: _tajweedScore,
                                onChanged: (v) {
                                  setState(() => _tajweedScore = v);
                                  _persistDraft();
                                },
                              ),
                              _LiveScoreSlider(
                                label: 'الطلاقة',
                                value: _fluencyScore,
                                onChanged: (v) {
                                  setState(() => _fluencyScore = v);
                                  _persistDraft();
                                },
                              ),
                              _LiveScoreSlider(
                                label: 'الدقة',
                                value: _accuracyScore,
                                onChanged: (v) {
                                  setState(() => _accuracyScore = v);
                                  _persistDraft();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // 6. General notes
                    TextField(
                      controller: _generalNotesCtrl,
                      minLines: 2,
                      maxLines: 5,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات عامة (اختياري)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 7. Publish (explicitly NO teacher voice recorder)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      onPressed: _publishing
                          ? null
                          : () => _publish(activeLinks),
                      icon: _publishing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.publish),
                      label: Text(
                        _publishing
                            ? 'جاري نشر التقييم...'
                            : 'نشر تقييم المكالمة',
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveNoteDialogResult {
  const _LiveNoteDialogResult({
    required this.noteText,
    required this.category,
    this.surahId,
    this.ayahNumber,
  });

  final String noteText;
  final String category;
  final int? surahId;
  final int? ayahNumber;
}

class _LiveNoteDialog extends StatefulWidget {
  const _LiveNoteDialog({
    required this.existing,
    required this.segments,
    required this.surahNames,
    required this.categories,
  });

  final TimestampNote? existing;
  final List<QuranSegment> segments;
  final Map<int, String> surahNames;
  final List<String> categories;

  @override
  State<_LiveNoteDialog> createState() => _LiveNoteDialogState();
}

class _LiveNoteDialogState extends State<_LiveNoteDialog> {
  late final TextEditingController _textCtrl;
  late final TextEditingController _ayahCtrl;
  late String _category;
  late bool _attachAyah;
  int? _selectedSurahId;
  String? _ayahError;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _textCtrl = TextEditingController(text: ex?.noteText ?? '');
    _category = ex?.category ?? 'تجويد';
    _attachAyah =
        ex?.surahId != null && ex?.ayahNumber != null && widget.segments.isNotEmpty;
    _selectedSurahId = ex?.surahId ??
        (widget.segments.isNotEmpty ? widget.segments.first.surahId : null);
    _ayahCtrl = TextEditingController(
      text: ex?.ayahNumber?.toString() ??
          (widget.segments.isNotEmpty ? '${widget.segments.first.fromAyah}' : ''),
    );
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _ayahCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final segments = widget.segments;
    final activeSeg = segments.cast<QuranSegment?>().firstWhere(
          (s) => s?.surahId == _selectedSurahId,
          orElse: () => segments.isNotEmpty ? segments.first : null,
        );
    return AlertDialog(
      title: Text(widget.existing == null ? 'إضافة ملاحظة لايف' : 'تعديل الملاحظة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final c in widget.categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _textCtrl,
              minLines: 2,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'نص الملاحظة',
                alignLabelWithHint: true,
              ),
            ),
            if (segments.isNotEmpty) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'تحديد سورة وآية (اختياري)',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
                ),
                value: _attachAyah,
                onChanged: (v) => setState(() {
                  _attachAyah = v;
                  _ayahError = null;
                }),
              ),
              if (_attachAyah && activeSeg != null) ...[
                if (segments.length > 1)
                  DropdownButtonFormField<int>(
                    key: ValueKey('surah-${activeSeg.surahId}'),
                    initialValue: activeSeg.surahId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'السورة'),
                    items: [
                      for (final seg in segments)
                        DropdownMenuItem(
                          value: seg.surahId,
                          child: Text(
                            widget.surahNames[seg.surahId] ??
                                'سورة ${seg.surahId}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      final seg = segments.firstWhere((s) => s.surahId == v);
                      setState(() {
                        _selectedSurahId = v;
                        _ayahCtrl.text = '${seg.fromAyah}';
                        _ayahError = null;
                      });
                    },
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _ayahCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        'رقم الآية (${activeSeg.fromAyah} - ${activeSeg.toAyah})',
                    errorText: _ayahError,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _textCtrl.text.trim();
            if (text.isEmpty) return;
            int? ayah;
            if (_attachAyah && activeSeg != null) {
              final parsed = int.tryParse(_ayahCtrl.text.trim());
              if (parsed == null ||
                  parsed < activeSeg.fromAyah ||
                  parsed > activeSeg.toAyah) {
                setState(() {
                  _ayahError =
                      'أدخل رقم آية بين ${activeSeg.fromAyah} و ${activeSeg.toAyah}';
                });
                return;
              }
              ayah = parsed;
            }
            Navigator.pop(
              context,
              _LiveNoteDialogResult(
                noteText: text,
                category: _category,
                surahId: _attachAyah ? _selectedSurahId : null,
                ayahNumber: ayah,
              ),
            );
          },
          child: Text(widget.existing == null ? 'إضافة' : 'حفظ'),
        ),
      ],
    );
  }
}

class _LiveScoreSlider extends StatelessWidget {
  const _LiveScoreSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)} / 10',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: 0,
          max: 10,
          divisions: 20,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
