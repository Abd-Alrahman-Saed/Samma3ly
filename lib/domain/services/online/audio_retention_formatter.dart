import '../../entities/online/quota_status.dart';
import '../../entities/online/recitation_submission.dart';

abstract final class AudioRetentionFormatter {
  static String formatExpiryCountdown({
    required AudioStatus audioStatus,
    DateTime? audioExpiresAt,
    DateTime? now,
  }) {
    if (audioStatus == AudioStatus.none || audioExpiresAt == null) {
      return 'بدون تسجيل صوتي';
    }
    if (audioStatus == AudioStatus.deleted) {
      return 'تم حذف التسجيل الصوتي';
    }
    if (audioStatus == AudioStatus.expired) {
      return 'انتهت صلاحية التسجيل الصوتي (التقييم النصي محفوظ)';
    }

    final current = (now ?? DateTime.now()).toUtc();
    final expiry = audioExpiresAt.toUtc();
    final diff = expiry.difference(current);

    if (diff.isNegative || diff.inSeconds == 0) {
      return 'انتهت صلاحية التسجيل الصوتي';
    }
    if (diff.inHours < 24) {
      final hours = diff.inHours;
      if (hours <= 1) return 'ينتهي خلال أقل من ساعة';
      if (hours == 2) return 'متبقي ساعتان لحذف الصوت';
      return 'متبقي $hours ساعات لحذف الصوت';
    }
    final days = diff.inDays;
    if (days == 1) return 'متبقي يوم واحد لحذف الصوت';
    if (days == 2) return 'متبقي يومان لحذف الصوت';
    if (days <= 10) return 'متبقي $days أيام لحذف الصوت';
    return 'متبقي $days يوماً لحذف الصوت';
  }

  static String formatQuotaError(String errorCode) {
    return switch (errorCode) {
      'QUOTA_DAILY' => 'وصلت للحد اليومي للتسميعات (4 تسميعات يومياً).',
      'QUOTA_MONTHLY' => 'وصلت للحد الشهري للتسميعات (125 تسميعاً خلال 30 يوماً).',
      'QUOTA_PENDING' =>
        'لديك 5 تسميعات بانتظار التقييم. انتظر تقييم معلمك قبل إرسال تسميع جديد.',
      'STORAGE_CIRCUIT_BREAKER' =>
        'التخزين السحابي وصل للحد الأقصى مؤقتاً. يمكنك حفظ التسميع كمسودة محلية، بينما تظل قراءة التقييمات والوضع الأوفلاين متاحة بالكامل.',
      _ => 'وصلت إلى الحد المسموح به حالياً. حاول لاحقاً.',
    };
  }

  static String formatCircuitBreakerBanner(CircuitBreakerState state) {
    return switch (state) {
      CircuitBreakerState.normal => 'التخزين السحابي يعمل بشكل طبيعي',
      CircuitBreakerState.warning => 'تنبيه: اقترب التخزين السحابي من 75% من السعة',
      CircuitBreakerState.paused =>
        'التخزين السحابي متوقف مؤقتاً للرفع الجديد (90%+). القراءة والوضع الأوفلاين متاحان.',
    };
  }
}
