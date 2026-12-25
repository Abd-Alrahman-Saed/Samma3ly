import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../icons/app_icons.dart';
import '../theme/app_colors.dart';
import 'online_status_banner.dart';

int studentShellTabIndex(String location) {
  if (location.startsWith('/student/assignments')) return 1;
  if (location.startsWith('/student/submissions')) return 2;
  if (location.startsWith('/student/profile')) return 3;
  return 0;
}

/// Isolated 4-tab Student navigation shell (`DEC-002`, `FR-004`).
/// Uses warm gold accent (`#96731A` / `#FBF3DD`) visually distinct from
/// Teacher Mode's deep emerald (`#1B5E4A`).
class StudentShell extends StatelessWidget {
  const StudentShell({
    super.key,
    required this.child,
    required this.location,
  });

  static const Color studentAccent = Color(0xFF96731A);
  static const Color studentBannerBg = Color(0xFFFBF3DD);

  final Widget child;
  final String location;

  static const _tabs = [
    (icon: AppIcons.home, label: 'الرئيسية', path: '/student'),
    (icon: AppIcons.calendarCheck, label: 'المهام', path: '/student/assignments'),
    (icon: AppIcons.microphone, label: 'تسميعاتي', path: '/student/submissions'),
    (icon: AppIcons.person, label: 'حسابي', path: '/student/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final current = studentShellTabIndex(location);
    return Scaffold(
      body: Column(
        children: [
          const SafeArea(
            bottom: false,
            child: OnlineStatusBanner(),
          ),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardBg,
          border: Border(top: BorderSide(color: Color(0xFFE6D096))),
        ),
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < _tabs.length; i++)
                _StudentNavButton(
                  icon: _tabs[i].icon,
                  label: _tabs[i].label,
                  active: i == current,
                  onTap: () => context.go(_tabs[i].path),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentNavButton extends StatelessWidget {
  const _StudentNavButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? StudentShell.studentAccent : AppColors.tabInactive;
    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: active ? StudentShell.studentBannerBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: ExcludeSemantics(child: AppIcon(icon, size: 20, color: color)),
                ),
                const SizedBox(height: 3),
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
