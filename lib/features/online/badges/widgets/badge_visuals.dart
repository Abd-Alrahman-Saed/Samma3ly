import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum BadgeTier {
  bronze,
  silver,
  gold,
  legendary;

  String get arabicLabel => switch (this) {
        BadgeTier.bronze => 'برونزي',
        BadgeTier.silver => 'فضي',
        BadgeTier.gold => 'ذهبي',
        BadgeTier.legendary => 'أسطوري',
      };
}

class BadgeTierPalette {
  const BadgeTierPalette({
    required this.gradientStart,
    required this.gradientEnd,
    required this.borderColor,
    required this.innerRingColor,
    required this.iconColor,
    required this.glowColor,
    required this.pillBg,
    required this.pillFg,
  });

  final Color gradientStart;
  final Color gradientEnd;
  final Color borderColor;
  final Color innerRingColor;
  final Color iconColor;
  final Color glowColor;
  final Color pillBg;
  final Color pillFg;
}

class BadgeVisualStyle {
  const BadgeVisualStyle({
    required this.assetPath,
    required this.tier,
    required this.palette,
  });

  final String assetPath;
  final BadgeTier tier;
  final BadgeTierPalette palette;
}

abstract final class BadgeVisuals {
  static const _bronzePalette = BadgeTierPalette(
    gradientStart: Color(0xFFD98A4E),
    gradientEnd: Color(0xFF9A4E1C),
    borderColor: Color(0xFF7C3A12),
    innerRingColor: Color(0xFFFDE6C8),
    iconColor: Color(0xFFFFF8EE),
    glowColor: Color(0x38B45309),
    pillBg: Color(0xFFFFEDD5),
    pillFg: Color(0xFF9A3412),
  );

  static const _silverPalette = BadgeTierPalette(
    gradientStart: Color(0xFFCBD5E1),
    gradientEnd: Color(0xFF64748B),
    borderColor: Color(0xFF475569),
    innerRingColor: Color(0xFFF8FAFC),
    iconColor: Color(0xFFFFFFFF),
    glowColor: Color(0x3864748B),
    pillBg: Color(0xFFF1F5F9),
    pillFg: Color(0xFF334155),
  );

  static const _goldPalette = BadgeTierPalette(
    gradientStart: Color(0xFFFCD34D),
    gradientEnd: Color(0xFFD97706),
    borderColor: Color(0xFFB45309),
    innerRingColor: Color(0xFFFEF9C3),
    iconColor: Color(0xFFFFFBEB),
    glowColor: Color(0x45D97706),
    pillBg: Color(0xFFFEF3C7),
    pillFg: Color(0xFF92400E),
  );

  static const _legendaryPalette = BadgeTierPalette(
    gradientStart: Color(0xFF7C3AED),
    gradientEnd: Color(0xFF1B5E4A),
    borderColor: Color(0xFFF59E0B),
    innerRingColor: Color(0xFFFDE68A),
    iconColor: Color(0xFFFEF3C7),
    glowColor: Color(0x557C3AED),
    pillBg: Color(0xFFEDE9FE),
    pillFg: Color(0xFF5B21B6),
  );

  static const _lockedPalette = BadgeTierPalette(
    gradientStart: Color(0xFFE2E8F0),
    gradientEnd: Color(0xFFCBD5E1),
    borderColor: Color(0xFF94A3B8),
    innerRingColor: Color(0xFFF8FAFC),
    iconColor: Color(0xFF64748B),
    glowColor: Colors.transparent,
    pillBg: Color(0xFFF1F5F9),
    pillFg: Color(0xFF64748B),
  );

  static BadgeTierPalette paletteForTier(BadgeTier tier) {
    return switch (tier) {
      BadgeTier.bronze => _bronzePalette,
      BadgeTier.silver => _silverPalette,
      BadgeTier.gold => _goldPalette,
      BadgeTier.legendary => _legendaryPalette,
    };
  }

  static BadgeTier tierForBadgeCode(String badgeCode) {
    return switch (badgeCode) {
      'streak_3' || 'award_perseverance' || 'award_go_getter' =>
        BadgeTier.bronze,
      'streak_7' ||
      'streak_14' ||
      'award_star_of_week' ||
      'award_best_revision' ||
      'award_impact_maker' =>
        BadgeTier.silver,
      'streak_30' ||
      'streak_60' ||
      'award_recitation_beast' ||
      'award_memorization_excellence' ||
      'award_circle_joker' ||
      'award_role_model' =>
        BadgeTier.gold,
      'streak_100' ||
      'award_tajweed_master' ||
      'award_hidden_gem' ||
      'award_teacher_honor' =>
        BadgeTier.legendary,
      _ => BadgeTier.gold,
    };
  }

  static String assetPathForIconKey(String iconKey) {
    final normalized = switch (iconKey) {
      'flame' || 'flame_bronze' || 'flame_silver' || 'flame_gold' => 'flame',
      'zap' => 'zap',
      'shield' => 'shield',
      'crown' || 'crown_emerald' || 'crown_gold' => 'crown',
      'swords' => 'swords',
      'trophy' || 'star_trophy' => 'trophy',
      'mic' || 'mic_star' => 'mic',
      'star' || 'medal_gold' => 'star',
      'sparkles' || 'book_sparkle' => 'sparkles',
      'trending-up' => 'trending-up',
      'award' || 'ribbon_honor' => 'award',
      'gem' || 'diamond_star' => 'gem',
      'heart-handshake' || 'heart_ribbon' => 'heart-handshake',
      _ => 'award',
    };
    return 'assets/badges/$normalized.svg';
  }

  static BadgeVisualStyle resolve({
    required String badgeCode,
    required String iconKey,
  }) {
    final tier = tierForBadgeCode(badgeCode);
    return BadgeVisualStyle(
      assetPath: assetPathForIconKey(iconKey),
      tier: tier,
      palette: paletteForTier(tier),
    );
  }
}

/// Distinctive octagonal achievement medallion with Bronze, Silver, Gold, and
/// Legendary metallic tiers and customizable open-source SVG artwork.
class BadgeMedallion extends StatelessWidget {
  const BadgeMedallion({
    super.key,
    required this.badgeCode,
    required this.iconKey,
    this.size = 48,
    this.locked = false,
  });

  final String badgeCode;
  final String iconKey;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final style = BadgeVisuals.resolve(badgeCode: badgeCode, iconKey: iconKey);
    final palette = locked ? BadgeVisuals._lockedPalette : style.palette;
    final isLegendary = !locked && style.tier == BadgeTier.legendary;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!locked)
            Container(
              width: size * 0.88,
              height: size * 0.88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: palette.glowColor,
                    blurRadius: isLegendary ? 10 : 6,
                    spreadRadius: isLegendary ? 1 : 0,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          CustomPaint(
            size: Size.square(size),
            painter: _MedallionPainter(
              palette: palette,
              isLegendary: isLegendary,
            ),
            child: Center(
              child: SvgPicture.asset(
                style.assetPath,
                width: size * 0.50,
                height: size * 0.50,
                colorFilter: ColorFilter.mode(
                  palette.iconColor,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  const _MedallionPainter({
    required this.palette,
    required this.isLegendary,
  });

  final BadgeTierPalette palette;
  final bool isLegendary;

  Path _buildOctagonPath(Size size, double inset) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = (math.min(size.width, size.height) / 2) - inset;
    const sides = 8;
    final path = Path();
    for (var i = 0; i < sides; i++) {
      // Rotate by 22.5 deg so top/bottom edges sit flat like a crest
      final angle = (math.pi / 8) + (2 * math.pi * i / sides);
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerPath = _buildOctagonPath(size, 1.5);

    // Metallic gradient fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.gradientStart, palette.gradientEnd],
      ).createShader(rect);
    canvas.drawPath(outerPath, fillPaint);

    // Subtle upper sheen
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawPath(outerPath, sheenPaint);

    // Outer rim border
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isLegendary ? 2.2 : 1.8
      ..color = palette.borderColor;
    canvas.drawPath(outerPath, borderPaint);

    // Inner metallic highlight ring
    final innerPath = _buildOctagonPath(size, isLegendary ? 4.4 : 3.8);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = palette.innerRingColor.withValues(alpha: 0.72);
    canvas.drawPath(innerPath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _MedallionPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.isLegendary != isLegendary;
}
