import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/online/student_badge.dart';

/// Reusable stats summary card shared by both [StudentProfileScreen] (student
/// read-only view) and [StudentDetailsScreen] (teacher view with optional
/// memorized-juz edit callback).
class StudentProfileSummarySection extends StatelessWidget {
  const StudentProfileSummarySection({
    super.key,
    required this.summary,
    this.isTeacherView = false,
    this.onEditMemorizedJuz,
  });

  final StudentProfileSummary summary;
  final bool isTeacherView;
  final VoidCallback? onEditMemorizedJuz;

  @override
  Widget build(BuildContext context) {
    final next = summary.nextStreakMilestone;
    final progress = (next != null && next.streakThreshold > 0)
        ? (summary.streakDays / next.streakThreshold).clamp(0.0, 1.0)
        : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Rank + Streak Banner Card
        Container(
          key: const Key('student_profile_rank_card'),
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
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFD97706),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.totalPeers > 0
                              ? (isTeacherView
                                  ? 'الترتيب #${summary.rank} من ${summary.totalPeers}'
                                  : 'ترتيبك #${summary.rank} من ${summary.totalPeers}')
                              : 'ترتيب الحلقة',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (summary.teacherDisplayName.isNotEmpty)
                          Text(
                            'حلقة ${summary.teacherDisplayName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEDD5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${summary.streakDays} يوم',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFEA580C),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'أطول سلسلة مواظبة: ${summary.longestStreakDays} يوم',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (next != null)
                    Text(
                      'التالي: ${next.titleAr} (${next.streakThreshold} يوم)',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
              if (next != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: AppColors.dividerLight,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFEA580C)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  next.daysRemaining > 0
                      ? 'متبقي ${next.daysRemaining} يوم للوصول إلى شارة "${next.titleAr}"'
                      : 'أوشكت على فتح شارة "${next.titleAr}"!',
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
        const SizedBox(height: 10),
        // 3 Stat Tiles Row: Overall Score, Memorized Juz, Earned Badges Count
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.star_rounded,
                iconColor: const Color(0xFFD97706),
                label: 'متوسط التقييم',
                value: summary.overallScore != null
                    ? '${summary.overallScore!.toStringAsFixed(1)}/10'
                    : '—',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.menu_book_rounded,
                iconColor: AppColors.primary,
                label: 'الأجزاء المحفوظة',
                value: '${summary.memorizedJuzCount} / 30',
                onTap: onEditMemorizedJuz,
                showEditHint: onEditMemorizedJuz != null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                icon: Icons.military_tech_rounded,
                iconColor: const Color(0xFF7C3AED),
                label: 'الشارات',
                value: '${summary.badgeCount}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
    this.showEditHint = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool showEditHint;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: iconColor),
              if (showEditHint) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.edit_outlined,
                  size: 13,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return InkWell(
      key: const Key('profile_edit_juz_tile'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: child,
    );
  }
}
