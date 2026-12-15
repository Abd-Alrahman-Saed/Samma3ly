import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_draft.dart';
import '../../../../domain/repositories/online/audio_player_gateway.dart';
import '../../../../domain/repositories/online/audio_recorder_gateway.dart';
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';
import '../../portion_picker/quran_portion_picker.dart';
import '../../relationships/providers/relationship_provider.dart';

class StudentRecorderScreen extends ConsumerStatefulWidget {
  const StudentRecorderScreen({super.key, this.args});

  final StudentRecordArgs? args;

  @override
  ConsumerState<StudentRecorderScreen> createState() =>
      _StudentRecorderScreenState();
}

class _StudentRecorderScreenState extends ConsumerState<StudentRecorderScreen>
    with WidgetsBindingObserver {
  static const _privacyPrefKey = 'samma3ly_recording_privacy_accepted_v1';
  static const _uuid = Uuid();

  final _notesCtrl = TextEditingController();
  bool _privacyAccepted = false;
  QuranPortion? _portion;
  RecorderState _recorderState = RecorderState.idle;
  Duration _elapsed = Duration.zero;
  double _amplitude = 0.0;
  bool _durationWarning = false;
  RecordingResult? _recorded;
  String? _currentDraftId;
  AudioPlaybackState _playbackState = const AudioPlaybackState();

  final _subs = <StreamSubscription<dynamic>>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialDraft = widget.args?.draft;
    _portion = initialDraft?.portion ?? widget.args?.portion;
    if (initialDraft != null) {
      _currentDraftId = initialDraft.clientSubmissionId;
      _notesCtrl.text = initialDraft.studentNotes ?? '';
      _recorded = RecordingResult(
        filePath: initialDraft.localAudioPath,
        durationSec: initialDraft.audioDurationSec,
        sizeBytes: initialDraft.audioSizeBytes,
      );
      _loadDraftAudio(initialDraft);
    }
    _loadPrivacyFlag();
    final recorder = ref.read(audioRecorderGatewayProvider);
    final player = ref.read(audioPlayerGatewayProvider);
    _subs.add(recorder.watchState().listen((s) {
      if (mounted) setState(() => _recorderState = s);
    }));
    _subs.add(recorder.watchDuration().listen((d) {
      if (mounted) setState(() => _elapsed = d);
    }));
    _subs.add(recorder.watchAmplitude().listen((a) {
      if (mounted) setState(() => _amplitude = a);
    }));
    _subs.add(recorder.watchDurationWarning().listen((w) {
      if (mounted) setState(() => _durationWarning = w);
    }));
    _subs.add(recorder.watchAutoStopped().listen((result) async {
      if (!mounted) return;
      setState(() {
        _recorded = result;
        _currentDraftId ??= _uuid.v4();
      });
      await ref.read(audioPlayerGatewayProvider).loadFile(result.filePath);
      if (mounted) {
        AppSnackbar.success(
          context,
          'تم إيقاف التسجيل تلقائياً عند الوصول للحد الأقصى (15 دقيقة).',
        );
      }
    }));
    _subs.add(player.watchState().listen((s) {
      if (mounted) setState(() => _playbackState = s);
    }));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(audioRecorderGatewayProvider).handleInterruption();
    }
  }

  Future<void> _loadDraftAudio(RecitationDraft draft) async {
    try {
      final file = File(draft.localAudioPath);
      if (!await file.exists()) {
        if (mounted) {
          setState(() => _recorded = null);
          AppSnackbar.error(
            context,
            'ملف التسجيل الصوتي غير موجود على الجهاز. يمكنك إعادة التسجيل.',
          );
        }
        return;
      }
      await ref.read(audioPlayerGatewayProvider).loadFile(draft.localAudioPath);
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(
          context,
          'تعذر تحميل ملف التسجيل للمعاينة. يمكنك إعادة المحاولة أو إعادة التسجيل.',
        );
      }
    }
  }

  Future<void> _loadPrivacyFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accepted = prefs.getBool(_privacyPrefKey) ?? false;
      if (mounted) setState(() => _privacyAccepted = accepted);
    } catch (_) {}
  }

  Future<void> _acceptPrivacy() async {
    setState(() => _privacyAccepted = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_privacyPrefKey, true);
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_recorderState != RecorderState.idle) {
      ref.read(audioRecorderGatewayProvider).cancel();
    }
    for (final s in _subs) {
      s.cancel();
    }
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<String> _nextDraftFilePath() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'recitation_drafts'));
    await dir.create(recursive: true);
    return p.join(dir.path, '${_uuid.v4()}.m4a');
  }

  Future<void> _startRecording() async {
    if (_portion == null) {
      AppSnackbar.error(context, 'اختر النطاق القرآني أولاً قبل التسجيل.');
      return;
    }
    try {
      final path = await _nextDraftFilePath();
      await ref.read(audioRecorderGatewayProvider).start(targetPath: path);
    } catch (e) {
      if (!mounted) return;
      final permanentlyDenied = await ref
          .read(audioRecorderGatewayProvider)
          .isPermissionPermanentlyDenied();
      if (!mounted) return;
      if (permanentlyDenied) {
        final open = await showConfirmDialog(
          context,
          title: 'صلاحية الميكروفون مطلوبة',
          message:
              'تم رفض صلاحية الميكروفون بشكل دائم. يرجى تفعيلها من إعدادات التطبيق للتمكن من التسجيل.',
          confirmLabel: 'فتح الإعدادات',
          cancelLabel: 'إلغاء',
        );
        if (open) await openAppSettings();
        return;
      }
      AppSnackbar.error(context, e);
    }
  }

  Future<void> _stopRecording() async {
    try {
      final result = await ref.read(audioRecorderGatewayProvider).stop();
      if (!mounted) return;
      setState(() {
        _recorded = result;
        _currentDraftId ??= _uuid.v4();
      });
      await ref.read(audioPlayerGatewayProvider).loadFile(result.filePath);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    }
  }

  Future<void> _reRecord() async {
    final ok = await showConfirmDialog(
      context,
      title: 'إعادة التسجيل',
      message: 'سيتم حذف التسجيل الحالي والبدء من جديد. هل تريد المتابعة؟',
      confirmLabel: 'إعادة التسجيل',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(audioPlayerGatewayProvider).stop();
    final existingDraftId = _currentDraftId;
    final ownerId = ref.read(onlineProfileProvider)?.id ??
        ref.read(cloudAuthRepositoryProvider).currentUserId;
    if (existingDraftId != null && ownerId != null) {
      try {
        await ref.read(recitationDraftRepositoryProvider).delete(
              clientSubmissionId: existingDraftId,
              ownerCloudUserId: ownerId,
            );
      } catch (_) {}
    }
    if (_recorded != null) {
      final f = File(_recorded!.filePath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    setState(() {
      _recorded = null;
      _currentDraftId = null;
      _elapsed = Duration.zero;
      _durationWarning = false;
    });
  }

  Future<RecitationDraft?> _persistDraft() async {
    final profile = ref.read(onlineProfileProvider);
    final recorded = _recorded;
    final portion = _portion;
    if (profile == null || recorded == null || portion == null) return null;

    _currentDraftId ??= _uuid.v4();
    final link = ref.read(studentActiveLinkProvider).valueOrNull;
    final now = DateTime.now().toUtc();
    final draft = RecitationDraft(
      clientSubmissionId: _currentDraftId!,
      ownerCloudUserId: profile.id,
      linkId: link?.id,
      assignmentId: widget.args?.assignmentId,
      parentSubmissionId: widget.args?.parentSubmissionId,
      portion: portion,
      studentNotes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      localAudioPath: recorded.filePath,
      audioDurationSec: recorded.durationSec,
      audioSizeBytes: recorded.sizeBytes,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(recitationDraftRepositoryProvider).save(draft);
    return draft;
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('تسجيل التسميع الصوتي')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!_privacyAccepted) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBF3DD),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE6D096)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'إشعار الخصوصية والاحتفاظ بالصوت',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'يُستخدم الميكروفون لتسجيل تلاوتك وإرسالها بشكل خاص إلى معلمك المرتبط فقط. يُحذف التسجيل الصوتي تلقائياً بعد 14 يوماً من التقييم أو 60 يوماً دون تقييم، ويمكنك حفظه محلياً قبل الإرسال.',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _acceptPrivacy,
                      child: const Text('فهمت وأوافق على المتابعة'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (widget.args?.portion != null &&
                (widget.args?.draft == null ||
                    widget.args?.assignmentId != null ||
                    widget.args?.parentSubmissionId != null))
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3EE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'النطاق المحدد: ${widget.args!.portion!.recitationType.arabicLabel} — ${widget.args!.portion!.portionLabelAr}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              QuranPortionPicker(
                initialPortion: _portion,
                onChanged: (p) => setState(() => _portion = p),
              ),
            const SizedBox(height: 16),
            if (_durationWarning)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'تنبيه: تبقّى دقيقة واحدة على الحد الأقصى للتسجيل (15 دقيقة).',
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5),
                ),
              ),
            // Recorder / Preview Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: _recorded == null
                  ? Column(
                      children: [
                        Text(
                          _formatDuration(_elapsed),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: _recorderState == RecorderState.recording
                              ? _amplitude
                              : 0.0,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_recorderState == RecorderState.idle)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(190, 54),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: _privacyAccepted
                                    ? _startRecording
                                    : null,
                                icon: const Icon(Icons.mic),
                                label: const Text('بدء التسجيل'),
                              )
                            else ...[
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(120, 52),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                ),
                                onPressed: () {
                                  final gw = ref
                                      .read(audioRecorderGatewayProvider);
                                  if (_recorderState ==
                                      RecorderState.recording) {
                                    gw.pause();
                                  } else {
                                    gw.resume();
                                  }
                                },
                                child: Text(
                                  _recorderState == RecorderState.recording
                                      ? 'إيقاف مؤقت'
                                      : 'استئناف',
                                ),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(130, 52),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                ),
                                onPressed: _stopRecording,
                                child: const Text('إنهاء التسجيل'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'تم التسجيل (${_recorded!.durationSec} ثانية • ${(_recorded!.sizeBytes / 1024).toStringAsFixed(0)} ك.ب)',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            IconButton(
                              iconSize: 32,
                              tooltip: _playbackState.isPlaying
                                  ? 'إيقاف مؤقت'
                                  : 'تشغيل المعاينة',
                              icon: Icon(
                                _playbackState.isPlaying
                                    ? Icons.pause_circle
                                    : Icons.play_circle,
                                color: AppColors.primary,
                              ),
                              onPressed: () {
                                final player =
                                    ref.read(audioPlayerGatewayProvider);
                                if (_playbackState.isPlaying) {
                                  player.pause();
                                } else {
                                  player.play();
                                }
                              },
                            ),
                            Expanded(
                              child: Slider(
                                value: _playbackState.duration.inMilliseconds > 0
                                    ? _playbackState.position.inMilliseconds
                                        .clamp(
                                          0,
                                          _playbackState.duration.inMilliseconds,
                                        )
                                        .toDouble()
                                    : 0.0,
                                max: _playbackState.duration.inMilliseconds > 0
                                    ? _playbackState.duration.inMilliseconds
                                        .toDouble()
                                    : 1.0,
                                onChanged: (ms) => ref
                                    .read(audioPlayerGatewayProvider)
                                    .seek(Duration(milliseconds: ms.round())),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _notesCtrl,
                          minLines: 2,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            labelText: 'ملاحظات للمعلم (اختياري)',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _reRecord,
                                child: const Text('إعادة التسجيل'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  final draft = await _persistDraft();
                                  if (draft != null && context.mounted) {
                                    AppSnackbar.success(
                                      context,
                                      'تم حفظ المسودة محلياً بنجاح.',
                                    );
                                    context.pop();
                                  }
                                },
                                child: const Text('حفظ كمسودة'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 54),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                          ),
                          onPressed: () async {
                            final draft = await _persistDraft();
                            if (draft != null && context.mounted) {
                              context.push(
                                '/student/submit-summary',
                                extra: draft,
                              );
                            }
                          },
                          child: const Text('مراجعة وإرسال للمعلم'),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
