import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/online/quran_portion.dart';
import '../../../domain/entities/online/recitation_assignment.dart';
import '../../../domain/entities/online/recitation_submission.dart';
import '../../../domain/services/online/audio_retention_formatter.dart';
import '../../../online_providers.dart';
import '../assignments/screens/teacher_assignments_screen.dart';
import '../badges/widgets/badge_visuals.dart';
import '../notifications/providers/notifications_provider.dart';
import 'providers/swr_helpers.dart';

class TeacherDashboardPendingInboxNotifier
    extends AutoDisposeAsyncNotifier<List<RecitationSubmission>> {
  @override
  Future<List<RecitationSubmission>> build() async {
    ref.watch(onlineRoleSwitchEpochProvider);
    ref.watch(teacherInboxRefreshTickProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null || !profile.isTeacher) return const [];

    var active = true;
    ref.onDispose(() => active = false);

    final cache = ref.read(homeSnapshotCacheProvider);
    final repo = ref.read(submissionRepositoryProvider);
    return loadWithSwr<List<RecitationSubmission>>(
      readCache: () => cache.loadTeacherInbox(profile.id),
      fetchFresh: () => repo.listTeacherInbox(
        status: SubmissionStatus.submitted,
        offset: 0,
        limit: 5,
      ),
      saveCache: (items) => cache.saveTeacherInbox(profile.id, items),
      onFresh: (items) => state = AsyncValue.data(items),
      onError: (e, st) => state = AsyncValue.error(e, st),
      isActive: () => active,
    );
  }
}

final teacherDashboardPendingInboxProvider = AsyncNotifierProvider.autoDispose<
    TeacherDashboardPendingInboxNotifier, List<RecitationSubmission>>(
  TeacherDashboardPendingInboxNotifier.new,
);

class TeacherOnlineDashboardSection extends ConsumerWidget {
  const TeacherOnlineDashboardSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null || !profile.isTeacher) {
      return const SizedBox.shrink();
    }

    final inboxAsync = ref.watch(teacherDashboardPendingInboxProvider);
    final assignmentsAsync = ref.watch(teacherAssignmentsProvider);

    final pendingList = inboxAsync.valueOrNull ?? const <RecitationSubmission>[];
    final activeAssignments = (assignmentsAsync.valueOrNull ??
            const <RecitationAssignment>[])
        .where((a) => a.status == AssignmentStatus.assigned)
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (profile.isFounder) ...[
            const FounderPrivilegeCard(),
            const SizedBox(height: 12),
          ],
          // Unified Emerald Hero Action Card (Pending Inbox + Live Call)
          Container(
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
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'تسميعات بانتظار التقييم',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pendingList.isNotEmpty
                            ? AppColors.accentSoft
                            : AppColors.onPrimary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        pendingList.isNotEmpty
                            ? '${pendingList.length} جديدة'
                            : 'مكتمل ✓',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: pendingList.isNotEmpty
                              ? AppColors.accentText
                              : AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await context.push('/online/teacher/inbox');
                          ref.invalidate(teacherDashboardPendingInboxProvider);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentSoft,
                          foregroundColor: AppColors.primaryDark,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.inbox_rounded, size: 17),
                        label: const Text(
                          'فتح الصندوق',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.push('/online/teacher/live-evaluation'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onPrimary,
                          side: BorderSide(
                            color: AppColors.onPrimary.withValues(alpha: 0.35),
                          ),
                          backgroundColor:
                              AppColors.onPrimary.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.phone_in_talk_rounded, size: 17),
                        label: const Text(
                          'تقييم لايف',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Secondary compact shortcuts row (Leaderboard + Assignments)
          Row(
            children: [
              Expanded(
                child: _OnlineShortcutChip(
                  icon: Icons.emoji_events_outlined,
                  label: 'لوحة الترتيب',
                  onTap: () => context.push('/online/leaderboard'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OnlineShortcutChip(
                  icon: Icons.assignment_outlined,
                  label: 'المهام',
                  count: activeAssignments.length,
                  onTap: () async {
                    await context.push('/online/teacher/assignments');
                    ref.invalidate(teacherAssignmentsProvider);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Pending Recitations (New Submissions)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'تسميعات جديدة بانتظار التقييم (${pendingList.length})',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await context.push('/online/teacher/inbox');
                  ref.invalidate(teacherDashboardPendingInboxProvider);
                },
                child: const Text('عرض الكل'),
              ),
            ],
          ),
          inboxAsync.when(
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
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'تعذر تحديث التسميعات الأونلاين حالياً.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(teacherDashboardPendingInboxProvider),
                    child: const Text('تحديث'),
                  ),
                ],
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Text(
                    'لا توجد تسميعات جديدة بانتظار التقييم حالياً.',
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
                  for (final sub in items.take(3))
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE8F3EE),
                          child: Icon(
                            sub.isLiveCall
                                ? Icons.phone_in_talk_rounded
                                : Icons.mic,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          '${sub.studentDisplayName ?? "طالب"} — ${sub.portion.portionLabelAr}',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          sub.isLiveCall
                              ? '${sub.portion.recitationType.arabicLabel} • مكالمة / لايف'
                              : '${sub.portion.recitationType.arabicLabel} • ${AudioRetentionFormatter.formatExpiryCountdown(audioStatus: sub.audioStatus, audioExpiresAt: sub.audioExpiresAt)}',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_left,
                          color: AppColors.primary,
                        ),
                        onTap: () async {
                          try {
                            await ref
                                .read(evaluationRepositoryProvider)
                                .startSubmissionReview(sub.id);
                          } catch (_) {}
                          if (!context.mounted) return;
                          await context.push('/online/teacher/submissions/${sub.id}');
                          ref.invalidate(teacherDashboardPendingInboxProvider);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Active Recitation Assignments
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
                onPressed: () async {
                  await context.push('/online/teacher/assignments');
                  ref.invalidate(teacherAssignmentsProvider);
                },
                child: const Text('إدارة المهام'),
              ),
            ],
          ),
          if (activeAssignments.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'لا توجد مهام تسميع نشطة. اضغط "إدارة المهام" لإسناد مهمة جديدة.',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            Column(
              children: [
                for (final a in activeAssignments.take(3))
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFBF3DD),
                        child: Icon(
                          Icons.assignment_turned_in_outlined,
                          color: Color(0xFFB45309),
                          size: 19,
                        ),
                      ),
                      title: Text(
                        a.portion.portionLabelAr,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        a.instructions?.isNotEmpty == true
                            ? a.instructions!
                            : a.portion.recitationType.arabicLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_left,
                        color: AppColors.textMuted,
                      ),
                      onTap: () async {
                        await context.push('/online/teacher/assignments');
                        ref.invalidate(teacherAssignmentsProvider);
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _OnlineShortcutChip extends StatelessWidget {
  const _OnlineShortcutChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: AppColors.primary),
                  if (count != null && count! > 0) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
