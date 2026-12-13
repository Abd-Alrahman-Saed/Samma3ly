import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/online/auth/providers/app_mode_provider.dart';
import '../../features/online/auth/providers/online_auth_provider.dart';
import '../icons/app_icons.dart';
import '../theme/app_colors.dart';
import 'student_shell.dart';

/// Distinct visual mode indicator and safe switcher for dual-role users (`FR-004`).
class ModeSwitcherBar extends ConsumerWidget {
  const ModeSwitcherBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    final mode = ref.watch(appModeProvider);

    if (profile == null || !profile.hasDualRole) {
      return const SizedBox.shrink();
    }

    final isStudentMode = mode == AppMode.onlineStudent;
    final bgColor =
        isStudentMode ? StudentShell.studentBannerBg : const Color(0xFFE8F3EE);
    final accentColor =
        isStudentMode ? StudentShell.studentAccent : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          AppIcon(AppIcons.switchRole, size: 18, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isStudentMode ? 'الوضع الحالي: طالب' : 'الوضع الحالي: معلم',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: TextButton(
              onPressed: () async {
                final next = isStudentMode
                    ? AppMode.onlineTeacher
                    : AppMode.onlineStudent;
                await ref
                    .read(appModeProvider.notifier)
                    .switchMode(next, profile: profile);
                if (context.mounted) {
                  context.go(next == AppMode.onlineStudent ? '/student' : '/');
                }
              },
              style: TextButton.styleFrom(foregroundColor: accentColor),
              child: Text(
                isStudentMode ? 'التبديل لوضع المعلم' : 'التبديل لوضع الطالب',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
