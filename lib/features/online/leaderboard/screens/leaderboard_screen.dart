import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/online/leaderboard_entry.dart';
import '../../badges/widgets/badge_visuals.dart';
import '../providers/leaderboard_provider.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboardAsync = ref.watch(teacherLeaderboardProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('لوحة الترتيب'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(teacherLeaderboardProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: leaderboardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                const Text(
                  'تعذر تحميل لوحة الترتيب حالياً.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(teacherLeaderboardProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
        data: (leaderboard) {
          if (leaderboard == null) {
            return const _LeaderboardEmptyState(
              icon: Icons.link_off_rounded,
              title: 'لا يوجد ارتباط نشط بحلقة حالياً',
              subtitle:
                  'انضم إلى معلمك بكود الدعوة لتظهر لوحة الترتيب والمتابعة الخاصة بالحلقة.',
            );
          }

          if (leaderboard.entries.isEmpty) {
            return _LeaderboardEmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'لا يوجد طلاب في الحلقة بعد',
              subtitle:
                  'بمجرد انضمام طلابك الأونلاين سيظهر ترتيبهم وسلسلة المواظبة هنا تلقائياً.',
              headerName: leaderboard.teacherDisplayName,
            );
          }

          final entries = leaderboard.entries;
          final showPodium = entries.length >= 2;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(teacherLeaderboardProvider);
              try {
                await ref.read(teacherLeaderboardProvider.future);
              } catch (_) {
                // Rendered by leaderboardAsync.when(error: ...).
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _CircleHeaderCard(
                  teacherName: leaderboard.teacherDisplayName,
                  studentCount: entries.length,
                ),
                const SizedBox(height: 14),
                if (showPodium) ...[
                  _TopPodiumCard(topEntries: entries.take(3).toList()),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'الترتيب الكامل',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in entries) ...[
                  _LeaderboardRowCard(entry: entry),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CircleHeaderCard extends StatelessWidget {
  const _CircleHeaderCard({
    required this.teacherName,
    required this.studentCount,
  });

  final String teacherName;
  final int studentCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFFBF3DD),
            child: Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFB45309),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacherName.isNotEmpty ? 'حلقة $teacherName' : 'لوحة الحلقة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'الترتيب حسب المواظبة ثم التقييم ثم الأجزاء المحفوظة • $studentCount طالب',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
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

class _TopPodiumCard extends StatelessWidget {
  const _TopPodiumCard({required this.topEntries});

  final List<LeaderboardEntry> topEntries;

  @override
  Widget build(BuildContext context) {
    final first = topEntries[0];
    final second = topEntries.length > 1 ? topEntries[1] : null;
    final third = topEntries.length > 2 ? topEntries[2] : null;

    return Container(
      key: const Key('leaderboard_podium'),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(
              child: _PodiumColumn(
                entry: second,
                pedestalHeight: 68,
                accentColor: const Color(0xFF64748B),
                badgeBg: const Color(0xFFF1F5F9),
              ),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: _PodiumColumn(
              entry: first,
              pedestalHeight: 86,
              accentColor: const Color(0xFFD97706),
              badgeBg: const Color(0xFFFEF3C7),
              isCrown: true,
            ),
          ),
          const SizedBox(width: 8),
          if (third != null)
            Expanded(
              child: _PodiumColumn(
                entry: third,
                pedestalHeight: 56,
                accentColor: const Color(0xFFB45309),
                badgeBg: const Color(0xFFFFEDD5),
              ),
            )
          else
            const Spacer(),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.pedestalHeight,
    required this.accentColor,
    required this.badgeBg,
    this.isCrown = false,
  });

  final LeaderboardEntry entry;
  final double pedestalHeight;
  final Color accentColor;
  final Color badgeBg;
  final bool isCrown;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCrown)
          Icon(Icons.workspace_premium_rounded, color: accentColor, size: 22),
        CircleAvatar(
          radius: isCrown ? 22 : 18,
          backgroundColor: badgeBg,
          child: Text(
            '#${entry.rank}',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: isCrown ? 14 : 12.5,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            fontWeight: entry.isMe ? FontWeight.w800 : FontWeight.w700,
            color: entry.isMe ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          constraints: BoxConstraints(minHeight: pedestalHeight),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: entry.isMe
                ? Border.all(color: AppColors.primary, width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '🔥 ${entry.streakDays}',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
              Text(
                entry.overallScore != null
                    ? '${entry.overallScore!.toStringAsFixed(1)}/10'
                    : '${entry.memorizedJuzCount} جزء',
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
        ),
      ],
    );
  }
}

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final rankColor = switch (entry.rank) {
      1 => const Color(0xFFD97706),
      2 => const Color(0xFF475569),
      3 => const Color(0xFFB45309),
      _ => AppColors.textSecondary,
    };
    final rankBg = switch (entry.rank) {
      1 => const Color(0xFFFEF3C7),
      2 => const Color(0xFFF1F5F9),
      3 => const Color(0xFFFFEDD5),
      _ => AppColors.appBackground,
    };

    return Container(
      key: Key(entry.isMe ? 'leaderboard_row_me' : 'leaderboard_row_${entry.rank}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: entry.isMe ? const Color(0xFFEAF5F0) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isMe ? AppColors.primary : AppColors.cardBorder,
          width: entry.isMe ? 1.6 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rankBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: rankColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (entry.isFounder) ...[
                      const SizedBox(width: 6),
                      const FounderCrownPill(compact: true),
                    ],
                    if (entry.isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'أنت',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MetricChip(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: const Color(0xFFEA580C),
                      label: entry.longestStreakDays > entry.streakDays
                          ? '${entry.streakDays} يوم (أطول: ${entry.longestStreakDays})'
                          : '${entry.streakDays} يوم',
                    ),
                    _MetricChip(
                      icon: Icons.star_rounded,
                      iconColor: const Color(0xFFD97706),
                      label: entry.overallScore != null
                          ? '${entry.overallScore!.toStringAsFixed(1)} / 10'
                          : 'بدون تقييم',
                    ),
                    _MetricChip(
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.primary,
                      label: '${entry.memorizedJuzCount} / 30 جزء',
                    ),
                    _MetricChip(
                      icon: Icons.assignment_turned_in_outlined,
                      iconColor: const Color(0xFF0F766E),
                      label: '${entry.totalEvaluatedCount} تقييم',
                    ),
                    _MetricChip(
                      icon: Icons.military_tech_rounded,
                      iconColor: const Color(0xFF7C3AED),
                      label: '${entry.badgeCount} شارة',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.appBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardEmptyState extends StatelessWidget {
  const _LeaderboardEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.headerName,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? headerName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            if (headerName != null && headerName!.isNotEmpty) ...[
              Text(
                'حلقة $headerName',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
