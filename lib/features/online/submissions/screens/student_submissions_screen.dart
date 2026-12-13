import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_draft.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';

class StudentSubmissionsBundle {
  const StudentSubmissionsBundle({
    this.drafts = const [],
    this.submissions = const [],
  });

  final List<RecitationDraft> drafts;
  final List<RecitationSubmission> submissions;
}

final studentSubmissionsProvider =
    FutureProvider.autoDispose<StudentSubmissionsBundle>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  final profile = ref.watch(onlineProfileProvider);
  final drafts = profile == null
      ? const <RecitationDraft>[]
      : await ref.watch(recitationDraftRepositoryProvider).listForOwner(profile.id);
  final submissions =
      await ref.watch(submissionRepositoryProvider).listStudentSubmissions();
  return StudentSubmissionsBundle(drafts: drafts, submissions: submissions);
});

class StudentSubmissionsScreen extends ConsumerWidget {
  const StudentSubmissionsScreen({super.key});

  Future<void> _withdraw(
    BuildContext context,
    WidgetRef ref,
    RecitationSubmission sub,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'سحب التسميع',
      message: 'سيتم حذف التسجيل الصوتي نهائياً وإلغاء هذا التسميع قبل مراجعته.',
      confirmLabel: 'سحب التسميع',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(submissionRepositoryProvider).withdrawSubmission(sub.id);
      ref.invalidate(studentSubmissionsProvider);
      if (context.mounted) {
        AppSnackbar.success(context, 'تم سحب التسميع وحذف التسجيل بنجاح.');
      }
    } on ConflictError {
      ref.invalidate(studentSubmissionsProvider);
      if (context.mounted) {
        AppSnackbar.error(
          context,
          'بدأ المعلم تقييم هذا التسميع ولا يمكن سحبه.',
        );
      }
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundleAsync = ref.watch(studentSubmissionsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('تسميعاتي')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/student/record'),
        icon: const Icon(Icons.mic),
        label: const Text('تسميع جديد'),
      ),
      body: bundleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (bundle) {
          if (bundle.drafts.isEmpty && bundle.submissions.isEmpty) {
            return const Center(child: Text('لا توجد تسميعات مسجلة بعد.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(studentSubmissionsProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (bundle.drafts.isNotEmpty) ...[
                  const Text(
                    'مسودات محلية بانتظار الإرسال',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final d in bundle.drafts)
                    Card(
                      child: ListTile(
                        title: Text(d.portion.portionLabelAr),
                        subtitle: Text(
                          d.syncStatus == DraftSyncStatus.uploadFailed
                              ? 'فشل الإرسال — اضغط لإعادة المحاولة'
                              : 'مسودة محلية (${d.audioDurationSec} ث)',
                        ),
                        trailing: ElevatedButton(
                          onPressed: () =>
                              context.push('/student/submit-summary', extra: d),
                          child: const Text('إرسال'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'سجل التسميعات المرسلة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final sub in bundle.submissions)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  sub.portion.portionLabelAr,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Chip(label: Text(sub.status.arabicLabel)),
                            ],
                          ),
                          Text(
                            '${sub.portion.recitationType.arabicLabel} • المحاولة ${sub.attemptNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (sub.canWithdraw)
                                OutlinedButton(
                                  onPressed: () => _withdraw(context, ref, sub),
                                  child: const Text('سحب'),
                                ),
                              if (sub.status == SubmissionStatus.evaluated) ...[
                                ElevatedButton(
                                  onPressed: () => context.push(
                                    '/student/submissions/${sub.id}',
                                  ),
                                  child: const Text('عرض التقييم'),
                                ),
                                OutlinedButton(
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
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
