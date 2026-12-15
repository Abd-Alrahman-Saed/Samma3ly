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
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';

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
                      Text(
                        sub.portion.portionLabelAr,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      if (!sub.isAudioAvailable)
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
                                      _playback.isPlaying
                                          ? Icons.pause_circle
                                          : Icons.play_circle,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: () {
                                      final p =
                                          ref.read(audioPlayerGatewayProvider);
                                      _playback.isPlaying ? p.pause() : p.play();
                                    },
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: _playback.duration.inMilliseconds > 0
                                          ? _playback.position.inMilliseconds
                                              .clamp(
                                                0,
                                                _playback
                                                    .duration.inMilliseconds,
                                              )
                                              .toDouble()
                                          : 0.0,
                                      max: _playback.duration.inMilliseconds > 0
                                          ? _playback.duration.inMilliseconds
                                              .toDouble()
                                          : 1.0,
                                      onChanged: (ms) => ref
                                          .read(audioPlayerGatewayProvider)
                                          .seek(Duration(milliseconds: ms.round())),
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
                        const Text(
                          'ملاحظات المعلم الزمنية',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        for (final n in eval.timestampNotes)
                          Card(
                            child: ListTile(
                              leading: Tooltip(
                                message: _cachedAudioPath == null
                                    ? 'التسجيل الصوتي غير متاح للانتقال الزمني'
                                    : 'اضغط للانتقال إلى ${_fmtMs(n.timestampMs)}',
                                child: ActionChip(
                                  label: Text(_fmtMs(n.timestampMs)),
                                  onPressed: _cachedAudioPath == null
                                      ? null
                                      : () async {
                                          final p = ref
                                              .read(audioPlayerGatewayProvider);
                                          await p.seek(n.position);
                                          await p.play();
                                        },
                                ),
                              ),
                              title: Text(n.noteText),
                              subtitle: Text(n.category),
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
