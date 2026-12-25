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
  SubmissionStatus? _statusFilter;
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
                  // Clean single-row filter pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _SubmissionFilterPill(
                          label: 'الكل (${_submissions.length})',
                          selected: _statusFilter == null,
                          onTap: () => setState(() => _statusFilter = null),
                        ),
                        const SizedBox(width: 8),
                        _SubmissionFilterPill(
                          label: 'بانتظار التقييم',
                          selected: _statusFilter == SubmissionStatus.submitted,
                          onTap: () => setState(
                            () => _statusFilter = SubmissionStatus.submitted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _SubmissionFilterPill(
                          label: 'تم التقييم',
                          selected: _statusFilter == SubmissionStatus.evaluated,
                          onTap: () => setState(
                            () => _statusFilter = SubmissionStatus.evaluated,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Builder(
                    builder: (context) {
                      final filteredSubmissions = _submissions.where((s) {
                        if (_statusFilter == null) return true;
                        if (_statusFilter == SubmissionStatus.submitted) {
                          return s.status == SubmissionStatus.submitted ||
                              s.status == SubmissionStatus.inReview;
                        }
                        return s.status == _statusFilter;
                      }).toList();

                      if (filteredSubmissions.isEmpty &&
                          _cloudErrorAr == null) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              _submissions.isEmpty
                                  ? 'لا توجد تسميعات مرسلة بعد.'
                                  : 'لا توجد تسميعات في هذا القسم.',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final sub in filteredSubmissions)
                            Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: sub.status == SubmissionStatus.evaluated
                            ? () =>
                                context.push('/student/submissions/${sub.id}')
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sub.portion.portionLabelAr,
                                          style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          sub.isLiveCall
                                              ? '${sub.portion.recitationType.arabicLabel} • مكالمة / لايف'
                                              : '${sub.portion.recitationType.arabicLabel} • المحاولة ${sub.attemptNumber}',
                                          style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: sub.status ==
                                                  SubmissionStatus.evaluated
                                              ? (sub.publishedOutcome == 'اجتاز'
                                                  ? AppColors.primarySoft
                                                  : const Color(0xFFFBEAE7))
                                              : AppColors.accentSoft,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              sub.publishedOutcome ??
                                                  sub.status.arabicLabel,
                                              style: TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: sub.status ==
                                                        SubmissionStatus
                                                            .evaluated
                                                    ? (sub.publishedOutcome ==
                                                            'اجتاز'
                                                        ? AppColors.primary
                                                        : AppColors.error)
                                                    : AppColors.accentText,
                                              ),
                                            ),
                                            if (sub.publishedOutcome ==
                                                'اجتاز') ...[
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.check_rounded,
                                                size: 13,
                                                color: AppColors.primary,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (sub.status ==
                                          SubmissionStatus.evaluated) ...[
                                        const SizedBox(height: 4),
                                        const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'عرض التقييم',
                                              style: TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_left_rounded,
                                              size: 16,
                                              color: AppColors.primary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              if (sub.canWithdraw || sub.canRetake) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    if (sub.canWithdraw)
                                      TextButton.icon(
                                        onPressed: () => _withdraw(sub),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        icon: const Icon(
                                          Icons.undo_rounded,
                                          size: 15,
                                        ),
                                        label: const Text(
                                          'سحب',
                                          style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    if (sub.canRetake)
                                      OutlinedButton.icon(
                                        onPressed: () => context.push(
                                          '/student/record',
                                          extra: StudentRecordArgs(
                                            portion: sub.portion,
                                            assignmentId: sub.assignmentId,
                                            parentSubmissionId: sub.id,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.primary,
                                          side: const BorderSide(
                                            color: AppColors.primary,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                        ),
                                        icon: const Icon(
                                          Icons.replay_rounded,
                                          size: 15,
                                        ),
                                        label: const Text(
                                          'إعادة التسميع',
                                          style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                        ],
                      );
                    },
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

class _SubmissionFilterPill extends StatelessWidget {
  const _SubmissionFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.inputBorder,
              ),
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color:
                      selected ? AppColors.onPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
