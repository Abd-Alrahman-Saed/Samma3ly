import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_draft.dart';
import '../../../../domain/services/online/submission_upload_orchestrator.dart';
import '../../../../online_providers.dart';
import '../../relationships/providers/relationship_provider.dart';

class SubmissionSummaryScreen extends ConsumerStatefulWidget {
  const SubmissionSummaryScreen({super.key, required this.draft});

  final RecitationDraft draft;

  @override
  ConsumerState<SubmissionSummaryScreen> createState() =>
      _SubmissionSummaryScreenState();
}

class _SubmissionSummaryScreenState
    extends ConsumerState<SubmissionSummaryScreen> {
  bool _uploading = false;
  double _progress = 0.0;
  String? _error;
  UploadCancelToken? _cancelToken;

  Future<void> _submit() async {
    if (_uploading) return;
    final link = await ref.read(studentActiveLinkProvider.future);
    if (!mounted) return;
    if (link == null || !link.isActive) {
      AppSnackbar.error(context, 'لا يوجد ارتباط نشط بمعلم حالياً.');
      return;
    }

    final token = UploadCancelToken();
    setState(() {
      _uploading = true;
      _progress = 0.0;
      _error = null;
      _cancelToken = token;
    });

    try {
      await ref.read(submissionUploadOrchestratorProvider).submitDraft(
            draft: widget.draft,
            teacherId: link.teacherId,
            linkId: link.id,
            cancelToken: token,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'تم إرسال التسميع للمعلم بنجاح.');
      context.go('/student/submissions');
    } on UploadCancelledException {
      if (mounted) {
        setState(() {
          _uploading = false;
          _progress = 0.0;
        });
        AppSnackbar.success(
          context,
          'تم إلغاء الرفع وحفظ التسجيل كمسودة محلية.',
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e is AppError
            ? e.message
            : 'تعذر إرسال التسميع. تحقق من الاتصال وحاول مجدداً.';
        setState(() {
          _uploading = false;
          _error = msg;
        });
        AppSnackbar.error(context, msg);
      }
    } finally {
      _cancelToken = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final link = ref.watch(studentActiveLinkProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('ملخص الإرسال')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المعلم: ${link?.teacherDisplayName ?? "—"}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'النطاق: ${draft.portion.recitationType.arabicLabel} — ${draft.portion.portionLabelAr}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'المدة: ${draft.audioDurationSec} ثانية • الحجم: ${(draft.audioSizeBytes / 1024).toStringAsFixed(0)} ك.ب',
                    ),
                    if (draft.studentNotes != null &&
                        draft.studentNotes!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('ملاحظاتك: ${draft.studentNotes}'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_uploading) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(
                'جاري رفع التسجيل... ${(_progress * 100).round()}%',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _cancelToken?.cancel(),
                child: const Text('إلغاء الرفع'),
              ),
            ] else ...[
              if (_error != null) ...[
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                ),
                onPressed: _submit,
                child: Text(_error != null ? 'إعادة المحاولة' : 'إرسال التسميع الآن'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
