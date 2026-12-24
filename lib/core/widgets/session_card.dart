import 'package:flutter/material.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/utils/date_utils.dart';
import 'score_display.dart';

/// القسم ح.14 — سطر مراجعة واحدة على بطاقة الجلسة الخارجية: نصّ
/// المعلومات (السورة/المدى أو "كاملة") ودرجتها المستقلّة.
class SessionRevisionCardInfo {
  final String info;
  final double finalScore;

  const SessionRevisionCardInfo({required this.info, required this.finalScore});
}

class SessionCardItem {
  final int id;
  final int studentId;
  final String studentName;
  final String initials;
  final DateTime date;
  final String timeDisplay;
  final String attendanceStatus;
  final double finalScore;
  final String memorizationInfo;
  final bool isSchedule;
  // القسم ح.12 — "معلومات الجلسة الخارجية": قرار المعلّم السريع
  // (اجتاز/يُعاد) معروض على بطاقة الجلسة نفسها في كل قائمة (لا داخل
  // الجلسة فقط) — الهدف أن يعرف المعلّم من غير فتح الجلسة أنها تحتاج
  // إعادة.
  final String? recitationOutcome;
  // القسم ح.14 — جلسة قد تحمل أكثر من مراجعة (قريبة/بعيدة/…)، كل واحدة
  // بتقييمها المستقلّ. كانت هذه `revisionInfo`/`revisionFinalScore`
  // مفردتين قبل هذا التحديث.
  final List<SessionRevisionCardInfo> revisions;
  final bool isOnline;

  SessionCardItem({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.initials,
    required this.date,
    required this.timeDisplay,
    required this.attendanceStatus,
    this.finalScore = 0,
    this.memorizationInfo = '',
    this.isSchedule = false,
    this.recitationOutcome,
    this.revisions = const [],
    this.isOnline = false,
  });
}

/// Session row card — exact layout from the adopted design: avatar +
/// name/date on top-right, attendance pill top-left, optional
/// memorization/revision lines below, then a score pill + delete button
/// on the bottom row. See docs/DESIGN_SPEC.md §"شاشة الجلسات".
class SessionCard extends StatelessWidget {
  final SessionCardItem item;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const SessionCard({super.key, required this.item, this.onTap, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final statusColors = StatusColors.forAttendance(item.attendanceStatus);
    final hasScore = !item.isSchedule && item.finalScore > 0;
    final revisionsWithScore = item.isSchedule ? const <SessionRevisionCardInfo>[] : item.revisions.where((r) => r.finalScore > 0).toList();
    // القسم ح.14: مراجعة واحدة مُقيَّمة → شريحتها بعنوان "مراجعة" (نفس
    // شكل ح.12 القديم بالضبط). أكثر من مراجعة → شريحة واحدة مجمَّعة بعدّاد
    // ومتوسط الدرجات، بدل ازدحام البطاقة الخارجية بشريحة لكل مراجعة —
    // التفاصيل الكاملة تظهر داخل الجلسة نفسها.
    final hasRevisionScore = revisionsWithScore.isNotEmpty;
    final revisionChipLabel = revisionsWithScore.length <= 1 ? 'مراجعة' : 'مراجعة ×${revisionsWithScore.length}';
    final revisionChipScore = revisionsWithScore.isEmpty
        ? 0.0
        : (revisionsWithScore.map((r) => r.finalScore).reduce((a, b) => a + b) / revisionsWithScore.length * 10).roundToDouble() / 10;
    // القسم ح.12: "يُعاد" بنفس لون تحذير الحضور المتأخر (أصفر/برتقالي —
    // يلفت النظر أن هذه الجلسة تحتاج إعادة)، و"اجتاز" بنفس لون "حاضر"
    // الأخضر (نجاح)، بلا لون جديد في نظام التصميم.
    final outcomeColors = item.recitationOutcome == 'يُعاد' ? StatusColors.attendanceLate : StatusColors.present;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardBorder)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: Color(0xFFE9F3EF), shape: BoxShape.circle),
                      child: Text(item.initials, style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.studentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 1),
                        Text(
                          item.timeDisplay.isNotEmpty ? '${AppDateUtils.formatDate(item.date)} · ${item.timeDisplay}' : AppDateUtils.formatDate(item.date),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (item.isOnline) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F3EE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'أونلاين',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: statusColors.bg, borderRadius: BorderRadius.circular(999)),
                    child: Text(item.attendanceStatus, style: TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w700, color: statusColors.fg)),
                  ),
                ],
              ),
              if (item.recitationOutcome != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: outcomeColors.bg, borderRadius: BorderRadius.circular(999)),
                    child: Text(item.recitationOutcome!, style: TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w700, color: outcomeColors.fg)),
                  ),
                ),
              if (item.memorizationInfo.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(item.memorizationInfo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.primary)),
                ),
              for (final r in item.revisions)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(r.info, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.streakIconFg)),
                ),
              if (hasScore || hasRevisionScore || onDelete != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (hasScore || hasRevisionScore)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (hasScore)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(color: AppColors.dividerLight, borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ScoreDisplay(score: item.finalScore, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                            // القسم ح.12/ح.14: شريحة منفصلة لدرجة المراجعة
                            // (أو متوسط المراجعات) — لا تُدمَج مع درجة
                            // الحفظ لأنهما تقييمان مستقلّان.
                            if (hasRevisionScore)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(color: const Color(0xFFE9F3EF), borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(revisionChipLabel, style: const TextStyle(fontFamily: 'Cairo', fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.streakIconFg)),
                                    const SizedBox(width: 4),
                                    ScoreDisplay(score: revisionChipScore, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                          ],
                        )
                      else
                        const SizedBox.shrink(),
                      if (onDelete != null)
                        IconButton(
                          onPressed: onDelete,
                          tooltip: 'حذف الجلسة',
                          icon: const AppIcon(AppIcons.trash, size: 15, color: AppColors.deleteIcon),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
