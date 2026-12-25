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
import '../../../../domain/services/online/quran_portion_resolver.dart';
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
  static const _resolver = QuranPortionResolver();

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
    _portion = initialDraft?.portion ??
        widget.args?.portion ??
        _resolver.resolveSurahAyah(
          recitationType: RecitationType.newMemorization,
          surahId: 1,
          fromAyah: 1,
          toAyah: 7,
        );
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

  Future<void> _openPortionSheet() async {
    QuranPortion? pending = _portion;
    final picked = await showModalBottomSheet<QuranPortion>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.dividerLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'تحديد مقطع التسميع',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                QuranPortionPicker(
                  initialPortion: pending,
                  onChanged: (p) => setSheetState(() => pending = p),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed:
                      pending == null ? null : () => Navigator.pop(ctx, pending),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('اعتماد المقطع'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _portion = picked);
    }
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
              _PortionSummaryCard(
                portion: widget.args!.portion!,
                canEdit: false,
              )
            else if (_portion != null)
              _PortionSummaryCard(
                portion: _portion!,
                canEdit: true,
                onEdit: _openPortionSheet,
              ),
            const SizedBox(height: 16),
            if (_durationWarning)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accentBorder),
                ),
                child: const Text(
                  'تنبيه: تبقّى دقيقة واحدة على الحد الأقصى للتسجيل (15 دقيقة).',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    color: AppColors.accentText,
                  ),
                ),
              ),
            // Studio Recorder / Preview Canvas
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: _recorded == null
                  ? Column(
                      children: [
                        // Status pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _recorderState == RecorderState.recording
                                ? AppColors.primarySoft
                                : AppColors.appBackground,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _recorderState == RecorderState.recording
                                      ? AppColors.primary
                                      : (_recorderState == RecorderState.paused
                                          ? AppColors.accent
                                          : AppColors.textMuted),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                _recorderState == RecorderState.recording
                                    ? 'جاري التسجيل...'
                                    : (_recorderState == RecorderState.paused
                                        ? 'متوقف مؤقتاً'
                                        : 'جاهز للتسجيل'),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _formatDuration(_elapsed),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: AppColors.primary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _StudioWaveform(
                          amplitude: _recorderState == RecorderState.recording
                              ? _amplitude
                              : 0.0,
                          active: _recorderState == RecorderState.recording,
                        ),
                        const SizedBox(height: 24),
                        if (_recorderState == RecorderState.idle) ...[
                          // Tactile circular emerald mic button with ripple rings
                          Semantics(
                            button: true,
                            enabled: _privacyAccepted,
                            label: 'بدء التسجيل',
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _privacyAccepted ? _startRecording : null,
                                child: Opacity(
                                  opacity: _privacyAccepted ? 1.0 : 0.45,
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primarySoft,
                                      border: Border.all(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.18),
                                        width: 6,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primary,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.mic_rounded,
                                        size: 32,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: _privacyAccepted ? _startRecording : null,
                            child: const Text(
                              'بدء التسجيل',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ] else ...[
                          // Active recording circular pause/resume trigger
                          Semantics(
                            button: true,
                            label: _recorderState == RecorderState.recording
                                ? 'إيقاف مؤقت'
                                : 'استئناف التسجيل',
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  final gw =
                                      ref.read(audioRecorderGatewayProvider);
                                  if (_recorderState ==
                                      RecorderState.recording) {
                                    gw.pause();
                                  } else {
                                    gw.resume();
                                  }
                                },
                                child: Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primarySoft,
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.25),
                                      width: 6,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primary,
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      _recorderState == RecorderState.recording
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 34,
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(120, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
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
                                  minimumSize: const Size(130, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: _stopRecording,
                                child: const Text('إنهاء التسجيل'),
                              ),
                            ],
                          ),
                        ],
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

class _PortionSummaryCard extends StatelessWidget {
  const _PortionSummaryCard({
    required this.portion,
    required this.canEdit,
    this.onEdit,
  });

  final QuranPortion portion;
  final bool canEdit;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final isNewMem = portion.recitationType == RecitationType.newMemorization;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: isNewMem ? AppColors.primarySoft : AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  portion.recitationType.arabicLabel,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isNewMem ? AppColors.primary : AppColors.accentText,
                  ),
                ),
              ),
              const Spacer(),
              if (canEdit && onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text(
                    'تغيير المقطع',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            portion.portionLabelAr,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioWaveform extends StatelessWidget {
  const _StudioWaveform({
    required this.amplitude,
    required this.active,
  });

  final double amplitude;
  final bool active;

  static const _baseWeights = <double>[
    0.25, 0.45, 0.35, 0.7, 0.55, 0.9, 0.65, 0.4, 0.8, 1.0,
    0.85, 0.5, 0.75, 0.95, 0.6, 0.45, 0.7, 0.35, 0.5, 0.28,
  ];

  @override
  Widget build(BuildContext context) {
    final level = active ? amplitude.clamp(0.18, 1.0) : 0.22;
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < _baseWeights.length; i++) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 4,
              height: (8 + 42 * _baseWeights[i] * level).clamp(8.0, 50.0),
              decoration: BoxDecoration(
                color: (i >= 8 && i <= 11)
                    ? (active
                        ? AppColors.accent
                        : AppColors.accent.withValues(alpha: 0.45))
                    : (active
                        ? AppColors.primary
                        : AppColors.primary.withValues(alpha: 0.25)),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            if (i < _baseWeights.length - 1) const SizedBox(width: 5),
          ],
        ],
      ),
    );
  }
}
