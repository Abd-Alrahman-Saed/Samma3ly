import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/grade_utils.dart';
import '../../../../data/audio/audio_export_helper.dart';
import '../../../../domain/entities/online/recitation_evaluation.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/repositories/online/audio_player_gateway.dart';
import '../../../../domain/services/online/audio_retention_formatter.dart';
import '../../../../domain/services/online/feedback_audio_upload_service.dart';
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';

enum _StudentAudioSource { submission, feedback }

class StudentEvaluationDetailScreen extends ConsumerStatefulWidget {
  const StudentEvaluationDetailScreen({
    super.key,
    required this.submissionId,
  });

  final String submissionId;

  @override
  ConsumerState<StudentEvaluationDetailScreen> createState() =>
      _StudentEvaluationDetailScreenState();
}

class _StudentEvaluationDetailScreenState
    extends ConsumerState<StudentEvaluationDetailScreen> {
  RecitationSubmission? _submission;
  RecitationEvaluation? _evaluation;
  String? _cachedAudioPath;
  bool _audioLoading = false;
  String? _audioErrorAr;
  String? _cachedFeedbackAudioPath;
  bool _feedbackAudioLoading = false;
  String? _feedbackAudioErrorAr;
  _StudentAudioSource _activeAudioSource = _StudentAudioSource.submission;
  AudioPlaybackState _playback = const AudioPlaybackState();
  bool _loading = true;
  String? _errorAr;
  StreamSubscription<AudioPlaybackState>? _playSub;
  AudioPlayerGateway? _player;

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
    _player?.stop();
    super.dispose();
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

      if (!mounted) return;
      setState(() {
        _submission = sub;
        _evaluation = eval != null && eval.isPublished ? eval : null;
        _cachedAudioPath = null;
        _audioErrorAr = null;
        _cachedFeedbackAudioPath = null;
        _feedbackAudioErrorAr = null;
        _loading = false;
      });
      if (sub.isAudioAvailable) {
        await _loadAudio(sub);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorAr = e is AppError ? e.message : 'تعذر تحميل التقييم.';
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
        _activeAudioSource = _StudentAudioSource.submission;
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

  Future<void> _ensureSubmissionAudioActive() async {
    if (_activeAudioSource == _StudentAudioSource.submission) return;
    if (_cachedAudioPath == null) return;
    await _player?.stop();
    await _player?.loadFile(_cachedAudioPath!);
    if (mounted) {
      setState(() => _activeAudioSource = _StudentAudioSource.submission);
    }
  }

  Future<void> _toggleSubmissionPlayback() async {
    if (_activeAudioSource != _StudentAudioSource.submission) {
      await _ensureSubmissionAudioActive();
      await _player?.play();
      return;
    }
    if (_playback.isPlaying) {
      await _player?.pause();
    } else {
      await _player?.play();
    }
  }

  Future<void> _loadAndPlayFeedbackAudio(RecitationEvaluation eval) async {
    if (_activeAudioSource == _StudentAudioSource.feedback &&
        _playback.isPlaying) {
      await _player?.pause();
      return;
    }

    var path = _cachedFeedbackAudioPath;
    if (path == null) {
      final ownerId = ref.read(onlineProfileProvider)?.id ??
          ref.read(cloudAuthRepositoryProvider).currentUserId;
      if (ownerId == null || ownerId.isEmpty) {
        if (mounted) {
          setState(() {
            _feedbackAudioErrorAr =
                'تعذر التحقق من جلسة الحساب لتحميل ملاحظة المعلم الصوتية.';
          });
        }
        return;
      }
      setState(() {
        _feedbackAudioLoading = true;
        _feedbackAudioErrorAr = null;
      });
      try {
        final cacheKey = FeedbackAudioUploadService.cacheKeyForEvaluation(
          eval.id,
          editVersion: eval.editVersion,
        );
        path = await ref.read(audioCacheRepositoryProvider).getOrDownloadAudio(
              ownerCloudUserId: ownerId,
              submissionId: cacheKey,
              activePlaybackSubmissionId: cacheKey,
            );
        if (!mounted) return;
        setState(() {
          _cachedFeedbackAudioPath = path;
          _feedbackAudioLoading = false;
          _feedbackAudioErrorAr = null;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _feedbackAudioLoading = false;
          _feedbackAudioErrorAr = e is AppError
              ? e.message
              : 'تعذر تحميل ملاحظة المعلم الصوتية. تحقق من الاتصال وحاول مجدداً.';
        });
        return;
      }
    }

    if (_activeAudioSource != _StudentAudioSource.feedback) {
      await _player?.stop();
      await _player?.loadFile(path);
      if (mounted) {
        setState(() => _activeAudioSource = _StudentAudioSource.feedback);
      }
    }
    await _player?.play();
  }

  String _fmtMs(int ms) {
    final d = Duration(milliseconds: ms);
    return '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final sub = _submission;
    final eval = _evaluation;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('تفاصيل التقييم'),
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
                    if (sub != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sub.portion.portionLabelAr,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          if (sub.isLiveCall)
                            const Chip(
                              avatar: Icon(
                                Icons.phone_in_talk_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text('مكالمة / لايف'),
                              backgroundColor: Color(0xFFE8F3EE),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (sub.isLiveCall)
                        const SizedBox.shrink()
                      else if (!sub.isAudioAvailable)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'انتهت صلاحية التسجيل الصوتي — التقييم النصي محفوظ',
                            style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
                          ),
                        )
                      else ...[
                        Text(
                          AudioRetentionFormatter.formatExpiryCountdown(
                            audioStatus: sub.audioStatus,
                            audioExpiresAt: sub.audioExpiresAt,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (_audioLoading) ...[
                          const SizedBox(height: 10),
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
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
                          ),
                        ] else if (_cachedAudioPath != null) ...[
                          const SizedBox(height: 10),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  IconButton(
                                    iconSize: 36,
                                    icon: Icon(
                                      _activeAudioSource ==
                                                  _StudentAudioSource
                                                      .submission &&
                                              _playback.isPlaying
                                          ? Icons.pause_circle
                                          : Icons.play_circle,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: _toggleSubmissionPlayback,
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: _activeAudioSource ==
                                                  _StudentAudioSource
                                                      .submission &&
                                              _playback.duration.inMilliseconds >
                                                  0
                                          ? _playback.position.inMilliseconds
                                              .clamp(
                                                0,
                                                _playback
                                                    .duration.inMilliseconds,
                                              )
                                              .toDouble()
                                          : 0.0,
                                      max: _activeAudioSource ==
                                                  _StudentAudioSource
                                                      .submission &&
                                              _playback.duration.inMilliseconds >
                                                  0
                                          ? _playback.duration.inMilliseconds
                                              .toDouble()
                                          : 1.0,
                                      onChanged: (ms) async {
                                        await _ensureSubmissionAudioActive();
                                        await ref
                                            .read(audioPlayerGatewayProvider)
                                            .seek(
                                              Duration(
                                                milliseconds: ms.round(),
                                              ),
                                            );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else if (_audioErrorAr != null) ...[
                          const SizedBox(height: 10),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    _audioErrorAr!,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _loadAudio(sub),
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('إعادة تحميل التسجيل الصوتي'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                    const SizedBox(height: 16),
                    if (eval == null)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('التسميع بانتظار تقييم المعلم.'),
                        ),
                      )
                    else ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'نتيجة التقييم',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      Chip(
                                        label: Text(
                                          eval.recitationOutcome ?? '',
                                          style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontWeight: FontWeight.w700,
                                            color: eval.isPassed
                                                ? AppColors.primary
                                                : AppColors.error,
                                          ),
                                        ),
                                        backgroundColor: eval.isPassed
                                            ? const Color(0xFFE8F3EE)
                                            : const Color(0xFFFEE2E2),
                                      ),
                                      if (eval.editVersion > 1)
                                        const Chip(label: Text('تم التعديل')),
                                    ],
                                  ),
                                ],
                              ),
                              if (eval.hasScores && eval.finalScore != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F3EE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'الدرجة النهائية',
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          Text(
                                            '${eval.finalScore!.toStringAsFixed(1)} / 10',
                                            style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          GradeUtils.scoreToGrade(
                                            eval.finalScore!,
                                          ),
                                          style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GridView.count(
                                  crossAxisCount: 2,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  mainAxisSpacing: 8,
                                  crossAxisSpacing: 8,
                                  childAspectRatio: 1.75,
                                  children: [
                                    _CriterionScoreBox(
                                      label: 'الحفظ',
                                      score: eval.memorizationScore ?? 0,
                                    ),
                                    _CriterionScoreBox(
                                      label: 'التجويد',
                                      score: eval.tajweedScore ?? 0,
                                    ),
                                    _CriterionScoreBox(
                                      label: 'الطلاقة',
                                      score: eval.fluencyScore ?? 0,
                                    ),
                                    _CriterionScoreBox(
                                      label: 'الدقة',
                                      score: eval.accuracyScore ?? 0,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (eval.hasFeedbackAudio) ...[
                        const SizedBox(height: 10),
                        _StudentTeacherFeedbackAudioCard(
                          evaluation: eval,
                          isActiveSource:
                              _activeAudioSource == _StudentAudioSource.feedback,
                          playback: _playback,
                          isLoading: _feedbackAudioLoading,
                          errorAr: _feedbackAudioErrorAr,
                          onTogglePlay: () => _loadAndPlayFeedbackAudio(eval),
                          onSeek: (ms) => ref
                              .read(audioPlayerGatewayProvider)
                              .seek(Duration(milliseconds: ms.round())),
                          onCycleSpeed: () {
                            const speeds = [0.75, 1.0, 1.25, 1.5];
                            final idx = speeds.indexWhere(
                              (s) => (s - _playback.speed).abs() < 0.05,
                            );
                            final next = speeds[(idx + 1) % speeds.length];
                            ref.read(audioPlayerGatewayProvider).setSpeed(next);
                          },
                          formatMs: _fmtMs,
                        ),
                      ],
                      if (eval.generalNotes != null &&
                          eval.generalNotes!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ملاحظات المعلم العامة',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(eval.generalNotes!),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (eval.timestampNotes.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          sub?.isLiveCall == true
                              ? 'ملاحظات المعلم'
                              : 'ملاحظات المعلم الزمنية',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        for (final n in eval.timestampNotes)
                          Card(
                            child: ListTile(
                              leading: n.timestampMs != null
                                  ? Tooltip(
                                      message: _cachedAudioPath == null
                                          ? 'التسجيل الصوتي غير متاح للانتقال الزمني'
                                          : 'اضغط للانتقال إلى ${_fmtMs(n.timestampMs!)}',
                                      child: ActionChip(
                                        label: Text(_fmtMs(n.timestampMs!)),
                                        onPressed: _cachedAudioPath == null
                                            ? null
                                            : () async {
                                                await _ensureSubmissionAudioActive();
                                                final p = ref.read(
                                                  audioPlayerGatewayProvider,
                                                );
                                                await p.seek(n.position!);
                                                await p.play();
                                              },
                                      ),
                                    )
                                  : Chip(label: Text(n.category)),
                              title: Text(n.noteText),
                              subtitle: n.timestampMs != null
                                  ? Text(n.category)
                                  : (n.ayahNumber != null
                                      ? Text('آية ${n.ayahNumber}')
                                      : null),
                            ),
                          ),
                      ],
                      if (eval.needsRepeat && sub != null) ...[
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 54),
                          ),
                          onPressed: () => context.push(
                            '/student/record',
                            extra: StudentRecordArgs(
                              portion: sub.portion,
                              assignmentId: sub.assignmentId,
                              parentSubmissionId: sub.id,
                            ),
                          ),
                          child: const Text('إعادة التسميع'),
                        ),
                      ],
                    ],
                  ],
                ),
    );
  }
}

class _CriterionScoreBox extends StatelessWidget {
  const _CriterionScoreBox({required this.label, required this.score});

  final String label;
  final double score;

  Color _barColor(double s) {
    if (s >= 8.0) return AppColors.primary;
    if (s >= 6.0) return const Color(0xFFD97706);
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0.0, 10.0);
    final color = _barColor(clamped);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.appBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${clamped.toStringAsFixed(1)} / 10',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: clamped / 10.0,
              minHeight: 6,
              backgroundColor: AppColors.dividerLight,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentTeacherFeedbackAudioCard extends StatelessWidget {
  const _StudentTeacherFeedbackAudioCard({
    required this.evaluation,
    required this.isActiveSource,
    required this.playback,
    required this.isLoading,
    required this.errorAr,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onCycleSpeed,
    required this.formatMs,
  });

  final RecitationEvaluation evaluation;
  final bool isActiveSource;
  final AudioPlaybackState playback;
  final bool isLoading;
  final String? errorAr;
  final VoidCallback onTogglePlay;
  final ValueChanged<double> onSeek;
  final VoidCallback onCycleSpeed;
  final String Function(int ms) formatMs;

  @override
  Widget build(BuildContext context) {
    if (evaluation.isFeedbackAudioExpired) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.record_voice_over_outlined,
                color: Color(0xFFB45309), size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'انتهت صلاحية ملاحظة المعلم الصوتية.',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    final totalMs = isActiveSource && playback.duration.inMilliseconds > 0
        ? playback.duration.inMilliseconds
        : (evaluation.feedbackAudioDurationSec ?? 0) * 1000;
    final posMs =
        isActiveSource ? playback.position.inMilliseconds.clamp(0, totalMs) : 0;

    return Card(
      color: const Color(0xFFF3FAF7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.record_voice_over_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'ملاحظة صوتية من المعلم',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (evaluation.feedbackAudioDurationSec != null)
                  Text(
                    formatMs(evaluation.feedbackAudioDurationSec! * 1000),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            if (evaluation.feedbackAudioExpiresAt != null) ...[
              const SizedBox(height: 2),
              Text(
                AudioRetentionFormatter.formatExpiryCountdown(
                  audioStatus: AudioStatus.available,
                  audioExpiresAt: evaluation.feedbackAudioExpiresAt!,
                ),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (errorAr != null) ...[
              Text(
                errorAr!,
                style: const TextStyle(color: AppColors.error, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: onTogglePlay,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('إعادة تحميل الملاحظة الصوتية'),
              ),
            ] else ...[
              Row(
                children: [
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else
                    IconButton(
                      iconSize: 38,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        isActiveSource && playback.isPlaying
                            ? Icons.pause_circle
                            : Icons.play_circle,
                        color: AppColors.primary,
                      ),
                      onPressed: onTogglePlay,
                    ),
                  Expanded(
                    child: Slider(
                      value: totalMs > 0 ? posMs.toDouble() : 0.0,
                      max: totalMs > 0 ? totalMs.toDouble() : 1.0,
                      onChanged: isActiveSource && totalMs > 0 ? onSeek : null,
                    ),
                  ),
                  if (isActiveSource)
                    TextButton(
                      onPressed: onCycleSpeed,
                      child: Text('${playback.speed}×'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
