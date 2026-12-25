import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/widgets/app_logo_mark.dart';
import 'package:quran_mobile/core/widgets/app_update_banner.dart';
import 'package:quran_mobile/core/widgets/home_quote_banner.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/features/auth/providers/auth_provider.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/dashboard/teacher_online_dashboard_section.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onlineProfile = ref.watch(onlineProfileProvider);
    final teacherName =
        onlineProfile?.displayName ?? ref.watch(currentUserProvider)?.fullName ?? '';
    final isOnlineTeacher = onlineProfile?.isTeacher == true;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (isOnlineTeacher) {
              ref.invalidate(teacherDashboardPendingInboxProvider);
              ref.invalidate(teacherAssignmentsProvider);
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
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
            ],
          ),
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
                const Text(
                  'مرحباً بك',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  teacherName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Reem Kufi',
                    fontSize: 21,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (showNotifications) ...[
            const ModeSwitcherBar(compact: true),
            const SizedBox(width: 6),
            Tooltip(
              message: 'الإشعارات السحابية',
              child: Semantics(
                button: true,
                label: 'الإشعارات السحابية',
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onOpenNotifications,
                    child: Container(
                      width: 44,
                      height: 44,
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
                            color: AppColors.primary,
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
              ),
            ),
          ] else
            const AppLogoMark(
              size: 44,
              radius: 13,
              iconSize: 22,
              showBadge: false,
            ),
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
