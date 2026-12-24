import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum BadgeTier {
  bronze,
  silver,
  gold,
  legendary,
  founder;

  String get arabicLabel => switch (this) {
        BadgeTier.bronze => 'برونزي',
        BadgeTier.silver => 'فضي',
        BadgeTier.gold => 'ذهبي',
        BadgeTier.legendary => 'أسطوري',
        BadgeTier.founder => 'مؤسس سمَّعلي',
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

  static const _founderPalette = BadgeTierPalette(
    gradientStart: Color(0xFFFFF3A1),
    gradientEnd: Color(0xFFB45309),
    borderColor: Color(0xFF92400E),
    innerRingColor: Color(0xFFFFFBEB),
    iconColor: Color(0xFFFFFBEB),
    glowColor: Color(0x66F59E0B),
    pillBg: Color(0xFFFEF3C7),
    pillFg: Color(0xFF92400E),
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
      BadgeTier.founder => _founderPalette,
    };
  }

  static BadgeTier tierForBadgeCode(String badgeCode) {
    return switch (badgeCode) {
      'founder_legend_of_samma3ly' => BadgeTier.founder,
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
    final isLegendary = !locked &&
        (style.tier == BadgeTier.legendary || style.tier == BadgeTier.founder);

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

/// Compact exclusive golden crown pill displayed next to the founder's name
/// wherever user badges or profiles appear.
class FounderCrownPill extends StatelessWidget {
  const FounderCrownPill({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('founder_crown_pill'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 3.5,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFD97706), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28F59E0B),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/badges/crown.svg',
            width: compact ? 13 : 15,
            height: compact ? 13 : 15,
            colorFilter: const ColorFilter.mode(
              Color(0xFFB45309),
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'Legend of Samma3ly',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF92400E),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exclusive permanent Founder privilege card displayed on the founder's
/// profile/portfolio regardless of teacher-link or role state.
class FounderPrivilegeCard extends StatelessWidget {
  const FounderPrivilegeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('founder_privilege_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD97706), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22F59E0B),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const BadgeMedallion(
            badgeCode: 'founder_legend_of_samma3ly',
            iconKey: 'crown',
            size: 52,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Legend of Samma3ly',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'مؤسس سمَّعلي',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'The one who started the journey.',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
