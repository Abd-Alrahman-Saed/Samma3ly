import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/widgets/contact_developer_card.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/features/online/auth/providers/online_auth_provider.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';

/// The "المزيد" tab — streamlined to current online features and settings
/// (legacy offline modules removed).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hasScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
            null;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text('المزيد', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 14),
            if (hasScope) const _OnlineMoreSection(),
            const _SectionTitle('النظام'),
            const SizedBox(height: 8),
            _MoreRow(
              icon: AppIcons.settings,
              label: 'الإعدادات',
              onTap: () => context.goNamed('settings'),
            ),
            const SizedBox(height: 18),
            const ContactDeveloperCard(),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _OnlineMoreSection extends ConsumerWidget {
  const _OnlineMoreSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ModeSwitcherBar(),
        if (profile.hasDualRole) const SizedBox(height: 16),
        if (profile.isTeacher) ...[
          const _SectionTitle('التعليم والمتابعة'),
          const SizedBox(height: 8),
          _MoreRow(
            icon: AppIcons.calendarCheck,
            label: 'مهام التسميع الأونلاين',
            onTap: () => context.push('/online/teacher/assignments'),
          ),
          const SizedBox(height: 8),
          _MoreRow(
            icon: AppIcons.phone,
            label: 'تقييم مكالمة مباشرة',
            onTap: () => context.push('/online/teacher/live-evaluation'),
          ),
          const SizedBox(height: 8),
          _MoreRow(
            icon: AppIcons.chart,
            label: 'لوحة ترتيب الحلقة',
            onTap: () => context.push('/online/leaderboard'),
          ),
          const SizedBox(height: 16),
        ],
        const _SectionTitle('التنبيهات'),
        const SizedBox(height: 8),
        _MoreRow(
          icon: AppIcons.bell,
          label: 'الإشعارات السحابية',
          trailing: const UnreadNotificationBadge(),
          onTap: () => context.push('/online/notifications'),
        ),
        const SizedBox(height: 8),
        if (profile.isOperator) ...[
          _MoreRow(
            icon: AppIcons.chart,
            label: 'صحة النظام السحابي',
            onTap: () => context.push('/online/operator-health'),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  final String icon;
  final String label;
  final Widget? trailing;
  final VoidCallback onTap;

  const _MoreRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardBorder)),
          child: Row(
            children: [
              AppIcon(icon, size: 17, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: 8),
              ],
              const AppIcon(AppIcons.chevronLeft, size: 15, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
