import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/online/auth/providers/app_mode_provider.dart';
import '../../features/online/auth/providers/online_auth_provider.dart';
import '../icons/app_icons.dart';
import '../theme/app_colors.dart';
import 'student_shell.dart';

/// Distinct visual mode indicator and safe switcher for dual-role users (`FR-004`).
/// Supports both a full-width card (`compact: false`) and a sleek header pill
/// (`compact: true`) to keep primary home screens clean above the fold.
class ModeSwitcherBar extends ConsumerWidget {
  const ModeSwitcherBar({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(onlineProfileProvider);
    final mode = ref.watch(appModeProvider);

    if (profile == null || !profile.hasDualRole) {
      return const SizedBox.shrink();
    }

    final isStudentMode = mode == AppMode.onlineStudent;
    final bgColor =
        isStudentMode ? StudentShell.studentBannerBg : AppColors.primarySoft;
    final accentColor =
        isStudentMode ? StudentShell.studentAccent : AppColors.primary;

    Future<void> toggleMode() async {
      final next =
          isStudentMode ? AppMode.onlineTeacher : AppMode.onlineStudent;
      await ref
          .read(appModeProvider.notifier)
          .switchMode(next, profile: profile);
      if (context.mounted) {
        context.go(next == AppMode.onlineStudent ? '/student' : '/');
      }
    }

    if (compact) {
      return Semantics(
        button: true,
        label: isStudentMode ? 'التبديل لوضع المعلم' : 'التبديل لوضع الطالب',
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: toggleMode,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accentColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isStudentMode ? 'طالب' : 'معلم',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 5),
                  AppIcon(AppIcons.switchRole, size: 15, color: accentColor),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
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
            constraints: const BoxConstraints(minHeight: 40),
            child: TextButton(
              onPressed: toggleMode,
              style: TextButton.styleFrom(foregroundColor: accentColor),
              child: Text(
                isStudentMode ? 'التبديل لوضع المعلم' : 'التبديل لوضع الطالب',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
