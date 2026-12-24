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
import '../../notifications/providers/notifications_provider.dart';

class StudentSubmissionsScreen extends ConsumerStatefulWidget {
  const StudentSubmissionsScreen({super.key});

  @override
  ConsumerState<StudentSubmissionsScreen> createState() =>
      _StudentSubmissionsScreenState();
}

class _StudentSubmissionsScreenState
    extends ConsumerState<StudentSubmissionsScreen> {
  static const _pageSize = 20;

  List<RecitationDraft> _drafts = const [];
  List<RecitationSubmission> _submissions = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _cloudErrorAr;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _cloudErrorAr = null;
    });
    final profile = ref.read(onlineProfileProvider);
    final drafts = profile == null
        ? const <RecitationDraft>[]
        : await ref
            .read(recitationDraftRepositoryProvider)
            .listForOwner(profile.id);

    List<RecitationSubmission> subs = const [];
    String? cloudErr;
    try {
      subs = await ref
          .read(submissionRepositoryProvider)
          .listStudentSubmissions(offset: 0, limit: _pageSize);
    } catch (e) {
      cloudErr = e is AppError
          ? e.message
          : 'تعذر تحميل التسميعات السحابية. مسوداتك المحلية متاحة أدناه.';
    }

    if (!mounted) return;
    setState(() {
      _drafts = drafts;
      _submissions = subs;
      _hasMore = cloudErr == null && subs.length >= _pageSize;
      _cloudErrorAr = cloudErr;
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(submissionRepositoryProvider)
          .listStudentSubmissions(
            offset: _submissions.length,
            limit: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _submissions = [..._submissions, ...page];
        _hasMore = page.length >= _pageSize;
      });
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر تحميل المزيد من السجل.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _deleteDraft(RecitationDraft draft) async {
    final ok = await showConfirmDialog(
      context,
      title: 'حذف المسودة المحلية',
      message: 'سيتم حذف هذه المسودة وملف التسجيل الصوتي نهائياً من جهازك.',
      confirmLabel: 'حذف',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(recitationDraftRepositoryProvider).delete(
          clientSubmissionId: draft.clientSubmissionId,
          ownerCloudUserId: draft.ownerCloudUserId,
        );
    await _loadInitial();
  }

  Future<void> _withdraw(RecitationSubmission sub) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'سحب التسميع',
      message:
          'سيتم حذف التسجيل الصوتي نهائياً وإلغاء هذا التسميع قبل مراجعته.',
      confirmLabel: 'سحب التسميع',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(submissionRepositoryProvider).withdrawSubmission(sub.id);
      if (mounted) {
        AppSnackbar.success(context, 'تم سحب التسميع وحذف التسجيل بنجاح.');
      }
      await _loadInitial();
    } on ConflictError {
      if (mounted) {
        AppSnackbar.error(
          context,
          'بدأ المعلم تقييم هذا التسميع ولا يمكن سحبه.',
        );
      }
      await _loadInitial();
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(
          context,
          e is AppError ? e.message : 'تعذر سحب التسميع.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(studentSubmissionsRefreshTickProvider, (prev, next) {
      if (prev != null && prev != next && mounted) {
        _loadInitial();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('تسميعاتي')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/student/record');
          if (mounted) _loadInitial();
        },
        icon: const Icon(Icons.mic),
        label: const Text('تسميع جديد'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadInitial,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_cloudErrorAr != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _cloudErrorAr!,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  if (_drafts.isNotEmpty) ...[
                    const Text(
                      'مسودات محلية بانتظار الإرسال',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final d in _drafts)
                      Card(
                        child: ListTile(
                          onTap: () async {
                            await context.push(
                              '/student/record',
                              extra: StudentRecordArgs(
                                draft: d,
                                portion: d.portion,
                                assignmentId: d.assignmentId,
                                parentSubmissionId: d.parentSubmissionId,
                              ),
                            );
                            if (mounted) _loadInitial();
                          },
                          title: Text(d.portion.portionLabelAr),
                          subtitle: Text(
                            d.syncStatus == DraftSyncStatus.uploadFailed
                                ? (d.lastError ??
                                    'فشل الإرسال — اضغط للفتح أو إعادة المحاولة')
                                : 'مسودة محلية (${d.audioDurationSec} ث) — اضغط للفتح والتعديل',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'حذف المسودة',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.error,
                                ),
                                onPressed: () => _deleteDraft(d),
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  await context.push(
                                    '/student/submit-summary',
                                    extra: d,
                                  );
                                  if (mounted) _loadInitial();
                                },
                                child: const Text('إرسال'),
                              ),
                            ],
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
                  if (_submissions.isEmpty && _cloudErrorAr == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text('لا توجد تسميعات مرسلة بعد.'),
                      ),
                    ),
                  for (final sub in _submissions)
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
                                if (sub.isLiveCall) ...[
                                  const Chip(
                                    avatar: Icon(
                                      Icons.phone_in_talk_rounded,
                                      size: 14,
                                      color: AppColors.primary,
                                    ),
                                    label: Text('مكالمة / لايف'),
                                    backgroundColor: Color(0xFFE8F3EE),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Chip(label: Text(sub.status.arabicLabel)),
                                if (sub.publishedOutcome != null) ...[
                                  const SizedBox(width: 6),
                                  Chip(
                                    label: Text(sub.publishedOutcome!),
                                    backgroundColor:
                                        sub.publishedOutcome == 'اجتاز'
                                            ? const Color(0xFFE8F3EE)
                                            : const Color(0xFFFEE2E2),
                                  ),
                                ],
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
                                    onPressed: () => _withdraw(sub),
                                    child: const Text('سحب'),
                                  ),
                                if (sub.status == SubmissionStatus.evaluated)
                                  ElevatedButton(
                                    onPressed: () => context.push(
                                      '/student/submissions/${sub.id}',
                                    ),
                                    child: const Text('عرض التقييم'),
                                  ),
                                if (sub.canRetake)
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_hasMore) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loadingMore ? null : _loadMore,
                      child: _loadingMore
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('تحميل المزيد'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
