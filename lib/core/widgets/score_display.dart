import 'package:flutter/material.dart';
import 'package:quran_mobile/core/theme/app_text_styles.dart';
import 'package:quran_mobile/core/utils/grade_utils.dart';

/// Renders a 0–10 score consistently as "X.X/10", optionally with its
/// qualitative grade label or as a harmonious soft-tinted pill badge,
/// color-coded via [GradeUtils].
class ScoreDisplay extends StatelessWidget {
  final double score;
  final bool showGrade;
  final bool pill;
  final TextStyle? style;

  const ScoreDisplay({
    super.key,
    required this.score,
    this.showGrade = false,
    this.pill = false,
    this.style,
  });

  static Color colorFor(double score) =>
      Color(int.parse(GradeUtils.colorForScore(score).replaceFirst('#', '0xFF')));

  static Color bgColorFor(double score) =>
      Color(int.parse(GradeUtils.bgColorForScore(score).replaceFirst('#', '0xFF')));

  @override
  Widget build(BuildContext context) {
    final text = showGrade
        ? '${score.toStringAsFixed(1)}/10 · ${GradeUtils.scoreToGrade(score)}'
        : '${score.toStringAsFixed(1)}/10';
    final fg = colorFor(score);
    final label = Text(
      text,
      style: (style ?? AppTextStyles.score).copyWith(color: fg),
    );
    if (!pill) return label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColorFor(score),
        borderRadius: BorderRadius.circular(999),
      ),
      child: label,
    );
  }
}
