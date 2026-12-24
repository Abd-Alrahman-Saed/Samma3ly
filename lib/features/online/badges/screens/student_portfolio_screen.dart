import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../online_providers.dart';
import '../providers/badges_provider.dart';
import '../widgets/badge_visuals.dart';
import '../widgets/edit_memorized_juz_dialog.dart';
import '../widgets/student_badges_section.dart';
import '../widgets/student_profile_summary_section.dart';

/// Dedicated read-only Portfolio screen for the authenticated student
/// (`/student/portfolio`): displays rank, streak progress, overall score,
/// memorized juz count, earned streak & teacher-awarded badges, and upcoming
/// locked milestones, accessible anytime from Student Home, Account, or
/// `badge_earned` notifications.
class StudentPortfolioScreen extends ConsumerWidget {
  const StudentPortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    final summaryAsync = ref.watch(studentProfileSummaryProvider(null));

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('بورتفوليو الإنجازات'),
      ),
      body: SafeArea(
        child: summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorBanner(
            message: e is AppError
                ? e.message
                : 'تعذر تحميل بورتفوليو الإنجازات حالياً.',
            onRetry: () => ref.invalidate(studentProfileSummaryProvider(null)),
          ),
          data: (summary) {
            if (summary == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (profile?.isFounder == true) ...[
                        const FounderPrivilegeCard(),
                        const SizedBox(height: 16),
                      ],
                      const Icon(
                        Icons.workspace_premium_outlined,
                        size: 52,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'لا يوجد بورتفوليو نشط حالياً',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'انضم إلى حلقة معلمك بكود الدعوة لتظهر هنا إنجازاتك وسلسلة المواظبة والشارات.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => context.go('/student/profile'),
                        child: const Text('الذهاب إلى حسابي'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(studentProfileSummaryProvider(null));
                try {
                  await ref.read(studentProfileSummaryProvider(null).future);
                } catch (_) {}
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  // Student identity header
                  Container(
                    key: const Key('student_portfolio_header'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            summary.displayName.isNotEmpty
                                ? summary.displayName[0]
                                : 'ط',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    summary.displayName.isNotEmpty
                                        ? summary.displayName
                                        : 'طالب القرآن',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (summary.isFounder ||
                                      profile?.isFounder == true)
                                    const FounderCrownPill(compact: true),
                                ],
                              ),
                              if (summary.teacherDisplayName.isNotEmpty)
                                Text(
                                  'حلقة ${summary.teacherDisplayName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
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
                  OutlinedButton.icon(
                    key: const Key('portfolio_open_leaderboard_btn'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: () => context.push('/online/leaderboard'),
                    icon: const Icon(
                      Icons.emoji_events_outlined,
                      color: Color(0xFFB45309),
                    ),
                    label: const Text('عرض لوحة ترتيب الحلقة'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
