import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/grade_utils.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../data/audio/audio_export_helper.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_evaluation.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/entities/online/timestamp_note.dart';
import '../../../../domain/repositories/online/audio_player_gateway.dart';
import '../../../../domain/repositories/online/audio_recorder_gateway.dart';
import '../../../../domain/services/online/audio_retention_formatter.dart';
import '../../../../domain/services/online/feedback_audio_upload_service.dart';
import '../../../../domain/services/online/online_session_sync_service.dart';
import '../../../../online_providers.dart';
import '../../../../providers.dart';

enum _EvalAudioSource { student, feedback }

class TeacherEvaluationScreen extends ConsumerStatefulWidget {
  const TeacherEvaluationScreen({
    super.key,
    required this.submissionId,
    this.onPublished,
  });

  final String submissionId;
  final Future<OnlineSyncResult?> Function(
    RecitationSubmission submission,
    RecitationEvaluation evaluation,
  )? onPublished;

  @override
  ConsumerState<TeacherEvaluationScreen> createState() =>
      _TeacherEvaluationScreenState();
}

class _TeacherEvaluationScreenState
    extends ConsumerState<TeacherEvaluationScreen> {
  static const _uuid = Uuid();
  static const _categories = ['تجويد', 'حفظ', 'طلاقة', 'تشكيل', 'عام'];

  final _generalNotesCtrl = TextEditingController();
  bool _includeScores = true;
  double _memScore = 8.0;
  double _tajweedScore = 8.0;
  double _fluencyScore = 8.0;
  double _accuracyScore = 8.0;

  RecitationSubmission? _submission;
  RecitationEvaluation? _evaluation;
  RecitationEvaluation? _parentEvaluation;
  String? _outcome;
  List<TimestampNote> _notes = [];
  String? _cachedAudioPath;
  bool _audioLoading = false;
  String? _audioErrorAr;
  AudioPlaybackState _playback = const AudioPlaybackState();
  bool _loading = true;
  bool _saving = false;
  bool _uploadingFeedback = false;
  String? _errorAr;
  StreamSubscription<AudioPlaybackState>? _playSub;
  AudioPlayerGateway? _player;
  _EvalAudioSource _activeAudioSource = _EvalAudioSource.student;
  String? _loadedAudioPath;

  // Teacher optional voice feedback state.
  AudioRecorderGateway? _recorder;
  StreamSubscription<Duration>? _recDurSub;
  StreamSubscription<RecordingResult>? _recAutoStopSub;
  bool _isRecordingFeedback = false;
  Duration _feedbackRecDuration = Duration.zero;
  RecordingResult? _localFeedbackRecording;
  String? _pendingFeedbackIntentId;
  bool _removeExistingFeedbackAudio = false;
  String? _cachedFeedbackPath;
  bool _loadingExistingFeedback = false;

  @override
  void initState() {
    super.initState();
    _player = ref.read(audioPlayerGatewayProvider);
    _playSub = _player!.watchState().listen((s) {
      if (mounted) setState(() => _playback = s);
    });
    _load();
  }

  @override
  void dispose() {
    _playSub?.cancel();
    _recDurSub?.cancel();
    _recAutoStopSub?.cancel();
    if (_isRecordingFeedback) {
      _recorder?.cancel();
    }
    _deleteLocalFeedbackFile(_localFeedbackRecording?.filePath);
    _player?.stop();
    _generalNotesCtrl.dispose();
    super.dispose();
  }

  void _deleteLocalFeedbackFile(String? filePath) {
    if (filePath == null || filePath.isEmpty) return;
    try {
      final f = File(filePath);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  Future<void> _ensureStudentAudioActive() async {
    if (_activeAudioSource == _EvalAudioSource.student &&
        _loadedAudioPath == _cachedAudioPath) {
      return;
    }
    if (_cachedAudioPath == null) return;
    await _player?.stop();
    await _player?.loadFile(_cachedAudioPath!);
    _loadedAudioPath = _cachedAudioPath;
    if (mounted) {
      setState(() => _activeAudioSource = _EvalAudioSource.student);
    }
  }

  Future<void> _toggleStudentPlayback() async {
    if (_isRecordingFeedback) return;
    if (_activeAudioSource != _EvalAudioSource.student) {
      await _ensureStudentAudioActive();
      await _player?.play();
      return;
    }
    if (_playback.isPlaying) {
      await _player?.pause();
    } else {
      await _player?.play();
    }
  }

  Future<void> _startFeedbackRecording() async {
    if (_saving || _isRecordingFeedback) return;
    await _player?.pause();
    final recorder = ref.read(audioRecorderGatewayProvider);
    _recorder = recorder;

    var granted = await recorder.hasPermission();
    if (!granted) {
      granted = await recorder.requestPermission();
    }
    if (!granted) {
      if (mounted) {
        AppSnackbar.error(
          context,
          'يرجى السماح بصلاحية الميكروفون لتسجيل الملاحظة الصوتية.',
        );
      }
      return;
    }

    try {
      final tmpDir = await getTemporaryDirectory();
      final targetPath = p.join(
        tmpDir.path,
        'teacher_feedback_${_uuid.v4()}.m4a',
      );
      await _recDurSub?.cancel();
      await _recAutoStopSub?.cancel();
      _recDurSub = recorder.watchDuration().listen((d) {
        if (!mounted) return;
        setState(() => _feedbackRecDuration = d);
        if (d.inSeconds >= FeedbackAudioUploadService.maxDurationSec &&
            _isRecordingFeedback) {
          _stopFeedbackRecording();
        }
      });
      _recAutoStopSub = recorder.watchAutoStopped().listen((res) {
        if (!mounted) return;
        _onFeedbackRecordingFinished(res);
      });

      await recorder.start(targetPath: targetPath);
      if (!mounted) return;
      setState(() {
        _isRecordingFeedback = true;
        _feedbackRecDuration = Duration.zero;
      });
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر بدء تسجيل الملاحظة الصوتية.',
        );
      }
    }
  }

  Future<void> _stopFeedbackRecording() async {
    if (!_isRecordingFeedback) return;
    try {
      final res = await _recorder?.stop();
      if (!mounted) return;
      if (res != null) {
        _onFeedbackRecordingFinished(res);
      } else {
        setState(() => _isRecordingFeedback = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRecordingFeedback = false);
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر إيقاف التسجيل.',
        );
      }
    }
  }

  void _onFeedbackRecordingFinished(RecordingResult res) {
    _recDurSub?.cancel();
    _recAutoStopSub?.cancel();
    if (res.durationSec < FeedbackAudioUploadService.minDurationSec) {
      _deleteLocalFeedbackFile(res.filePath);
      setState(() {
        _isRecordingFeedback = false;
        _feedbackRecDuration = Duration.zero;
      });
      AppSnackbar.error(
        context,
        'الملاحظة الصوتية قصيرة جداً (الحد الأدنى ثانيتين).',
      );
      return;
    }
    if (res.sizeBytes > FeedbackAudioUploadService.maxSizeBytes) {
      _deleteLocalFeedbackFile(res.filePath);
      setState(() {
        _isRecordingFeedback = false;
        _feedbackRecDuration = Duration.zero;
      });
      AppSnackbar.error(
        context,
        'حجم الملاحظة الصوتية تجاوز الحد الأقصى (5 ميجابايت).',
      );
      return;
    }
    if (_activeAudioSource == _EvalAudioSource.feedback) {
      _player?.stop();
      _loadedAudioPath = null;
    }
    _deleteLocalFeedbackFile(_localFeedbackRecording?.filePath);
    setState(() {
      _isRecordingFeedback = false;
      _feedbackRecDuration = Duration(seconds: res.durationSec);
      _localFeedbackRecording = res;
      _pendingFeedbackIntentId = _uuid.v4();
      _removeExistingFeedbackAudio = false;
    });
  }

  Future<void> _cancelFeedbackRecording() async {
    if (!_isRecordingFeedback) return;
    await _recDurSub?.cancel();
    await _recAutoStopSub?.cancel();
    try {
      await _recorder?.cancel();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecordingFeedback = false;
        _feedbackRecDuration = Duration.zero;
      });
    }
  }

  Future<void> _removeFeedbackRecording() async {
    if (_activeAudioSource == _EvalAudioSource.feedback) {
      await _player?.stop();
      if (_cachedAudioPath != null) {
        await _player?.loadFile(_cachedAudioPath!);
        _loadedAudioPath = _cachedAudioPath;
      } else {
        _loadedAudioPath = null;
      }
      _activeAudioSource = _EvalAudioSource.student;
    }
    _deleteLocalFeedbackFile(_localFeedbackRecording?.filePath);
    setState(() {
      _localFeedbackRecording = null;
      _pendingFeedbackIntentId = null;
      _feedbackRecDuration = Duration.zero;
      if (_evaluation?.hasFeedbackAudio == true) {
        _removeExistingFeedbackAudio = true;
      }
    });
  }

  Future<void> _toggleFeedbackPreview() async {
    if (_isRecordingFeedback) return;
    if (_activeAudioSource == _EvalAudioSource.feedback &&
        _playback.isPlaying) {
      await _player?.pause();
      return;
    }

    String? pathToPlay = _localFeedbackRecording?.filePath;
    if (pathToPlay == null &&
        _evaluation?.isFeedbackAudioAvailable == true &&
        !_removeExistingFeedbackAudio) {
      if (_cachedFeedbackPath != null) {
        pathToPlay = _cachedFeedbackPath;
      } else {
        final ownerId = ref.read(onlineProfileProvider)?.id ??
            ref.read(cloudAuthRepositoryProvider).currentUserId;
        if (ownerId == null || ownerId.isEmpty) {
          AppSnackbar.error(context, 'تعذر التحقق من جلسة الحساب.');
          return;
        }
        setState(() => _loadingExistingFeedback = true);
        try {
          final cacheKey = FeedbackAudioUploadService.cacheKeyForEvaluation(
            _evaluation!.id,
            editVersion: _evaluation!.editVersion,
          );
          pathToPlay = await ref
              .read(audioCacheRepositoryProvider)
              .getOrDownloadAudio(
                ownerCloudUserId: ownerId,
                submissionId: cacheKey,
                activePlaybackSubmissionId: cacheKey,
              );
          if (mounted) {
            setState(() {
              _cachedFeedbackPath = pathToPlay;
              _loadingExistingFeedback = false;
            });
          }
        } catch (e) {
          if (mounted) {
            setState(() => _loadingExistingFeedback = false);
            AppSnackbar.error(
              context,
              e is AppError ? e.message : 'تعذر تحميل الملاحظة الصوتية.',
            );
          }
          return;
        }
      }
    }

    if (pathToPlay == null) return;
    if (_activeAudioSource != _EvalAudioSource.feedback ||
        _loadedAudioPath != pathToPlay) {
      await _player?.stop();
      await _player?.loadFile(pathToPlay);
      _loadedAudioPath = pathToPlay;
      if (mounted) {
        setState(() => _activeAudioSource = _EvalAudioSource.feedback);
      }
    }
    await _player?.play();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorAr = null;
    });
    try {
      final sub = await ref
          .read(submissionRepositoryProvider)
          .getSubmissionById(widget.submissionId);
      if (sub == null) {
        throw const AppError.validation(message: 'التسميع غير موجود.');
      }
      final eval = await ref
          .read(evaluationRepositoryProvider)
          .getEvaluationForSubmission(widget.submissionId);

      RecitationEvaluation? parentEval;
      if (sub.parentSubmissionId != null &&
          sub.parentSubmissionId!.isNotEmpty) {
        try {
          parentEval = await ref
              .read(evaluationRepositoryProvider)
              .getEvaluationForSubmission(sub.parentSubmissionId!);
        } catch (_) {
          // Non-blocking: show current evaluation even if parent lookup fails.
        }
      }

      if (!mounted) return;
      setState(() {
        _submission = sub;
        _evaluation = eval;
        _parentEvaluation = parentEval;
        _cachedAudioPath = null;
        _audioErrorAr = null;
        _outcome = eval?.recitationOutcome;
        _notes = List.of(eval?.timestampNotes ?? const []);
        _generalNotesCtrl.text = eval?.generalNotes ?? '';
        _includeScores = eval == null ? true : eval.hasScores;
        _memScore = eval?.memorizationScore ?? 8.0;
        _tajweedScore = eval?.tajweedScore ?? 8.0;
        _fluencyScore = eval?.fluencyScore ?? 8.0;
        _accuracyScore = eval?.accuracyScore ?? 8.0;
        _loading = false;
      });
      if (sub.isAudioAvailable) {
        await _loadAudio(sub);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorAr = e is AppError ? e.message : 'تعذر تحميل بيانات التقييم.';
        _loading = false;
      });
    }
  }

  Future<void> _loadAudio(RecitationSubmission sub) async {
    final ownerId = ref.read(onlineProfileProvider)?.id ??
        ref.read(cloudAuthRepositoryProvider).currentUserId;
    if (ownerId == null || ownerId.isEmpty) {
      if (mounted) {
        setState(() {
          _audioLoading = false;
          _audioErrorAr = 'تعذر التحقق من جلسة الحساب لتحميل التسجيل الصوتي.';
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _audioLoading = true;
        _audioErrorAr = null;
      });
    }
    try {
      final audioPath = await ref
          .read(audioCacheRepositoryProvider)
          .getOrDownloadAudio(
            ownerCloudUserId: ownerId,
            submissionId: sub.id,
            activePlaybackSubmissionId: sub.id,
          );
      await ref.read(audioPlayerGatewayProvider).loadFile(audioPath);
      if (!mounted) return;
      setState(() {
        _cachedAudioPath = audioPath;
        _loadedAudioPath = audioPath;
        _activeAudioSource = _EvalAudioSource.student;
        _audioLoading = false;
        _audioErrorAr = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cachedAudioPath = null;
        _audioLoading = false;
        _audioErrorAr = e is AppError
            ? e.message
            : 'تعذر تحميل التسجيل الصوتي. تحقق من الاتصال وحاول مجدداً.';
      });
    }
  }

  (double?, double?, double?, double?)? _parseScores() {
    if (!_includeScores) return (null, null, null, null);
    double round1(double v) => (v.clamp(0.0, 10.0) * 10).roundToDouble() / 10.0;
    return (
      round1(_memScore),
      round1(_tajweedScore),
      round1(_fluencyScore),
      round1(_accuracyScore),
    );
  }

  Future<void> _addTimestampNote() async {
    if (_playback.isPlaying) {
      await _player?.pause();
    } else {
      try {
        await _player?.pause();
      } catch (_) {}
    }
    if (_activeAudioSource != _EvalAudioSource.student) {
      await _ensureStudentAudioActive();
    }
    if (!mounted) return;
    final maxMs = (_submission?.audioDurationSec ?? 900) * 1000;
    final posMs = (_activeAudioSource == _EvalAudioSource.student
            ? _playback.position.inMilliseconds
            : 0)
        .clamp(0, maxMs);
    final textCtrl = TextEditingController();
    String category = 'تجويد';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('ملاحظة عند ${_fmtMs(posMs)}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    for (final c in _categories)
                      ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        onSelected: (_) => setDlg(() => category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  minLines: 2,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'نص الملاحظة',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
    final text = textCtrl.text.trim();
    textCtrl.dispose();
    if (ok != true || text.isEmpty) return;

    setState(() {
      _notes = [
        ..._notes,
        TimestampNote(
          id: _uuid.v4(),
          evaluationId: _evaluation?.id ?? '',
          timestampMs: posMs,
          category: category,
          noteText: text,
        ),
      ]..sort((a, b) => (a.timestampMs ?? 0).compareTo(b.timestampMs ?? 0));
    });
  }

  Future<void> _addOrEditLiveNote({int? editIndex}) async {
    final existing = editIndex != null ? _notes[editIndex] : null;
    final result = await showDialog<({String text, String category})>(
      context: context,
      builder: (_) => _EvalLiveNoteDialog(
        existingText: existing?.noteText,
        existingCategory: existing?.category ?? 'تجويد',
        categories: _categories,
      ),
    );
    if (result == null || !mounted) return;

    final nextNote = TimestampNote(
      id: existing?.id ?? _uuid.v4(),
      evaluationId: _evaluation?.id ?? '',
      timestampMs: null,
      surahId: existing?.surahId,
      ayahNumber: existing?.ayahNumber,
      category: result.category,
      noteText: result.text,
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
  }

  Future<void> _saveDraft() async {
    final sub = _submission;
    if (sub == null) return;
    final scores = _parseScores();
    if (scores == null) return;

    setState(() => _saving = true);
    try {
      final saved =
          await ref.read(evaluationRepositoryProvider).saveDraftEvaluation(
                submissionId: sub.id,
                studentId: sub.studentId,
                recitationOutcome: _outcome,
                memorizationScore: scores.$1,
                tajweedScore: scores.$2,
                fluencyScore: scores.$3,
                accuracyScore: scores.$4,
                generalNotes: _generalNotesCtrl.text.trim(),
                timestampNotes: _notes,
              );
      if (mounted) {
        setState(() => _evaluation = saved);
        AppSnackbar.success(context, 'تم حفظ المسودة بنجاح.');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر حفظ المسودة.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingFeedback = false;
        });
      }
    }
  }

  Future<void> _publishOrEdit() async {
    final sub = _submission;
    if (sub == null) return;
    if (_isRecordingFeedback) {
      AppSnackbar.error(context, 'أوقف تسجيل الملاحظة الصوتية أولاً قبل النشر.');
      return;
    }
    if (_outcome == null) {
      AppSnackbar.error(context, 'اختر نتيجة التسميع (اجتاز أو يُعاد) أولاً.');
      return;
    }
    final scores = _parseScores();
    if (scores == null) return;

    setState(() => _saving = true);
    try {
      String? verifiedFeedbackIntentId;
      if (_localFeedbackRecording != null) {
        setState(() => _uploadingFeedback = true);
        verifiedFeedbackIntentId = await ref
            .read(feedbackAudioUploadServiceProvider)
            .uploadFeedbackAudio(
              submissionId: sub.id,
              localFilePath: _localFeedbackRecording!.filePath,
              sizeBytes: _localFeedbackRecording!.sizeBytes,
              durationSec: _localFeedbackRecording!.durationSec,
              clientFeedbackId: _pendingFeedbackIntentId,
            );
        if (mounted) setState(() => _uploadingFeedback = false);
      }

      final repo = ref.read(evaluationRepositoryProvider);
      final RecitationEvaluation published;
      if (_evaluation != null && _evaluation!.isPublished) {
        published = await repo.editPublishedEvaluation(
          evaluationId: _evaluation!.id,
          expectedVersion: _evaluation!.editVersion,
          recitationOutcome: _outcome!,
          memorizationScore: scores.$1,
          tajweedScore: scores.$2,
          fluencyScore: scores.$3,
          accuracyScore: scores.$4,
          generalNotes: _generalNotesCtrl.text.trim(),
          timestampNotes: _notes,
          feedbackIntentId: verifiedFeedbackIntentId,
          removeFeedbackAudio:
              verifiedFeedbackIntentId == null && _removeExistingFeedbackAudio,
        );
      } else {
        published = await repo.publishEvaluation(
          submissionId: sub.id,
          recitationOutcome: _outcome!,
          memorizationScore: scores.$1,
          tajweedScore: scores.$2,
          fluencyScore: scores.$3,
          accuracyScore: scores.$4,
          generalNotes: _generalNotesCtrl.text.trim(),
          timestampNotes: _notes,
          feedbackIntentId: verifiedFeedbackIntentId,
        );
      }
      if (!mounted) return;
      _deleteLocalFeedbackFile(_localFeedbackRecording?.filePath);
      setState(() {
        _evaluation = published;
        _localFeedbackRecording = null;
        _pendingFeedbackIntentId = null;
        _removeExistingFeedbackAudio = false;
        _cachedFeedbackPath = null;
      });
      OnlineSyncResult? syncResult;
      if (widget.onPublished != null) {
        syncResult = await widget.onPublished!(sub, published);
      }
      if (mounted) {
        AppSnackbar.success(
          context,
          published.editVersion > 1
              ? 'تم تعديل التقييم المنشور بنجاح.'
              : 'تم نشر التقييم للطالب بنجاح.',
        );
        if (syncResult != null &&
            syncResult.synced &&
            syncResult.localStudentId != null &&
            syncResult.suggestedQuarters.isNotEmpty) {
          await _showQuarterConfirmSheet(
            localStudentId: syncResult.localStudentId!,
            quarters: syncResult.suggestedQuarters,
          );
        }
        if (mounted) {
          final router = GoRouter.maybeOf(context);
          if (router != null) {
            router.go('/');
          } else if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        }
      }
    } on ConflictError {
      if (mounted) {
        AppSnackbar.error(
          context,
          'تم تعديل التقييم من جهاز آخر. جاري تحديث البيانات...',
        );
        await _load();
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر نشر التقييم.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingFeedback = false;
        });
      }
    }
  }

  Future<void> _showQuarterConfirmSheet({
    required int localStudentId,
    required List<QuarterIntersection> quarters,
  }) async {
    final selected = <int>{
      for (final q in quarters)
        if (q.isFullyCovered) q.globalQuarter,
    };
    if (selected.isEmpty && quarters.isNotEmpty) {
      selected.add(quarters.first.globalQuarter);
    }

    final confirm = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تأكيد تحديث سجل الحفظ والأرباع',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'اختر الأرباع التي ترغب بتعليمها كمحفوظة لهذا الطالب:',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              for (final q in quarters)
                CheckboxListTile(
                  value: selected.contains(q.globalQuarter),
                  onChanged: (v) => setSheet(() {
                    if (v == true) {
                      selected.add(q.globalQuarter);
                    } else {
                      selected.remove(q.globalQuarter);
                    }
                  }),
                  title: Text('الجزء ${q.juzNumber} — الربع ${q.quarterIndex}'),
                  subtitle: Text(
                    q.isFullyCovered
                        ? 'مغطّى بالكامل'
                        : 'تغطية جزئية (${q.coveredAyahs}/${q.totalQuarterAyahs} آية)',
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('تخطي'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: selected.isEmpty
                          ? null
                          : () => Navigator.pop(ctx, true),
                      child: const Text('تأكيد التحديث'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirm != true || !mounted) return;
    final quarterSvc = ref.read(juzQuarterProgressServiceProvider);
    for (final q in quarters) {
      if (selected.contains(q.globalQuarter)) {
        await quarterSvc.setQuarterCompleted(
          localStudentId,
          q.juzNumber,
          q.quarterIndex,
          true,
        );
      }
    }
    await ref
        .read(memorizedJuzSyncServiceProvider)
        .syncForLocalStudent(localStudentId);
    if (mounted) {
      AppSnackbar.success(context, 'تم تحديث سجل الأرباع المحفوظة.');
    }
  }

  String _fmtMs(int ms) {
    final d = Duration(milliseconds: ms);
    return '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final sub = _submission;
    final liveAvg = _includeScores
        ? (((_memScore + _tajweedScore + _fluencyScore + _accuracyScore) / 4.0) *
                    10)
                .roundToDouble() /
            10.0
        : null;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('تقييم التسميع'),
        actions: [
          if (_cachedAudioPath != null && sub != null)
            IconButton(
              tooltip: 'حفظ نسخة على الجهاز',
              icon: const Icon(Icons.download_outlined),
              onPressed: () => saveAudioCopyToDevice(
                context,
                localFilePath: _cachedAudioPath!,
                labelAr: sub.portion.portionLabelAr,
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _errorAr != null
              ? Center(child: Text(_errorAr!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (sub != null)
                      Card(
                        child: ListTile(
                          title: Text(
                            '${sub.studentDisplayName ?? "طالب"} — ${sub.portion.portionLabelAr}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            sub.isLiveCall
                                ? '${sub.portion.recitationType.arabicLabel} • مكالمة / لايف'
                                : '${sub.portion.recitationType.arabicLabel} • ${AudioRetentionFormatter.formatExpiryCountdown(audioStatus: sub.audioStatus, audioExpiresAt: sub.audioExpiresAt)}',
                          ),
                          trailing: sub.isLiveCall
                              ? const Chip(
                                  avatar: Icon(
                                    Icons.phone_in_talk_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: Text('مكالمة / لايف'),
                                  backgroundColor: Color(0xFFE8F3EE),
                                )
                              : null,
                        ),
                      ),
                    if (_parentEvaluation != null) ...[
                      const SizedBox(height: 8),
                      Card(
                        color: const Color(0xFFFFFBEB),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'ملاحظات التسميع السابق (إعادة)',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                  if (_parentEvaluation!.finalScore != null)
                                    Text(
                                      '${_parentEvaluation!.finalScore!.toStringAsFixed(1)} / 10',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                ],
                              ),
                              if (_parentEvaluation!.generalNotes != null &&
                                  _parentEvaluation!.generalNotes!
                                      .trim()
                                      .isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _parentEvaluation!.generalNotes!.trim(),
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                              if (_parentEvaluation!.timestampNotes.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                for (final pn
                                    in _parentEvaluation!.timestampNotes)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      pn.timestampMs != null
                                          ? '• [${_fmtMs(pn.timestampMs!)}] (${pn.category}): ${pn.noteText}'
                                          : '• (${pn.category}): ${pn.noteText}',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (sub != null &&
                        sub.studentNotes != null &&
                        sub.studentNotes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ملاحظات الطالب',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(sub.studentNotes!.trim()),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (sub != null && sub.isLiveCall)
                      const SizedBox.shrink()
                    else if (sub != null && !sub.isAudioAvailable)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'انتهت صلاحية التسجيل الصوتي — يمكنك متابعة التقييم النصي.',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
                        ),
                      )
                    else if (_audioLoading)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 12),
                              Text('جاري تحميل التسجيل الصوتي...'),
                            ],
                          ),
                        ),
                      )
                    else if (_cachedAudioPath != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    tooltip: 'رجوع 5 ثوانٍ',
                                    icon: const Icon(Icons.replay_5),
                                    onPressed: () async {
                                      await _ensureStudentAudioActive();
                                      await ref
                                          .read(audioPlayerGatewayProvider)
                                          .seek(
                                            _playback.position -
                                                const Duration(seconds: 5),
                                          );
                                    },
                                  ),
                                  IconButton(
                                    iconSize: 40,
                                    icon: Icon(
                                      _activeAudioSource ==
                                                  _EvalAudioSource.student &&
                                              _playback.isPlaying
                                          ? Icons.pause_circle
                                          : Icons.play_circle,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: _toggleStudentPlayback,
                                  ),
                                  IconButton(
                                    tooltip: 'تقديم 5 ثوانٍ',
                                    icon: const Icon(Icons.forward_5),
                                    onPressed: () async {
                                      await _ensureStudentAudioActive();
                                      await ref
                                          .read(audioPlayerGatewayProvider)
                                          .seek(
                                            _playback.position +
                                                const Duration(seconds: 5),
                                          );
                                    },
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      const speeds = [0.75, 1.0, 1.25, 1.5];
                                      final idx = speeds.indexWhere(
                                        (s) => (s - _playback.speed).abs() < 0.05,
                                      );
                                      final next = speeds[(idx + 1) % speeds.length];
                                      ref
                                          .read(audioPlayerGatewayProvider)
                                          .setSpeed(next);
                                    },
                                    child: Text('${_playback.speed}×'),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _activeAudioSource ==
                                            _EvalAudioSource.student &&
                                        _playback.duration.inMilliseconds > 0
                                    ? _playback.position.inMilliseconds
                                        .clamp(
                                          0,
                                          _playback.duration.inMilliseconds,
                                        )
                                        .toDouble()
                                    : 0.0,
                                max: _activeAudioSource ==
                                            _EvalAudioSource.student &&
                                        _playback.duration.inMilliseconds > 0
                                    ? _playback.duration.inMilliseconds
                                        .toDouble()
                                    : 1.0,
                                onChanged: (ms) async {
                                  await _ensureStudentAudioActive();
                                  await ref
                                      .read(audioPlayerGatewayProvider)
                                      .seek(Duration(milliseconds: ms.round()));
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _fmtMs(
                                        _activeAudioSource ==
                                                _EvalAudioSource.student
                                            ? _playback.position.inMilliseconds
                                            : 0,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      _fmtMs(
                                        _activeAudioSource ==
                                                    _EvalAudioSource.student &&
                                                _playback
                                                        .duration.inMilliseconds >
                                                    0
                                            ? _playback.duration.inMilliseconds
                                            : (sub?.audioDurationSec ?? 0) * 1000,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: _addTimestampNote,
                                icon: const Icon(Icons.add_comment_outlined),
                                label: const Text(
                                  'إضافة ملاحظة عند اللحظة الحالية',
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (sub != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _audioErrorAr ??
                                    'تعذر تحميل التسجيل الصوتي حالياً.',
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => _loadAudio(sub),
                                icon: const Icon(Icons.refresh),
                                label: const Text('إعادة تحميل التسجيل الصوتي'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (sub?.isLiveCall == true || _notes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sub?.isLiveCall == true
                                  ? 'ملاحظات المكالمة'
                                  : 'ملاحظات زمنية',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (sub?.isLiveCall == true) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () => _addOrEditLiveNote(),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('إضافة ملاحظة'),
                            ),
                          ],
                        ],
                      ),
                      for (var i = 0; i < _notes.length; i++)
                        ListTile(
                          leading: _notes[i].timestampMs != null
                              ? ActionChip(
                                  label: Text(_fmtMs(_notes[i].timestampMs!)),
                                  onPressed: _cachedAudioPath == null
                                      ? null
                                      : () async {
                                          await _ensureStudentAudioActive();
                                          await ref
                                              .read(audioPlayerGatewayProvider)
                                              .seek(_notes[i].position!);
                                        },
                                )
                              : Chip(label: Text(_notes[i].category)),
                          title: Text(_notes[i].noteText),
                          subtitle: _notes[i].timestampMs != null
                              ? Text(_notes[i].category)
                              : (_notes[i].ayahNumber != null
                                  ? Text('آية ${_notes[i].ayahNumber}')
                                  : null),
                          onTap: sub?.isLiveCall == true
                              ? () => _addOrEditLiveNote(editIndex: i)
                              : null,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                setState(() => _notes.removeAt(i)),
                          ),
                        ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'قرار التسميع (إلزامي)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'اجتاز', label: Text('اجتاز')),
                        ButtonSegment(value: 'يُعاد', label: Text('يُعاد')),
                      ],
                      emptySelectionAllowed: true,
                      selected: _outcome == null ? const {} : {_outcome!},
                      onSelectionChanged: (s) =>
                          setState(() => _outcome = s.isEmpty ? null : s.first),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'تقييم الدرجات (0 إلى 10)',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (liveAvg != null) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8F3EE),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            '${liveAvg.toStringAsFixed(1)} / 10 (${GradeUtils.scoreToGrade(liveAvg)})',
                                            style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Switch(
                                  value: _includeScores,
                                  onChanged: (v) =>
                                      setState(() => _includeScores = v),
                                ),
                              ],
                            ),
                            if (_includeScores) ...[
                              const SizedBox(height: 8),
                              _EvalScoreSlider(
                                label: 'الحفظ',
                                value: _memScore,
                                onChanged: (v) =>
                                    setState(() => _memScore = v),
                              ),
                              _EvalScoreSlider(
                                label: 'التجويد',
                                value: _tajweedScore,
                                onChanged: (v) =>
                                    setState(() => _tajweedScore = v),
                              ),
                              _EvalScoreSlider(
                                label: 'الطلاقة',
                                value: _fluencyScore,
                                onChanged: (v) =>
                                    setState(() => _fluencyScore = v),
                              ),
                              _EvalScoreSlider(
                                label: 'الدقة',
                                value: _accuracyScore,
                                onChanged: (v) =>
                                    setState(() => _accuracyScore = v),
                              ),
                            ] else
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Text(
                                  'سيتم نشر التقييم بقرار (اجتاز / يُعاد) بدون درجات رقمية.',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _generalNotesCtrl,
                      minLines: 3,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات عامة للطالب (اختياري)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (sub == null || !sub.isLiveCall) ...[
                      const SizedBox(height: 12),
                      _TeacherVoiceFeedbackCard(
                        isRecording: _isRecordingFeedback,
                        recordingDuration: _feedbackRecDuration,
                        localRecording: _localFeedbackRecording,
                        hasExistingAvailable:
                            _evaluation?.isFeedbackAudioAvailable == true &&
                                !_removeExistingFeedbackAudio,
                        hasExistingExpired:
                            _evaluation?.isFeedbackAudioExpired == true &&
                                !_removeExistingFeedbackAudio,
                        existingDurationSec:
                            _evaluation?.feedbackAudioDurationSec,
                        isPlayingPreview:
                            _activeAudioSource == _EvalAudioSource.feedback &&
                                _playback.isPlaying,
                        loadingPreview: _loadingExistingFeedback,
                        disabled: _saving,
                        onStartRecord: _startFeedbackRecording,
                        onStopRecord: _stopFeedbackRecording,
                        onCancelRecord: _cancelFeedbackRecording,
                        onTogglePreview: _toggleFeedbackPreview,
                        onRemove: _removeFeedbackRecording,
                        formatMs: _fmtMs,
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (_evaluation?.isPublished != true) ...[
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 52),
                              ),
                              onPressed: _saving ? null : _saveDraft,
                              child: const Text('حفظ مسودة'),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 52),
                            ),
                            onPressed: _saving ? null : _publishOrEdit,
                            child: Text(
                              _uploadingFeedback
                                  ? 'جاري رفع الملاحظة الصوتية...'
                                  : _evaluation?.isPublished == true
                                      ? 'حفظ تعديل التقييم'
                                      : 'نشر التقييم',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}

class _EvalScoreSlider extends StatelessWidget {
  const _EvalScoreSlider({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)} / 10',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.dividerLight,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.12),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            min: 0,
            max: 10,
            divisions: 20,
            value: value.clamp(0.0, 10.0),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _TeacherVoiceFeedbackCard extends StatelessWidget {
  const _TeacherVoiceFeedbackCard({
    required this.isRecording,
    required this.recordingDuration,
    required this.localRecording,
    required this.hasExistingAvailable,
    required this.hasExistingExpired,
    required this.existingDurationSec,
    required this.isPlayingPreview,
    required this.loadingPreview,
    required this.disabled,
    required this.onStartRecord,
    required this.onStopRecord,
    required this.onCancelRecord,
    required this.onTogglePreview,
    required this.onRemove,
    required this.formatMs,
  });

  final bool isRecording;
  final Duration recordingDuration;
  final RecordingResult? localRecording;
  final bool hasExistingAvailable;
  final bool hasExistingExpired;
  final int? existingDurationSec;
  final bool isPlayingPreview;
  final bool loadingPreview;
  final bool disabled;
  final VoidCallback onStartRecord;
  final VoidCallback onStopRecord;
  final VoidCallback onCancelRecord;
  final VoidCallback onTogglePreview;
  final VoidCallback onRemove;
  final String Function(int ms) formatMs;

  @override
  Widget build(BuildContext context) {
    final hasLocal = localRecording != null;
    final hasPlayable = hasLocal || hasExistingAvailable;
    final durSec = hasLocal
        ? localRecording!.durationSec
        : (existingDurationSec ?? 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.record_voice_over_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ملاحظة صوتية للطالب (اختياري)',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'صحّح النطق أو التشكيل بصوتك • حد أقصى 5 دقائق (تُحفظ 14 يوماً)',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isRecording) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.fiber_manual_record,
                        color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'جاري التسجيل... ${formatMs(recordingDuration.inMilliseconds)} / 05:00',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCancelRecord,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onStopRecord,
                      icon: const Icon(Icons.stop, size: 18),
                      label: const Text('إيقاف وحفظ'),
                    ),
                  ),
                ],
              ),
            ] else if (hasPlayable) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3EE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    if (loadingPreview)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else
                      IconButton(
                        iconSize: 34,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          isPlayingPreview
                              ? Icons.pause_circle
                              : Icons.play_circle,
                          color: AppColors.primary,
                        ),
                        onPressed: disabled ? null : onTogglePreview,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasLocal
                                ? 'ملاحظة صوتية جاهزة للنشر'
                                : 'ملاحظة صوتية مرفقة بالتقييم',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'المدة: ${formatMs(durSec * 1000)}',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'إعادة التسجيل',
                      icon: const Icon(Icons.mic_outlined,
                          color: AppColors.primary),
                      onPressed: disabled ? null : onStartRecord,
                    ),
                    IconButton(
                      tooltip: 'حذف الملاحظة الصوتية',
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.error),
                      onPressed: disabled ? null : onRemove,
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (hasExistingExpired)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'انتهت صلاحية الملاحظة الصوتية السابقة. يمكنك تسجيل ملاحظة جديدة.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: disabled ? null : onStartRecord,
                icon: const Icon(Icons.mic_none),
                label: const Text('تسجيل ملاحظة صوتية'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EvalLiveNoteDialog extends StatefulWidget {
  const _EvalLiveNoteDialog({
    required this.existingText,
    required this.existingCategory,
    required this.categories,
  });

  final String? existingText;
  final String existingCategory;
  final List<String> categories;

  @override
  State<_EvalLiveNoteDialog> createState() => _EvalLiveNoteDialogState();
}

class _EvalLiveNoteDialogState extends State<_EvalLiveNoteDialog> {
  late final TextEditingController _textCtrl;
  late String _category;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.existingText ?? '');
    _category = widget.existingCategory;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existingText == null ? 'إضافة ملاحظة لايف' : 'تعديل الملاحظة',
      ),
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
            Navigator.pop(context, (text: text, category: _category));
          },
          child: Text(widget.existingText == null ? 'إضافة' : 'حفظ'),
        ),
      ],
    );
  }
}
