import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/app_update_service.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_update_banner.dart';
import '../../../../core/widgets/contact_developer_card.dart';
import '../../../../core/widgets/home_quote_banner.dart';
import '../../../../core/widgets/mode_switcher_bar.dart';
import '../../../../core/widgets/student_shell.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_assignment.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/entities/online/student_badge.dart';
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';
import '../../badges/providers/badges_provider.dart';
import '../../badges/widgets/badge_visuals.dart';
import '../../badges/widgets/edit_memorized_juz_dialog.dart';
import '../../badges/widgets/student_badges_section.dart';
import '../../badges/widgets/student_profile_summary_section.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../relationships/providers/relationship_provider.dart';
import '../../relationships/widgets/student_connection_card.dart';
import '../widgets/cloud_account_settings_section.dart';

final studentHomeRecentSubmissionsProvider =
    FutureProvider.autoDispose<List<RecitationSubmission>>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  ref.watch(studentSubmissionsRefreshTickProvider);
  final profile = ref.watch(onlineProfileProvider);
  if (profile == null || !profile.isStudent) return const [];
  return ref
      .watch(submissionRepositoryProvider)
      .listStudentSubmissions(offset: 0, limit: 5);
});

class StudentHomePlaceholderScreen extends ConsumerWidget {
  const StudentHomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    final link = ref.watch(studentActiveLinkProvider).valueOrNull;
    final hasActiveTeacher = link != null && link.isActive;
    final summaryAsync = hasActiveTeacher
        ? ref.watch(studentProfileSummaryProvider(null))
        : null;
    final assignmentsAsync = ref.watch(studentAssignmentsProvider);
    final recentSubsAsync = ref.watch(studentHomeRecentSubmissionsProvider);

    final activeAssignments =
        (assignmentsAsync.valueOrNull ?? const <RecitationAssignment>[])
            .where((a) => a.status == AssignmentStatus.assigned)
            .toList();

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(studentActiveLinkProvider);
            ref.invalidate(studentProfileSummaryProvider(null));
            ref.invalidate(studentAssignmentsProvider);
            ref.invalidate(studentHomeRecentSubmissionsProvider);
            try {
              await ref.read(studentProfileSummaryProvider(null).future);
            } catch (_) {}
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              // Clean compact header (no bulky mode banner eating top space)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مرحباً ${profile?.displayName ?? "يا طالب القرآن"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (profile?.isFounder == true) ...[
                          const SizedBox(height: 4),
                          const FounderCrownPill(compact: true),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const ModeSwitcherBar(compact: true),
                  const SizedBox(width: 6),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => context.push('/online/notifications'),
                      borderRadius: BorderRadius.circular(12),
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
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 22,
                              color: StudentShell.studentAccent,
                            ),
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
                ],
              ),
              const SizedBox(height: 12),
              const AppUpdateBanner(),
              // Unified Emerald & Gold Hero Card (Streak + Rank + Primary Record CTA)
              if (hasActiveTeacher) ...[
                _StudentHeroCard(
                  summary: summaryAsync?.valueOrNull,
                  onRecord: () async {
                    await context.push('/student/record');
                    ref.invalidate(studentHomeRecentSubmissionsProvider);
                  },
                  onOpenPortfolio: () => context.push('/student/portfolio'),
                ),
                const SizedBox(height: 12),
                // Compact Quick Access Row (full non-truncated Arabic labels)
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => context.push('/online/leaderboard'),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.emoji_events_outlined,
                                  color: AppColors.accentText,
                                  size: 19,
                                ),
                                SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    'ترتيب الحلقة',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          key: const Key('student_home_portfolio_btn'),
                          onTap: () => context.push('/student/portfolio'),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.military_tech_outlined,
                                  color: AppColors.primary,
                                  size: 19,
                                ),
                                SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    'إنجازاتي وشاراتي',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const HomeQuoteBanner.student(),
                const SizedBox(height: 12),
                const StudentConnectionCard(showTerminateAction: false),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'مهام التسميع المطلوبة (${activeAssignments.length})',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/student/assignments'),
                      child: const Text('عرض الكل'),
                    ),
                  ],
                ),
                if (activeAssignments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Text(
                      'لا توجد مهام تسميع مطلوبة حالياً. يمكنك تسجيل تسميع حر في أي وقت.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  for (final a in activeAssignments.take(3))
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.accentSoft,
                          child: Icon(
                            Icons.assignment_turned_in_outlined,
                            color: AppColors.accentText,
                            size: 19,
                          ),
                        ),
                        title: Text(
                          a.portion.portionLabelAr,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          a.instructions?.isNotEmpty == true
                              ? a.instructions!
                              : a.portion.recitationType.arabicLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(
                          Icons.mic,
                          color: AppColors.primary,
                        ),
                        onTap: () async {
                          await context.push(
                            '/student/record',
                            extra: StudentRecordArgs(
                              portion: a.portion,
                              assignmentId: a.id,
                            ),
                          );
                          ref.invalidate(studentAssignmentsProvider);
                          ref.invalidate(studentHomeRecentSubmissionsProvider);
                        },
                      ),
                    ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'آخر التسميعات',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/student/submissions'),
                      child: const Text('عرض الكل'),
                    ),
                  ],
                ),
                recentSubsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                  error: (_, __) => Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Text(
                      'تعذر تحميل آخر التسميعات حالياً.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  data: (subs) {
                    if (subs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: const Text(
                          'لم ترسل أي تسميعات بعد. ابدأ بأول تسميع من الزر أعلاه.',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final sub in subs.take(4))
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(
                                sub.portion.portionLabelAr,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                sub.publishedOutcome != null
                                    ? '${sub.status.arabicLabel} • ${sub.publishedOutcome}'
                                    : sub.status.arabicLabel,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: sub.publishedOutcome == 'اجتاز'
                                      ? AppColors.primary
                                      : sub.publishedOutcome == 'يُعاد'
                                          ? AppColors.error
                                          : AppColors.textSecondary,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_left,
                                color: AppColors.textMuted,
                              ),
                              onTap: () =>
                                  context.push('/student/submissions/${sub.id}'),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ] else ...[
                const HomeQuoteBanner.student(),
                const SizedBox(height: 12),
                const StudentConnectionCard(showTerminateAction: false),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StudentProfileScreen extends ConsumerWidget {
  const StudentProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    final link = ref.watch(studentActiveLinkProvider).valueOrNull;
    final hasActiveTeacher = link != null && link.isActive;
    final summaryAsync = hasActiveTeacher
        ? ref.watch(studentProfileSummaryProvider(null))
        : null;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(studentActiveLinkProvider);
            ref.invalidate(studentProfileSummaryProvider(null));
            try {
              await ref.read(studentProfileSummaryProvider(null).future);
            } catch (_) {}
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('حسابي', style: Theme.of(context).textTheme.headlineSmall),
                  if (profile?.isFounder == true) const FounderCrownPill(),
                ],
              ),
              const SizedBox(height: 12),
              const ModeSwitcherBar(),
              const SizedBox(height: 12),
              if (profile?.isFounder == true && !hasActiveTeacher) ...[
                const FounderPrivilegeCard(),
                const SizedBox(height: 12),
              ],
              if (hasActiveTeacher) ...[
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const Key('profile_open_portfolio_btn'),
                    onTap: () => context.push('/student/portfolio'),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.military_tech_rounded,
                            color: Color(0xFF7C3AED),
                            size: 22,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'فتح بورتفوليو الإنجازات والشارات',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_left,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (hasActiveTeacher && summaryAsync != null)
                summaryAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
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
                                  : 'تعذر تحميل ملخص الإنجازات والشارات.',
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref
                                .invalidate(studentProfileSummaryProvider(null)),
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
                        StudentProfileSummarySection(
                          summary: summary,
                          isTeacherView: false,
                          onEditMemorizedJuz: () => showEditMemorizedJuzDialog(
                            context,
                            ref,
                            studentId: summary.studentId,
                            studentName: summary.displayName.isNotEmpty
                                ? summary.displayName
                                : 'طالب القرآن',
                            initialJuzCount: summary.memorizedJuzCount,
                          ),
                        ),
                        const SizedBox(height: 12),
                        StudentBadgesSection(
                          summary: summary,
                          isTeacherView: false,
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  },
                ),
              const _EditableStudentProfileCard(),
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: const Key('profile_open_notification_settings_btn'),
                  onTap: () => context.push('/online/notification-settings'),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'إعدادات الإشعارات والتذكيرات',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'مواعيد الحفظ والمراجعة وحماية الستريك',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_left,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const StudentConnectionCard(),
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: const Key('profile_open_user_guide_btn'),
                  onTap: () => context.pushNamed(
                    'onboarding',
                    queryParameters: {'next': 'studentHome'},
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'دليل الاستخدام',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'شرح التسميع والشارات وترتيب الحلقة والإشعارات',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_left,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: const Key('profile_check_update_btn'),
                  onTap: () => runManualUpdateCheck(context, ref),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.system_update_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'التحقق من وجود تحديثات',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'الإصدار الحالي: v${AppVersion.current}',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_left,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const ContactDeveloperCard(),
              const SizedBox(height: 12),
              const CloudAccountSettingsSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentHeroCard extends StatelessWidget {
  const _StudentHeroCard({
    required this.summary,
    required this.onRecord,
    required this.onOpenPortfolio,
  });

  final StudentProfileSummary? summary;
  final VoidCallback onRecord;
  final VoidCallback onOpenPortfolio;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final next = s?.nextStreakMilestone;
    final progress = (s != null && next != null && next.streakThreshold > 0)
        ? (s.streakDays / next.streakThreshold).clamp(0.0, 1.0)
        : (s != null ? 1.0 : 0.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F1B5E4A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s != null) ...[
            InkWell(
              key: const Key('student_home_streak_banner'),
              onTap: onOpenPortfolio,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.streakDays > 0
                              ? 'سلسلة المواظبة: ${s.streakDays} يوم'
                              : 'ابدأ سلسلة مواظبتك اليوم!',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                      if (s.totalPeers > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '#${s.rank} في الحلقة',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (next != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor:
                            AppColors.onPrimary.withValues(alpha: 0.18),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.accent),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      next.daysRemaining > 0
                          ? 'متبقي ${next.daysRemaining} يوم للوصول إلى شارة "${next.titleAr}"'
                          : 'أوشكت على فتح شارة "${next.titleAr}"!',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentSoft,
              foregroundColor: AppColors.primaryDark,
              elevation: 0,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onRecord,
            icon: const Icon(Icons.mic_rounded, size: 20),
            label: const Text(
              'تسجيل تسميع جديد',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableStudentProfileCard extends ConsumerStatefulWidget {
  const _EditableStudentProfileCard();

  @override
  ConsumerState<_EditableStudentProfileCard> createState() =>
      _EditableStudentProfileCardState();
}

class _EditableStudentProfileCardState
    extends ConsumerState<_EditableStudentProfileCard> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _seeded = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppSnackbar.error(context, 'يرجى إدخال الاسم.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(onlineAuthProvider.notifier).updateProfileDetails(
            displayName: name,
            phone: _phoneCtrl.text.trim(),
          );
      if (mounted) {
        AppSnackbar.success(context, 'تم تحديث بيانات الملف الشخصي بنجاح.');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null) return const SizedBox.shrink();
    if (!_seeded) {
      _seeded = true;
      _nameCtrl.text = profile.displayName;
      _phoneCtrl.text = profile.phone ?? '';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ملفي الشخصي',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'الاسم',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'رقم الهاتف (اختياري)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : const Text('حفظ بيانات الملف الشخصي'),
          ),
        ],
      ),
    );
  }
}

class OnlineSectionPlaceholderScreen extends StatelessWidget {
  const OnlineSectionPlaceholderScreen({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
