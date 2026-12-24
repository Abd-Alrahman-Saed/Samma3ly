import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:quran_mobile/core/enums/goal_status.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/utils/date_utils.dart';
import 'package:quran_mobile/core/widgets/app_snackbar.dart';
import 'package:quran_mobile/core/widgets/error_banner.dart';
import 'package:quran_mobile/core/widgets/loading_overlay.dart';
import 'package:quran_mobile/data/remote/supabase_client_factory.dart';
import 'package:quran_mobile/domain/entities/goal.dart';
import 'package:quran_mobile/domain/entities/student.dart';
import 'package:quran_mobile/domain/services/juz_quarter_progress_service.dart';
import 'package:quran_mobile/features/goals/providers/goal_provider.dart';
import 'package:quran_mobile/features/goals/screens/goal_form_sheet.dart';
import 'package:quran_mobile/features/memorization/providers/juz_quarter_progress_provider.dart';
import 'package:quran_mobile/features/online/badges/providers/badges_provider.dart';
import 'package:quran_mobile/features/online/badges/widgets/award_badge_bottom_sheet.dart';
import 'package:quran_mobile/features/online/badges/widgets/badge_visuals.dart';
import 'package:quran_mobile/features/online/badges/widgets/edit_memorized_juz_dialog.dart';
import 'package:quran_mobile/features/online/badges/widgets/student_badges_section.dart';
import 'package:quran_mobile/features/online/badges/widgets/student_profile_summary_section.dart';
import 'package:quran_mobile/features/students/providers/student_provider.dart';
import 'package:quran_mobile/providers.dart';

final studentCloudIdProvider =
    FutureProvider.autoDispose.family<String?, int>((ref, localStudentId) async {
  final localRow = await ref.read(studentDaoProvider).getById(localStudentId);
  final cloudId = localRow?.cloudStudentId?.trim();
  return (cloudId != null && cloudId.isNotEmpty) ? cloudId : null;
});

final _cloudStudentPhoneProvider =
    FutureProvider.autoDispose.family<String?, int>((ref, localStudentId) async {
  final client = SupabaseClientFactory.clientOrNull;
  if (client == null || client.auth.currentUser == null) return null;
  try {
    final cloudId = await ref.watch(studentCloudIdProvider(localStudentId).future);
    if (cloudId == null || cloudId.isEmpty) return null;
    final row = await client
        .from('profiles')
        .select('phone')
        .eq('id', cloudId)
        .maybeSingle();
    final phone = (row?['phone'] as String?)?.trim();
    return (phone != null && phone.isNotEmpty) ? phone : null;
  } catch (_) {
    return null;
  }
});

class StudentDetailsScreen extends ConsumerWidget {
  final int studentId;

  const StudentDetailsScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(studentByIdProvider(studentId));
    final surahsAsync = ref.watch(surahListProvider);

    return studentAsync.when(
      loading: () => const Scaffold(body: LoadingOverlay()),
      error: (e, st) => Scaffold(body: ErrorBanner(message: e.toString())),
      data: (student) {
        if (student == null) {
          return const Scaffold(body: Center(child: Text('الطالب غير موجود')));
        }
        final currentSurahName = student.currentSurahId != null
            ? (surahsAsync.valueOrNull ?? const []).where((s) => s.id == student.currentSurahId).firstOrNull?.name
            : null;
        final cloudId =
            ref.watch(studentCloudIdProvider(studentId)).valueOrNull;
        final cloudSummaryAsync = cloudId != null
            ? ref.watch(studentProfileSummaryProvider(cloudId))
            : null;
        final cloudPhone =
            ref.watch(_cloudStudentPhoneProvider(studentId)).valueOrNull;
        final effectiveStudent = (student.phone.trim().isEmpty &&
                cloudPhone != null &&
                cloudPhone.isNotEmpty)
            ? student.copyWith(phone: cloudPhone)
            : student;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      _RoundIconButton(icon: AppIcons.chevronRight, onTap: () => context.pop()),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              effectiveStudent.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (cloudSummaryAsync?.valueOrNull?.isFounder == true)
                              const FounderCrownPill(compact: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _RoundIconButton(icon: AppIcons.edit, onTap: () => context.goNamed('studentEdit', pathParameters: {'id': '$studentId'})),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ProfileCard(student: effectiveStudent, currentSurahName: currentSurahName),
                      if (cloudId != null && cloudSummaryAsync != null)
                        cloudSummaryAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: LinearProgressIndicator(minHeight: 3),
                          ),
                          error: (e, _) => Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      e is AppError
                                          ? e.message
                                          : 'تعذر تحميل ملخص الأونلاين والشارات.',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => ref.invalidate(
                                      studentProfileSummaryProvider(cloudId),
                                    ),
                                    child: const Text('إعادة المحاولة'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          data: (summary) {
                            if (summary == null) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 12),
                                StudentProfileSummarySection(
                                  summary: summary,
                                  isTeacherView: true,
                                  onEditMemorizedJuz: () =>
                                      showEditMemorizedJuzDialog(
                                    context,
                                    ref,
                                    studentId: cloudId,
                                    studentName: effectiveStudent.fullName,
                                    initialJuzCount: summary.memorizedJuzCount,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                StudentBadgesSection(
                                  summary: summary,
                                  isTeacherView: true,
                                  onAwardBadge: () =>
                                      AwardBadgeBottomSheet.show(
                                    context,
                                    studentId: cloudId,
                                    studentName: effectiveStudent.fullName,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      if ((effectiveStudent.phone).trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _PhoneRow(student: effectiveStudent),
                      ],
                      const SizedBox(height: 12),
                      _QuranMemorizationCard(studentId: studentId),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الأهداف',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                GoalFormSheet.show(context, studentId: studentId),
                            icon: const AppIcon(
                              AppIcons.flag,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            label: const Text('هدف جديد'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _StudentGoalsList(studentId: studentId),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.inputBorder)),
          child: AppIcon(icon, size: 15, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final Student student;
  final String? currentSurahName;

  const _ProfileCard({required this.student, required this.currentSurahName});

  @override
  Widget build(BuildContext context) {
    final levelColors = StatusColors.forLevel(student.level);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardBorder)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: Text(
              student.fullName.isNotEmpty ? student.fullName[0] : '؟',
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onPrimary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: levelColors.bg, borderRadius: BorderRadius.circular(999)),
                      child: Text(student.level, style: TextStyle(fontFamily: 'Cairo', fontSize: 10.5, fontWeight: FontWeight.w700, color: levelColors.fg)),
                    ),
                    const SizedBox(width: 8),
                    Text('${student.age} سنة', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 6),
                // القسم ح.7: عدد الأجزاء المكتملة (المُشتقّ آلياً من
                // الجلسات) أُزيل من هنا — بطاقة "المحفوظ من القرآن" أسفل
                // هذه البطاقة مباشرة (القسم ح.2) هي المصدر الوحيد الآن
                // لتقدّم الحفظ، يحدّدها المعلّم يدوياً بالجزء/الربع.
                Text(
                  'السورة الحالية: ${currentSurahName ?? '—'}',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// القسم ح.2 — تتبّع الحفظ اليدوي بالجزء/الربع (المعلّم هو اللي يعلّم كل
/// ربع، لا حساب تلقائي من بيانات الجلسات). الضغط يفتح JuzProgressScreen
/// (قائمة الـ30 جزء) ثم كل جزء أرباعه الثمانية.
class _QuranMemorizationCard extends ConsumerWidget {
  final int studentId;

  const _QuranMemorizationCard({required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completedAsync = ref.watch(juzQuarterProgressProvider(studentId));
    final percentage = completedAsync.valueOrNull != null ? JuzQuarterProgressService.overallPercentage(completedAsync.value!) : 0.0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => context.goNamed('juzProgress', pathParameters: {'id': '$studentId'}),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardBorder)),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                child: const AppIcon(AppIcons.book, size: 17, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('المحفوظ من القرآن', style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: percentage / 100,
                        minHeight: 5,
                        backgroundColor: AppColors.dividerLight,
                        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text('${percentage.toStringAsFixed(0)}%', style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(width: 4),
              const AppIcon(AppIcons.chevronLeft, size: 13, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _PhoneRow extends StatelessWidget {
  final Student student;

  const _PhoneRow({required this.student});

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: student.phone.trim());
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: student.phone.trim()));
    if (context.mounted) AppSnackbar.info(context, 'تم نسخ الرقم');
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _call,
      onLongPress: () => _copy(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.cardBorder)),
        child: Row(
          children: [
            const AppIcon(AppIcons.phone, size: 15, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(student.phone, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
            const Spacer(),
            if ((student.parentName ?? '').trim().isNotEmpty)
              Text('ولي الأمر: ${student.parentName}', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _StudentGoalsList extends ConsumerWidget {
  final int studentId;

  const _StudentGoalsList({required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsByStudentProvider(studentId));
    return goalsAsync.when(
      loading: () => const LoadingOverlay(),
      error: (e, _) => ErrorBanner(message: e.toString()),
      data: (goals) {
        if (goals.isEmpty) {
          return const Text('لا توجد أهداف', style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: AppColors.textSecondary));
        }
        return Column(
          children: goals
              .map((g) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.cardBorder)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(g.title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                const SizedBox(height: 4),
                                Text(
                                  '${AppDateUtils.formatDate(g.startDate)}'
                                  '${g.targetDate != null ? ' → ${AppDateUtils.formatDate(g.targetDate!)}' : ''}',
                                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          _GoalStatusMenu(goal: g, studentId: studentId),
                        ],
                      ),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }
}

class _GoalStatusMenu extends ConsumerStatefulWidget {
  final Goal goal;
  final int studentId;

  const _GoalStatusMenu({required this.goal, required this.studentId});

  @override
  ConsumerState<_GoalStatusMenu> createState() => _GoalStatusMenuState();
}

class _GoalStatusMenuState extends ConsumerState<_GoalStatusMenu> {
  bool _isLoading = false;

  Future<void> _updateStatus(GoalStatus status) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(goalRepositoryProvider).update(widget.goal.copyWith(status: status.arabic));
      ref.invalidate(goalsByStudentProvider(widget.studentId));
      ref.invalidate(goalListProvider);
      ref.invalidate(activeGoalListProvider);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = GoalStatus.fromArabic(widget.goal.status);
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return PopupMenuButton<GoalStatus>(
      onSelected: _updateStatus,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.inputBorder)),
      color: Colors.white,
      elevation: 6,
      itemBuilder: (context) => GoalStatus.values
          .map((s) => PopupMenuItem(
                value: s,
                child: Text(s.arabic, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.textPrimary)),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: status.backgroundColor, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.goal.status, style: TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w700, color: status.color)),
            const SizedBox(width: 3),
            AppIcon(AppIcons.chevronDown, size: 10, color: status.color),
          ],
        ),
      ),
    );
  }
}
