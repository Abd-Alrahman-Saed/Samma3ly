import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/online_status_banner.dart';
import '../../../../domain/entities/online/online_notification.dart';
import '../notification_deep_link.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  /// Formats [dt] into a concise Arabic relative timestamp relative to [now].
  static String formatRelativeTimestamp(DateTime dt, {DateTime? now}) {
    final local = dt.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final diff = ref.difference(local);

    if (diff.isNegative || diff.inDays >= 7) {
      final y = local.year.toString().padLeft(4, '0');
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$y-$m-$d  $hh:$mm';
    }
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes == 1) return 'منذ دقيقة';
    if (diff.inMinutes == 2) return 'منذ دقيقتين';
    if (diff.inMinutes <= 10) return 'منذ ${diff.inMinutes} دقائق';
    if (diff.inHours < 1) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours == 1) return 'منذ ساعة';
    if (diff.inHours == 2) return 'منذ ساعتين';
    if (diff.inHours <= 10) return 'منذ ${diff.inHours} ساعات';
    if (diff.inDays < 1) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays == 2) return 'منذ يومين';
    return 'منذ ${diff.inDays} أيام';
  }

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(
      () => ref.read(notificationsProvider.notifier).refresh(),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(notificationsProvider.notifier).loadMore();
    }
  }

  Future<void> _handleTap(OnlineNotification notification) async {
    if (!notification.isRead) {
      await ref.read(notificationsProvider.notifier).markAsRead(notification.id);
    }
    if (!mounted) return;
    final route = NotificationDeepLink.routeForNotification(notification);
    if (route != '/online/notifications') {
      context.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('الإشعارات السحابية'),
        actions: [
          IconButton(
            tooltip: 'إعدادات الإشعارات الذكية',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.push('/online/notification-settings'),
          ),
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () async {
                final ok = await ref
                    .read(notificationsProvider.notifier)
                    .markAllAsRead();
                if (!ok && context.mounted) {
                  AppSnackbar.error(
                    context,
                    'تعذر تحديث حالة الإشعارات حالياً. تحقق من الاتصال وحاول مجدداً.',
                  );
                }
              },
              child: const Text('تحديد الكل كمقروء'),
            ),
        ],
      ),
      body: Column(
        children: [
          const OnlineStatusBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(notificationsProvider.notifier).refresh(),
              child: _buildBody(context, state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, NotificationsState state) {
    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.items.isEmpty) {
      final msg = state.error is AppError
          ? (state.error as AppError).message
          : 'تعذر تحميل الإشعارات حالياً. تحقق من اتصالك بالإنترنت وحاول مجدداً.';
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          const Icon(
            Icons.notifications_off_outlined,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: () =>
                  ref.read(notificationsProvider.notifier).refresh(),
              child: const Text('إعادة المحاولة'),
            ),
          ),
        ],
      );
    }

    if (state.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 64),
          Icon(
            Icons.notifications_none_outlined,
            size: 48,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 12),
          Text(
            'لا توجد إشعارات سحابية حتى الآن.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: state.items.length + (state.loadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final item = state.items[index];
        return _NotificationCard(
          notification: item,
          onTap: () => _handleTap(item),
        );
      },
    );
  }
}

class _NotificationVisualStyle {
  const _NotificationVisualStyle({
    required this.icon,
    required this.accentColor,
    required this.categoryLabelAr,
  });

  final IconData icon;
  final Color accentColor;
  final String categoryLabelAr;

  static _NotificationVisualStyle forType(NotificationEventType type) {
    return switch (type) {
      NotificationEventType.submissionReceived => const _NotificationVisualStyle(
          icon: Icons.mic_rounded,
          accentColor: AppColors.primary,
          categoryLabelAr: 'تسميع جديد',
        ),
      NotificationEventType.evaluationPublished => const _NotificationVisualStyle(
          icon: Icons.verified_rounded,
          accentColor: Color(0xFF15803D),
          categoryLabelAr: 'تقييم منشور',
        ),
      NotificationEventType.evaluationEdited => const _NotificationVisualStyle(
          icon: Icons.edit_note_rounded,
          accentColor: Color(0xFF1D4ED8),
          categoryLabelAr: 'تعديل تقييم',
        ),
      NotificationEventType.retakeRequested => const _NotificationVisualStyle(
          icon: Icons.replay_rounded,
          accentColor: Color(0xFFD97706),
          categoryLabelAr: 'إعادة تسميع',
        ),
      NotificationEventType.assignmentCreated => const _NotificationVisualStyle(
          icon: Icons.assignment_outlined,
          accentColor: Color(0xFF0F766E),
          categoryLabelAr: 'مهمة جديدة',
        ),
      NotificationEventType.badgeEarned => const _NotificationVisualStyle(
          icon: Icons.emoji_events_rounded,
          accentColor: Color(0xFFB45309),
          categoryLabelAr: 'شارة جديدة',
        ),
      NotificationEventType.connectionRequested => const _NotificationVisualStyle(
          icon: Icons.person_add_alt_1_rounded,
          accentColor: AppColors.primary,
          categoryLabelAr: 'طلب انضمام',
        ),
      NotificationEventType.connectionApproved => const _NotificationVisualStyle(
          icon: Icons.how_to_reg_rounded,
          accentColor: Color(0xFF15803D),
          categoryLabelAr: 'قبول الانضمام',
        ),
      NotificationEventType.connectionRejected => const _NotificationVisualStyle(
          icon: Icons.person_off_outlined,
          accentColor: AppColors.error,
          categoryLabelAr: 'رفض الانضمام',
        ),
      NotificationEventType.relationshipEnded => const _NotificationVisualStyle(
          icon: Icons.link_off_rounded,
          accentColor: AppColors.textSecondary,
          categoryLabelAr: 'انتهاء الارتباط',
        ),
      NotificationEventType.pendingReviewReminder =>
        const _NotificationVisualStyle(
          icon: Icons.schedule_rounded,
          accentColor: Color(0xFFD97706),
          categoryLabelAr: 'تذكير بالمراجعة',
        ),
      NotificationEventType.audioExpiryWarning => const _NotificationVisualStyle(
          icon: Icons.timer_off_outlined,
          accentColor: AppColors.error,
          categoryLabelAr: 'تنبيه الصلاحية',
        ),
      NotificationEventType.storageQuotaWarning =>
        const _NotificationVisualStyle(
          icon: Icons.cloud_outlined,
          accentColor: AppColors.error,
          categoryLabelAr: 'سعة التخزين',
        ),
      NotificationEventType.memorizationReminder =>
        const _NotificationVisualStyle(
          icon: Icons.menu_book_rounded,
          accentColor: AppColors.primary,
          categoryLabelAr: 'تذكير الحفظ',
        ),
      NotificationEventType.revisionReminder =>
        const _NotificationVisualStyle(
          icon: Icons.auto_stories_rounded,
          accentColor: Color(0xFF0F766E),
          categoryLabelAr: 'تذكير المراجعة',
        ),
      NotificationEventType.streakWarning => const _NotificationVisualStyle(
          icon: Icons.local_fire_department_rounded,
          accentColor: Color(0xFFEA580C),
          categoryLabelAr: 'حماية الستريك',
        ),
      NotificationEventType.teacherEvaluationReminder =>
        const _NotificationVisualStyle(
          icon: Icons.fact_check_outlined,
          accentColor: Color(0xFF1D4ED8),
          categoryLabelAr: 'تذكير التقييم',
        ),
      NotificationEventType.teacherPendingReminder =>
        const _NotificationVisualStyle(
          icon: Icons.pending_actions_rounded,
          accentColor: Color(0xFFD97706),
          categoryLabelAr: 'تسميعات معلقة',
        ),
      NotificationEventType.teacherAchievement =>
        const _NotificationVisualStyle(
          icon: Icons.workspace_premium_rounded,
          accentColor: Color(0xFF15803D),
          categoryLabelAr: 'إنجاز المعلم',
        ),
      NotificationEventType.appUpdateAvailable =>
        const _NotificationVisualStyle(
          icon: Icons.system_update_rounded,
          accentColor: AppColors.primary,
          categoryLabelAr: 'تحديث التطبيق',
        ),
    };
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  final OnlineNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final style = _NotificationVisualStyle.forType(notification.type);
    final isNavigable =
        NotificationDeepLink.routeForNotification(notification) !=
            '/online/notifications';

    return Material(
      color: unread ? const Color(0xFFF3F9F6) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unread
                  ? style.accentColor.withValues(alpha: 0.4)
                  : AppColors.cardBorder,
              width: unread ? 1.2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: style.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  style.icon,
                  size: 22,
                  color: style.accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: style.accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            style.categoryLabelAr,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: style.accentColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          NotificationsScreen.formatRelativeTimestamp(
                            notification.createdAt,
                          ),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: style.accentColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.titleAr,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.bodyAr,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.8,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isNavigable) ...[
                const SizedBox(width: 4),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: AppColors.textMuted,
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

/// Compact unread badge chip reusable on MoreScreen / StudentShell headers.
class UnreadNotificationBadge extends ConsumerWidget {
  const UnreadNotificationBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsCountProvider);
    if (count <= 0) return const SizedBox.shrink();
    final label = count > 99 ? '99+' : '$count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
