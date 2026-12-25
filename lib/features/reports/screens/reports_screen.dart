import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/widgets/empty_state.dart';
import 'package:quran_mobile/core/widgets/error_banner.dart';
import 'package:quran_mobile/core/widgets/kpi_card.dart';
import 'package:quran_mobile/core/widgets/score_display.dart';
import 'package:quran_mobile/core/widgets/skeletons.dart';
import 'package:quran_mobile/domain/entities/online/leaderboard_entry.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/dashboard/teacher_online_dashboard_section.dart';
import 'package:quran_mobile/features/online/leaderboard/providers/leaderboard_provider.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _selectedStudentKey;

  String _studentKey(LeaderboardEntry e) => e.studentId ?? e.displayName;

  String _summaryText({
    required int onlineStudentsCount,
    required int totalEvaluations,
    required double? avgScore,
    required int pendingCount,
    required List<LeaderboardEntry> topStudents,
  }) {
    final buffer = StringBuffer()
      ..writeln('تقرير الحلقة الأونلاين — سمَّعلي')
      ..writeln('الطلاب الأونلاين: $onlineStudentsCount')
      ..writeln('التقييمات المكتملة: $totalEvaluations')
      ..writeln(
        'متوسط التقييم: ${avgScore != null ? '${avgScore.toStringAsFixed(1)}/10' : '—'}',
      )
      ..writeln('تسميعات بانتظار التقييم: $pendingCount');
    if (topStudents.isNotEmpty) {
      buffer.writeln('\nأفضل الطلاب:');
      for (final s in topStudents) {
        final scoreStr = s.overallScore != null
            ? '${s.overallScore!.toStringAsFixed(1)}/10'
            : 'بدون تقييم';
        buffer.writeln(
          '- ${s.displayName}: $scoreStr (${s.totalEvaluatedCount} تقييم • سلسلة ${s.streakDays} يوم)',
        );
      }
    }
    return buffer.toString();
  }

  String _studentSummaryText(LeaderboardEntry entry) {
    final scoreStr = entry.overallScore != null
        ? '${entry.overallScore!.toStringAsFixed(1)}/10'
        : 'بدون تقييم';
    return [
      'تقرير الطالب: ${entry.displayName}',
      'الترتيب في الحلقة: #${entry.rank}',
      'متوسط التقييم: $scoreStr',
      'التسميعات المقيّمة: ${entry.totalEvaluatedCount}',
      'سلسلة المواظبة: ${entry.streakDays} يوم',
      'الشارات المكتسبة: ${entry.badgeCount}',
    ].join('\n');
  }

  Future<void> _pickStudent(List<LeaderboardEntry> entries) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.dividerLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'اختر طالباً',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    color: AppColors.dividerLight,
                  ),
                  itemBuilder: (_, i) {
                    final e = entries[i];
                    final key = _studentKey(e);
                    final isSelected = key == _selectedStudentKey;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: isSelected
                            ? AppColors.primary
                            : AppColors.primarySoft,
                        child: Text(
                          e.displayName.isNotEmpty ? e.displayName[0] : 'ط',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? AppColors.onPrimary
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        e.displayName,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'الترتيب #${e.rank} • ${e.totalEvaluatedCount} تقييم',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: e.overallScore != null
                          ? ScoreDisplay(score: e.overallScore!, pill: true)
                          : null,
                      onTap: () => Navigator.pop(ctx, key),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedStudentKey = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final leaderboardAsync = ref.watch(teacherLeaderboardProvider);
    final relationshipsAsync = ref.watch(teacherRelationshipsProvider);
    final pendingInboxAsync = ref.watch(teacherDashboardPendingInboxProvider);
    final assignmentsAsync = ref.watch(teacherAssignmentsProvider);

    final isInitialLoading =
        leaderboardAsync.isLoading && relationshipsAsync.isLoading;
    final hasFatalError =
        leaderboardAsync.hasError && relationshipsAsync.hasError;

    final entries = leaderboardAsync.valueOrNull?.entries ?? const <LeaderboardEntry>[];
    final activeLinks = relationshipsAsync.valueOrNull?.activeLinks ?? const [];
    final pendingLinksCount =
        relationshipsAsync.valueOrNull?.pendingLinks.length ?? 0;
    final pendingRecitationsCount =
        pendingInboxAsync.valueOrNull?.length ?? 0;
    final activeAssignmentsCount = assignmentsAsync.valueOrNull
            ?.where((a) => a.canTeacherCancel)
            .length ??
        0;

    final onlineStudentsCount = activeLinks.isNotEmpty
        ? activeLinks.length
        : entries.length;
    final totalEvaluations = entries.fold<int>(
      0,
      (sum, e) => sum + e.totalEvaluatedCount,
    );
    final scoredEntries =
        entries.where((e) => e.overallScore != null).toList();
    final double? avgScore = scoredEntries.isEmpty
        ? null
        : scoredEntries.fold<double>(0, (s, e) => s + e.overallScore!) /
            scoredEntries.length;

    final topStudents = ([...scoredEntries]
          ..sort((a, b) {
            final scoreCmp =
                (b.overallScore ?? 0).compareTo(a.overallScore ?? 0);
            if (scoreCmp != 0) return scoreCmp;
            return b.totalEvaluatedCount.compareTo(a.totalEvaluatedCount);
          }))
        .take(5)
        .toList();

    final selectedStudent = _selectedStudentKey == null
        ? null
        : entries
            .where((e) => _studentKey(e) == _selectedStudentKey)
            .firstOrNull;

    Future<void> refreshAll() async {
      ref.invalidate(teacherLeaderboardProvider);
      ref.invalidate(teacherRelationshipsProvider);
      ref.invalidate(teacherDashboardPendingInboxProvider);
      ref.invalidate(teacherAssignmentsProvider);
    }

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'التقارير',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'إحصاءات ومتابعة حلقتك الأونلاين',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isInitialLoading && !hasFatalError)
                    Tooltip(
                      message: 'مشاركة تقرير الحلقة',
                      child: Semantics(
                        button: true,
                        label: 'مشاركة تقرير الحلقة',
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap: () => SharePlus.instance.share(
                              ShareParams(
                                text: _summaryText(
                                  onlineStudentsCount: onlineStudentsCount,
                                  totalEvaluations: totalEvaluations,
                                  avgScore: avgScore,
                                  pendingCount: pendingRecitationsCount,
                                  topStudents: topStudents,
                                ),
                                subject: 'تقرير الحلقة الأونلاين — سمَّعلي',
                              ),
                            ),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: const AppIcon(
                                AppIcons.share,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: isInitialLoading
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        children: [
                          KpiGridSkeleton(rows: 2),
                          SizedBox(height: 24),
                          Expanded(child: ListSkeleton(itemCount: 4)),
                        ],
                      ),
                    )
                  : hasFatalError
                      ? ErrorBanner(
                          message: 'تعذر تحميل تقارير الحلقة الأونلاين.',
                          onRetry: refreshAll,
                        )
                      : RefreshIndicator(
                          onRefresh: refreshAll,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                            children: [
                              GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.5,
                                children: [
                                  KpiCard(
                                    icon: AppIcons.people,
                                    title: 'الطلاب الأونلاين',
                                    value: '$onlineStudentsCount',
                                    onTap: () => context.go('/students'),
                                  ),
                                  KpiCard(
                                    icon: AppIcons.checkCircle,
                                    title: 'التقييمات المكتملة',
                                    value: '$totalEvaluations',
                                  ),
                                  KpiCard(
                                    icon: AppIcons.star,
                                    title: 'متوسط التقييم',
                                    value: avgScore != null
                                        ? '${avgScore.toStringAsFixed(1)}/10'
                                        : '—',
                                  ),
                                  KpiCard(
                                    icon: AppIcons.inbox,
                                    title: 'بانتظار التقييم',
                                    value: '$pendingRecitationsCount',
                                    onTap: () =>
                                        context.push('/online/teacher/inbox'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _OnlineActivityStrip(
                                activeAssignmentsCount: activeAssignmentsCount,
                                pendingJoinRequestsCount: pendingLinksCount,
                                onOpenAssignments: () => context
                                    .push('/online/teacher/assignments'),
                                onOpenStudents: () => context.go('/students'),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'أفضل 5 طلاب أونلاين',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        context.push('/online/leaderboard'),
                                    child: const Text(
                                      'لوحة الترتيب',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (topStudents.isEmpty)
                                const EmptyState(
                                  icon: Icons.leaderboard_outlined,
                                  title: 'لا توجد تقييمات بعد',
                                  description:
                                      'بعد تقييم تسميعات طلابك الأونلاين سيظهر أفضل الطلاب هنا تلقائياً.',
                                  card: true,
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border:
                                        Border.all(color: AppColors.cardBorder),
                                  ),
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < topStudents.length;
                                          i++) ...[
                                        _OnlineTopStudentRow(
                                          rank: i + 1,
                                          entry: topStudents[i],
                                        ),
                                        if (i < topStudents.length - 1)
                                          const Divider(
                                            height: 18,
                                            color: AppColors.dividerLight,
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 22),
                              const Text(
                                'تقرير طالب أونلاين',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (entries.isEmpty)
                                const EmptyState(
                                  icon: Icons.person_search_outlined,
                                  title: 'لا يوجد طلاب مرتبطون بعد',
                                  description:
                                      'شارك كود الحلقة مع طلابك لعرض تقاريرهم الفردية هنا.',
                                  card: true,
                                )
                              else ...[
                                Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () => _pickStudent(entries),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 13,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.person_outline_rounded,
                                            size: 20,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              selectedStudent?.displayName ??
                                                  'اختر طالباً لعرض تقريره',
                                              style: TextStyle(
                                                fontFamily: 'Cairo',
                                                fontSize: 13.5,
                                                fontWeight:
                                                    selectedStudent != null
                                                        ? FontWeight.w700
                                                        : FontWeight.w600,
                                                color: selectedStudent != null
                                                    ? AppColors.textPrimary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (selectedStudent != null) ...[
                                  const SizedBox(height: 12),
                                  _OnlineStudentReportCard(
                                    entry: selectedStudent,
                                    onShare: () => SharePlus.instance.share(
                                      ShareParams(
                                        text: _studentSummaryText(
                                          selectedStudent,
                                        ),
                                        subject:
                                            'تقرير الطالب: ${selectedStudent.displayName}',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnlineActivityStrip extends StatelessWidget {
  const _OnlineActivityStrip({
    required this.activeAssignmentsCount,
    required this.pendingJoinRequestsCount,
    required this.onOpenAssignments,
    required this.onOpenStudents,
  });

  final int activeAssignmentsCount;
  final int pendingJoinRequestsCount;
  final VoidCallback onOpenAssignments;
  final VoidCallback onOpenStudents;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MiniSummaryChip(
            icon: Icons.assignment_outlined,
            label: 'المهام النشطة',
            value: '$activeAssignmentsCount',
            bgColor: AppColors.primarySoft,
            fgColor: AppColors.primary,
            onTap: onOpenAssignments,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MiniSummaryChip(
            icon: Icons.person_add_alt_1_outlined,
            label: 'طلبات انضمام',
            value: '$pendingJoinRequestsCount',
            bgColor: pendingJoinRequestsCount > 0
                ? AppColors.accentSoft
                : Colors.white,
            fgColor: pendingJoinRequestsCount > 0
                ? AppColors.accentText
                : AppColors.textSecondary,
            onTap: onOpenStudents,
          ),
        ),
      ],
    );
  }
}

class _MiniSummaryChip extends StatelessWidget {
  const _MiniSummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: fgColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnlineTopStudentRow extends StatelessWidget {
  const _OnlineTopStudentRow({
    required this.rank,
    required this.entry,
  });

  final int rank;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final score = entry.overallScore ?? 0;
    final isTop = rank == 1;
    final badgeBg = isTop ? AppColors.accentSoft : AppColors.primarySoft;
    final badgeFg = isTop ? AppColors.accentText : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$rank',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: badgeFg,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayName,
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
                    '${entry.totalEvaluatedCount} تقييم • سلسلة ${entry.streakDays} يوم',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ScoreDisplay(score: score, pill: true),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (score / 10).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: AppColors.dividerLight,
            valueColor: AlwaysStoppedAnimation(
              isTop ? AppColors.accent : AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _OnlineStudentReportCard extends StatelessWidget {
  const _OnlineStudentReportCard({
    required this.entry,
    required this.onShare,
  });

  final LeaderboardEntry entry;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final initial = entry.displayName.isNotEmpty ? entry.displayName[0] : 'ط';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'الترتيب #${entry.rank} في الحلقة',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'مشاركة تقرير الطالب',
                onPressed: onShare,
                icon: const Icon(
                  Icons.share_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ReportMetricTile(
                  icon: Icons.star_rounded,
                  iconColor: AppColors.accent,
                  label: 'متوسط التقييم',
                  value: entry.overallScore != null
                      ? '${entry.overallScore!.toStringAsFixed(1)}/10'
                      : 'بدون تقييم',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetricTile(
                  icon: Icons.assignment_turned_in_outlined,
                  iconColor: AppColors.primary,
                  label: 'التسميعات المقيّمة',
                  value: '${entry.totalEvaluatedCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ReportMetricTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: AppColors.accentText,
                  label: 'سلسلة المواظبة',
                  value: '${entry.streakDays} يوم',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetricTile(
                  icon: Icons.military_tech_outlined,
                  iconColor: AppColors.primary,
                  label: 'الشارات',
                  value: '${entry.badgeCount} شارة',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportMetricTile extends StatelessWidget {
  const _ReportMetricTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.appBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
