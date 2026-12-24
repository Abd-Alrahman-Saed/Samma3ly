import 'package:flutter/material.dart';

class BadgeVisualStyle {
  const BadgeVisualStyle({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
}

abstract final class BadgeVisuals {
  static BadgeVisualStyle forIconKey(String iconKey) {
    return switch (iconKey) {
      'flame_bronze' => const BadgeVisualStyle(
          icon: Icons.local_fire_department_rounded,
          foreground: Color(0xFFB45309),
          background: Color(0xFFFFEDD5),
        ),
      'flame_silver' => const BadgeVisualStyle(
          icon: Icons.local_fire_department_rounded,
          foreground: Color(0xFF475569),
          background: Color(0xFFF1F5F9),
        ),
      'flame_gold' => const BadgeVisualStyle(
          icon: Icons.local_fire_department_rounded,
          foreground: Color(0xFFD97706),
          background: Color(0xFFFEF3C7),
        ),
      'crown_emerald' => const BadgeVisualStyle(
          icon: Icons.workspace_premium_rounded,
          foreground: Color(0xFF047857),
          background: Color(0xFFD1FAE5),
        ),
      'crown_gold' => const BadgeVisualStyle(
          icon: Icons.workspace_premium_rounded,
          foreground: Color(0xFFB45309),
          background: Color(0xFFFEF3C7),
        ),
      'diamond_star' => const BadgeVisualStyle(
          icon: Icons.auto_awesome_rounded,
          foreground: Color(0xFF6D28D9),
          background: Color(0xFFEDE9FE),
        ),
      'mic_star' => const BadgeVisualStyle(
          icon: Icons.mic_rounded,
          foreground: Color(0xFF0F766E),
          background: Color(0xFFCCFBF1),
        ),
      'star_trophy' => const BadgeVisualStyle(
          icon: Icons.emoji_events_rounded,
          foreground: Color(0xFFD97706),
          background: Color(0xFFFEF3C7),
        ),
      'book_sparkle' => const BadgeVisualStyle(
          icon: Icons.menu_book_rounded,
          foreground: Color(0xFF1D4ED8),
          background: Color(0xFFDBEAFE),
        ),
      'medal_gold' => const BadgeVisualStyle(
          icon: Icons.military_tech_rounded,
          foreground: Color(0xFFB45309),
          background: Color(0xFFFEF3C7),
        ),
      'heart_ribbon' => const BadgeVisualStyle(
          icon: Icons.favorite_rounded,
          foreground: Color(0xFFBE123C),
          background: Color(0xFFFFE4E6),
        ),
      _ => const BadgeVisualStyle(
          icon: Icons.verified_rounded,
          foreground: Color(0xFF15803D),
          background: Color(0xFFDCFCE7),
        ),
    };
  }
}
