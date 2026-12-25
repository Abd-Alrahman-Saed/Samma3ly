class GradeUtils {
  static String scoreToGrade(double score) {
    if (score >= 9.0) return 'ممتاز';
    if (score >= 8.0) return 'جيد جداً';
    if (score >= 6.5) return 'جيد';
    if (score >= 5.0) return 'مقبول';
    return 'ضعيف';
  }

  static String colorForScore(double score) {
    if (score >= 9.0) return '#1B5E4A';
    if (score >= 8.0) return '#2F8F5B';
    if (score >= 6.5) return '#96731A';
    if (score >= 5.0) return '#B45309';
    return '#C0392B';
  }

  static String bgColorForScore(double score) {
    if (score >= 8.0) return '#E8F3EE';
    if (score >= 6.5) return '#FBF3DD';
    if (score >= 5.0) return '#FEF3C7';
    return '#FBEAE7';
  }
}
