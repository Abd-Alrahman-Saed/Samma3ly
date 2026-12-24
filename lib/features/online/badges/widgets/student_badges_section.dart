import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/online/student_badge.dart';
import 'badge_visuals.dart';

/// Reusable badges & awards showcase shared by [StudentProfileScreen] and
/// [StudentDetailsScreen]. Shows earned streak milestones & teacher awards
/// (with teacher note and date) plus upcoming locked streak milestones.
class StudentBadgesSection extends StatelessWidget {
  const StudentBadgesSection({
    super.key,
    required this.summary,
    this.isTeacherView = false,
    this.onAwardBadge,
  });

  final StudentProfileSummary summary;
  final bool isTeacherView;
  final VoidCallback? onAwardBadge;

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('student_badges_section'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.military_tech_rounded,
                color: Color(0xFFD97706),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isTeacherView
                      ? 'الشارات والجوائز (${summary.earnedBadges.length})'
                      : 'شاراتي وجوائزي (${summary.earnedBadges.length})',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (onAwardBadge != null)
                TextButton.icon(
                  key: const Key('award_badge_action_btn'),
                  onPressed: onAwardBadge,
                  icon: const Icon(Icons.card_giftcard_rounded, size: 17),
                  label: const Text('منح شارة'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (summary.earnedBadges.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                isTeacherView
                    ? 'لم يحصل الطالب على شارات بعد. يمكنك منحه شارة تحفيزية أو سيفتح شارات المواظبة تلقائياً.'
                    : 'لم تحصل على شارات بعد. واظب على التسميع اليومي لفتح أول شارة!',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            Column(
              children: [
                for (final badge in summary.earnedBadges) ...[
                  _EarnedBadgeCard(
                    badge: badge,
                    dateLabel: _formatDate(badge.earnedAt),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          if (summary.lockedStreakBadges.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'شارات المواظبة القادمة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final locked in summary.lockedStreakBadges)
                  _LockedBadgeChip(badge: locked),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EarnedBadgeCard extends StatelessWidget {
  const _EarnedBadgeCard({
    required this.badge,
    required this.dateLabel,
  });

  final EarnedBadge badge;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final style = BadgeVisuals.resolve(
      badgeCode: badge.badgeCode,
      iconKey: badge.iconKey,
    );
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: badge.isFounder
            ? const Color(0xFFFFFBEB)
            : AppColors.appBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (badge.isFounder || style.tier == BadgeTier.legendary)
              ? style.palette.borderColor.withValues(
                  alpha: badge.isFounder ? 0.8 : 0.55,
                )
              : AppColors.cardBorder,
          width: badge.isFounder ? 1.4 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BadgeMedallion(
            badgeCode: badge.badgeCode,
            iconKey: badge.iconKey,
            size: 46,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              badge.titleAr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: style.palette.pillBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              style.tier.arabicLabel,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: style.palette.pillFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (badge.isTeacherAward) ...[
                  const SizedBox(height: 2),
                  Text(
                    badge.awardedByName != null &&
                            badge.awardedByName!.isNotEmpty
                        ? 'جائزة من المعلم ${badge.awardedByName}'
                        : 'جائزة من المعلم',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                if (badge.noteAr != null && badge.noteAr!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '"${badge.noteAr!.trim()}"',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ] else if (badge.descriptionAr.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    badge.descriptionAr,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedBadgeChip extends StatelessWidget {
  const _LockedBadgeChip({required this.badge});

  final BadgeDefinition badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.appBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BadgeMedallion(
            badgeCode: badge.code,
            iconKey: badge.iconKey,
            size: 24,
            locked: true,
          ),
          const SizedBox(width: 6),
          Text(
            '${badge.titleAr} (${badge.streakThreshold ?? 0} يوم)',
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
