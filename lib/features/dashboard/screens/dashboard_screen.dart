import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/utils/quran_utils.dart';
import 'package:quran_mobile/core/widgets/app_logo_mark.dart';
import 'package:quran_mobile/core/widgets/empty_state.dart';
import 'package:quran_mobile/core/widgets/error_banner.dart';
import 'package:quran_mobile/core/widgets/app_update_banner.dart';
import 'package:quran_mobile/core/widgets/home_quote_banner.dart';
import 'package:quran_mobile/core/widgets/kpi_card.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/core/widgets/score_display.dart';
import 'package:quran_mobile/core/widgets/session_card.dart';
import 'package:quran_mobile/core/widgets/skeletons.dart';
import 'package:quran_mobile/domain/entities/dashboard_data.dart';
import 'package:quran_mobile/features/auth/providers/auth_provider.dart';
import 'package:quran_mobile/features/dashboard/providers/dashboard_provider.dart';
import 'package:quran_mobile/features/goals/providers/goal_provider.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/dashboard/teacher_online_dashboard_section.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';
import 'package:quran_mobile/features/schedules/providers/schedule_provider.dart';
import 'package:quran_mobile/features/sessions/providers/session_provider.dart';
import 'package:quran_mobile/features/students/providers/student_provider.dart';
import 'package:quran_mobile/online_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final onlineProfile = ref.watch(onlineProfileProvider);
    final teacherName =
        onlineProfile?.displayName ?? ref.watch(currentUserProvider)?.fullName ?? '';
    final isOnlineTeacher = onlineProfile?.isTeacher == true;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                KpiGridSkeleton(),
                SizedBox(height: 24),
                Expanded(child: ListSkeleton(itemCount: 5)),
              ],
            ),
          ),
          error: (e, st) => ErrorBanner(message: e.toString(), onRetry: () => ref.invalidate(dashboardProvider)),
          data: (data) {
            return RefreshIndicator(
              onRefresh: () {
                if (isOnlineTeacher) {
                  ref.invalidate(teacherDashboardPendingInboxProvider);
                  ref.invalidate(teacherAssignmentsProvider);
                }
                return ref.refresh(dashboardProvider.future);
              },
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _Header(
                    teacherName: teacherName,
                    showNotifications: onlineProfile != null,
                    onOpenNotifications: () => context.push('/online/notifications'),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: AppUpdateBanner(),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: HomeQuoteBanner.teacher(),
                  ),
                  if (isOnlineTeacher)
                    const TeacherOnlineDashboardSection()
                  else ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _LiveCallEvaluationButton(
                        onTap: () =>
                            context.push('/online/teacher/live-evaluation'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _KpiGrid(data: data),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _QuickLinks(),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text('أفضل 5 طلاب', style: TextStyle(fontFamily: 'Cairo', fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ),
                  const SizedBox(height: 10),
                  if (data.topStudents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: EmptyState(
                        icon: Icons.leaderboard_outlined,
                        title: 'لا توجد بيانات كافية بعد',
                        description: 'سجّل جلسات مع تقييم لعرض ترتيب أفضل الطلاب',
                        card: true,
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: data.topStudents.asMap().entries.map((entry) => _TopStudentRow(rank: entry.key + 1, student: entry.value)).toList(),
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text('آخر الجلسات', style: TextStyle(fontFamily: 'Cairo', fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _RecentSessionsList(),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String teacherName;
  final bool showNotifications;
  final VoidCallback? onOpenNotifications;
  const _Header({
    required this.teacherName,
    this.showNotifications = false,
    this.onOpenNotifications,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('مرحباً بك', style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  teacherName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Reem Kufi', fontSize: 21, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          if (showNotifications) ...[
            const ModeSwitcherBar(compact: true),
            const SizedBox(width: 6),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onOpenNotifications,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  alignment: Alignment.center,
                  child: const Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(Icons.notifications_none_rounded, size: 22, color: AppColors.primary),
                      Positioned(
                        top: -5,
                        left: -5,
                        child: UnreadNotificationBadge(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else
            const AppLogoMark(size: 44, radius: 13, iconSize: 22, showBadge: false),
        ],
      ),
    );
  }
}

class _LiveCallEvaluationButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LiveCallEvaluationButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.phone_in_talk_rounded,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تقييم مكالمة / تسميع لايف',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'قيّم تسميع طالب مباشرة أثناء المكالمة مع الملاحظات والدرجات',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.onPrimary.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const AppIcon(
                AppIcons.chevronLeft,
                size: 16,
                color: AppColors.onPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final DashboardData data;
  const _KpiGrid({required this.data});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.5,
      children: [
        KpiCard(icon: AppIcons.people, title: 'الطلاب', value: '${data.totalStudents}'),
        KpiCard(icon: AppIcons.calendarCheck, title: 'جلسات اليوم', value: '${data.todaySessions}'),
        // القسم ح.3: كانت تعدّ جدولات فردية فقط بلا حدّ زمني — الآن تعدّ
        // كل جلسة (فردية + مواعيد الحلقات المتكرّرة) خلال 7 أيام قادمة
        // (DashboardService)، والضغط عليها يفتح نفس القائمة فعلياً
        // (التقويم الأسبوعي، بند 3.6) بدل أن تكون رقماً غير قابل للفتح.
        KpiCard(
          icon: AppIcons.clock,
          title: 'جلسات الأسبوع',
          value: '${data.upcomingSessions}',
          onTap: () => context.goNamed('weeklyCalendar'),
        ),
        KpiCard(icon: AppIcons.checkCircle, title: 'نسبة الحضور', value: '${data.averageAttendance.toStringAsFixed(0)}%'),
      ],
    );
  }
}

class _QuickLinks extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeGoals = ref.watch(activeGoalListProvider).valueOrNull?.length;
    final upcomingSchedules = ref.watch(upcomingScheduleListProvider).valueOrNull?.length;

    // "الحلقات الجماعية" used to be a quick-link here — item 3.7 gave
    // Groups its own bottom-nav tab, so a second Dashboard shortcut to the
    // exact same screen would just be a duplicate path to it now.
    return Column(
      children: [
        _QuickLinkRow(
          icon: AppIcons.calendarCheck,
          iconBg: const Color(0xFFE9F3EF),
          iconColor: AppColors.primary,
          label: 'التقويم الأسبوعي',
          count: null,
          onTap: () => context.goNamed('weeklyCalendar'),
        ),
        const SizedBox(height: 8),
        _QuickLinkRow(
          icon: AppIcons.flag,
          iconBg: const Color(0xFFE9F3EF),
          iconColor: AppColors.primary,
          label: 'الأهداف النشطة',
          count: activeGoals,
          onTap: () => context.goNamed('goalsList'),
        ),
        const SizedBox(height: 8),
        _QuickLinkRow(
          icon: AppIcons.clock,
          iconBg: const Color(0xFFFBF3DD),
          iconColor: AppColors.streakIconFg,
          label: 'الجداول القادمة',
          count: upcomingSchedules,
          onTap: () => context.goNamed('schedulesList'),
        ),
      ],
    );
  }
}

class _QuickLinkRow extends StatelessWidget {
  final String icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final int? count;
  final VoidCallback onTap;

  const _QuickLinkRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: AppIcon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              if (count != null)
                Text('$count', style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              const SizedBox(width: 4),
              const AppIcon(AppIcons.chevronLeft, size: 15, color: AppColors.textDisabled),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopStudentRow extends StatelessWidget {
  final int rank;
  final DashboardTopStudent student;
  const _TopStudentRow({required this.rank, required this.student});

  @override
  Widget build(BuildContext context) {
    final isTop = rank == 1;
    final badgeColors = isTop ? (bg: AppColors.streakBg, fg: AppColors.streakIconFg) : (bg: const Color(0xFFE9F3EF), fg: AppColors.primary);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.goNamed('studentDetails', pathParameters: {'id': '${student.studentId}'}),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Semantics(
                label: 'الترتيب $rank',
                child: ExcludeSemantics(
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: badgeColors.bg, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('$rank', style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w800, color: badgeColors.fg)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(student.studentName, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              ),
              if (isTop) ...[
                const AppIcon(AppIcons.star, size: 14, color: AppColors.accent),
                const SizedBox(width: 6),
              ],
              ScoreDisplay(score: student.averageScore, pill: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentSessionsList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(sessionListProvider);
    final studentsAsync = ref.watch(studentListProvider);
    final surahsAsync = ref.watch(surahListProvider);
    return sessionsAsync.when(
      loading: () => const SizedBox(height: 320, child: ListSkeleton(itemCount: 3)),
      error: (e, _) => ErrorBanner(message: e.toString()),
      data: (sessions) {
        if (sessions.isEmpty) {
          return EmptyState(
            icon: Icons.calendar_today_outlined,
            title: 'لا توجد جلسات بعد',
            description: 'ابدأ بتسجيل أول جلسة لأحد الطلاب',
            card: true,
            ctaLabel: 'إضافة جلسة',
            onCta: () => context.goNamed('sessionCreateStandalone'),
          );
        }
        final studentNames = <int, String>{
          for (final s in studentsAsync.valueOrNull ?? const []) s.id: s.fullName,
        };
        final surahNames = <int, String>{
          for (final s in surahsAsync.valueOrNull ?? const []) s.id: s.name,
        };
        String surahLabel(int surahId) => surahNames[surahId] ?? 'سورة $surahId';
        final recent = sessions.take(5).toList();
        return Column(
          children: recent.map((s) => SessionCard(
            item: SessionCardItem(
              id: s.id,
              studentId: s.studentId!,
              studentName: studentNames[s.studentId] ?? 'طالب رقم ${s.studentId}',
              initials: (studentNames[s.studentId] ?? 'ط').substring(0, 1),
              date: s.date,
              timeDisplay: s.time,
              attendanceStatus: s.attendanceStatus,
              finalScore: s.evaluation?.finalScore ?? 0,
              memorizationInfo: s.memorization != null
                  ? 'حفظ: ${surahLabel(s.memorization!.surahId)} ${QuranUtils.rangeLabel(fromAyah: s.memorization!.fromAyah, toAyah: s.memorization!.toAyah, isFullSurah: s.memorization!.isFullSurah)}'
                  : '',
              recitationOutcome: s.recitationOutcome,
              isOnline: s.source == 'online_recitation',
              revisions: [
                for (final r in s.revisions)
                  SessionRevisionCardInfo(
                    info: '${r.label}: ${surahLabel(r.surahId)} ${QuranUtils.rangeLabel(fromAyah: r.fromAyah, toAyah: r.toAyah, isFullSurah: r.isFullSurah)}',
                    finalScore: r.finalScore,
                  ),
              ],
            ),
            onTap: () => context.goNamed('sessionEdit', pathParameters: {'id': '${s.id}'}),
          )).toList(),
        );
      },
    );
  }
}
