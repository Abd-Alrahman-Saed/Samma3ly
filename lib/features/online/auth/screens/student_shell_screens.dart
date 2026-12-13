import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/mode_switcher_bar.dart';
import '../../../../core/widgets/online_status_banner.dart';
import '../../../../core/widgets/student_shell.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../relationships/widgets/student_connection_card.dart';
import '../providers/online_auth_provider.dart';
import '../widgets/cloud_account_settings_section.dart';

class StudentHomePlaceholderScreen extends ConsumerWidget {
  const StudentHomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const ModeSwitcherBar(),
            if (profile?.hasDualRole == true) const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'مرحباً ${profile?.displayName ?? "يا طالب القرآن"}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                InkWell(
                  onTap: () => context.push('/online/notifications'),
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          color: StudentShell.studentAccent,
                        ),
                        SizedBox(width: 4),
                        UnreadNotificationBadge(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const OnlineStatusBanner(),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: StudentShell.studentBannerBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE6D096)),
              ),
              child: const Text(
                'وضع الطالب — ارتبط بمعلمك لبدء إرسال التسميعات واستقبال المهام.',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const StudentConnectionCard(),
          ],
        ),
      ),
    );
  }
}

class StudentProfileScreen extends ConsumerWidget {
  const StudentProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text('حسابي', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            const ModeSwitcherBar(),
            const SizedBox(height: 12),
            const StudentConnectionCard(),
            const SizedBox(height: 12),
            const CloudAccountSettingsSection(),
          ],
        ),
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
