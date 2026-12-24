import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Supported IANA timezones with friendly Arabic display names.
class TimezoneOption {
  const TimezoneOption({required this.iana, required this.labelAr});

  final String iana;
  final String labelAr;
}

const List<TimezoneOption> kSupportedTimezones = [
  TimezoneOption(iana: 'Africa/Cairo', labelAr: 'القاهرة (مصر)'),
  TimezoneOption(iana: 'Asia/Riyadh', labelAr: 'الرياض (السعودية)'),
  TimezoneOption(iana: 'Asia/Dubai', labelAr: 'دبي (الإمارات)'),
  TimezoneOption(iana: 'Asia/Kuwait', labelAr: 'الكويت'),
  TimezoneOption(iana: 'Asia/Qatar', labelAr: 'الدوحة (قطر)'),
  TimezoneOption(iana: 'Asia/Bahrain', labelAr: 'المنامة (البحرين)'),
  TimezoneOption(iana: 'Asia/Amman', labelAr: 'عمّان (الأردن)'),
  TimezoneOption(iana: 'Asia/Beirut', labelAr: 'بيروت (لبنان)'),
  TimezoneOption(iana: 'Asia/Baghdad', labelAr: 'بغداد (العراق)'),
  TimezoneOption(iana: 'Africa/Casablanca', labelAr: 'الدار البيضاء (المغرب)'),
  TimezoneOption(iana: 'Africa/Algiers', labelAr: 'الجزائر'),
  TimezoneOption(iana: 'Africa/Tunis', labelAr: 'تونس'),
  TimezoneOption(iana: 'Africa/Tripoli', labelAr: 'طرابلس (ليبيا)'),
  TimezoneOption(iana: 'Africa/Khartoum', labelAr: 'الخرطوم (السودان)'),
  TimezoneOption(iana: 'Europe/Istanbul', labelAr: 'إسطنبول (تركيا)'),
  TimezoneOption(iana: 'Europe/London', labelAr: 'لندن (المملكة المتحدة)'),
  TimezoneOption(iana: 'Europe/Berlin', labelAr: 'برلين (أوروبا الوسطى)'),
  TimezoneOption(iana: 'America/New_York', labelAr: 'نيويورك (شرق أمريكا)'),
  TimezoneOption(iana: 'UTC', labelAr: 'التوقيت العالمي (UTC)'),
];

/// Server-synced smart notification preferences for both Students and Teachers.
/// Matches `public.notification_preferences` and `rpc_get/update_notification_preferences`.
@immutable
class SmartNotificationPreferences {
  const SmartNotificationPreferences({
    this.timezone = 'Africa/Cairo',
    this.studentMemorizationEnabled = true,
    this.studentMemorizationTime = '18:00',
    this.studentRevisionEnabled = true,
    this.studentRevisionTime = '20:00',
    this.studentStreakWarningEnabled = true,
    this.studentStreakWarningTime = '21:00',
    this.studentAchievementEnabled = true,
    this.teacherEvaluationEnabled = true,
    this.teacherEvaluationTime = '19:00',
    this.teacherReminderDays = const [0, 1, 2, 3, 4, 5, 6],
    this.teacherPendingEnabled = true,
    this.teacherAchievementEnabled = true,
    this.updatedAt,
  });

  final String timezone;

  // Student preferences
  final bool studentMemorizationEnabled;
  final String studentMemorizationTime; // HH:mm
  final bool studentRevisionEnabled;
  final String studentRevisionTime; // HH:mm
  final bool studentStreakWarningEnabled;
  final String studentStreakWarningTime; // HH:mm
  final bool studentAchievementEnabled;

  // Teacher preferences
  final bool teacherEvaluationEnabled;
  final String teacherEvaluationTime; // HH:mm
  final List<int> teacherReminderDays; // 0=Sun..6=Sat
  final bool teacherPendingEnabled;
  final bool teacherAchievementEnabled;

  final DateTime? updatedAt;

  static TimeOfDay parseTimeOfDay(String hhmm, {TimeOfDay fallback = const TimeOfDay(hour: 18, minute: 0)}) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return fallback;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  static String formatTimeOfDay(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Best-effort local IANA timezone resolution without extra platform plugins.
  static String detectLocalIanaTimezone({DateTime? now}) {
    final dt = now ?? DateTime.now();
    final name = dt.timeZoneName.trim();
    if (kSupportedTimezones.any((z) => z.iana == name)) {
      return name;
    }
    final upper = name.toUpperCase();
    if (upper == 'EET' || upper == 'EEST' || upper.contains('EGYPT') || upper.contains('CAIRO')) {
      return 'Africa/Cairo';
    }
    if (upper == 'AST' || upper.contains('ARABIA') || upper.contains('RIYADH')) {
      return 'Asia/Riyadh';
    }
    if (upper == 'GST' || upper.contains('GULF') || upper.contains('DUBAI')) {
      return 'Asia/Dubai';
    }
    final offsetHours = dt.timeZoneOffset.inHours;
    return switch (offsetHours) {
      2 => 'Africa/Cairo',
      3 => 'Asia/Riyadh',
      4 => 'Asia/Dubai',
      1 => 'Africa/Casablanca',
      0 => 'Europe/London',
      -5 || -4 => 'America/New_York',
      _ => 'Africa/Cairo',
    };
  }

  factory SmartNotificationPreferences.fromJson(Map<String, dynamic> json) {
    final rawDays = json['teacher_reminder_days'];
    final days = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        final v = d is num ? d.toInt() : int.tryParse(d.toString());
        if (v != null && v >= 0 && v <= 6 && !days.contains(v)) {
          days.add(v);
        }
      }
      days.sort();
    } else {
      days.addAll(const [0, 1, 2, 3, 4, 5, 6]);
    }

    return SmartNotificationPreferences(
      timezone: (json['timezone']?.toString().trim().isNotEmpty ?? false)
          ? json['timezone'].toString().trim()
          : 'Africa/Cairo',
      studentMemorizationEnabled: json['student_memorization_enabled'] as bool? ?? true,
      studentMemorizationTime: json['student_memorization_time']?.toString() ?? '18:00',
      studentRevisionEnabled: json['student_revision_enabled'] as bool? ?? true,
      studentRevisionTime: json['student_revision_time']?.toString() ?? '20:00',
      studentStreakWarningEnabled: json['student_streak_warning_enabled'] as bool? ?? true,
      studentStreakWarningTime: json['student_streak_warning_time']?.toString() ?? '21:00',
      studentAchievementEnabled: json['student_achievement_enabled'] as bool? ?? true,
      teacherEvaluationEnabled: json['teacher_evaluation_enabled'] as bool? ?? true,
      teacherEvaluationTime: json['teacher_evaluation_time']?.toString() ?? '19:00',
      teacherReminderDays: List.unmodifiable(days),
      teacherPendingEnabled: json['teacher_pending_enabled'] as bool? ?? true,
      teacherAchievementEnabled: json['teacher_achievement_enabled'] as bool? ?? true,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toPatchJson() {
    return {
      'timezone': timezone,
      'student_memorization_enabled': studentMemorizationEnabled,
      'student_memorization_time': studentMemorizationTime,
      'student_revision_enabled': studentRevisionEnabled,
      'student_revision_time': studentRevisionTime,
      'student_streak_warning_enabled': studentStreakWarningEnabled,
      'student_streak_warning_time': studentStreakWarningTime,
      'student_achievement_enabled': studentAchievementEnabled,
      'teacher_evaluation_enabled': teacherEvaluationEnabled,
      'teacher_evaluation_time': teacherEvaluationTime,
      'teacher_reminder_days': teacherReminderDays,
      'teacher_pending_enabled': teacherPendingEnabled,
      'teacher_achievement_enabled': teacherAchievementEnabled,
    };
  }

  SmartNotificationPreferences copyWith({
    String? timezone,
    bool? studentMemorizationEnabled,
    String? studentMemorizationTime,
    bool? studentRevisionEnabled,
    String? studentRevisionTime,
    bool? studentStreakWarningEnabled,
    String? studentStreakWarningTime,
    bool? studentAchievementEnabled,
    bool? teacherEvaluationEnabled,
    String? teacherEvaluationTime,
    List<int>? teacherReminderDays,
    bool? teacherPendingEnabled,
    bool? teacherAchievementEnabled,
    DateTime? updatedAt,
  }) {
    return SmartNotificationPreferences(
      timezone: timezone ?? this.timezone,
      studentMemorizationEnabled:
          studentMemorizationEnabled ?? this.studentMemorizationEnabled,
      studentMemorizationTime:
          studentMemorizationTime ?? this.studentMemorizationTime,
      studentRevisionEnabled:
          studentRevisionEnabled ?? this.studentRevisionEnabled,
      studentRevisionTime: studentRevisionTime ?? this.studentRevisionTime,
      studentStreakWarningEnabled:
          studentStreakWarningEnabled ?? this.studentStreakWarningEnabled,
      studentStreakWarningTime:
          studentStreakWarningTime ?? this.studentStreakWarningTime,
      studentAchievementEnabled:
          studentAchievementEnabled ?? this.studentAchievementEnabled,
      teacherEvaluationEnabled:
          teacherEvaluationEnabled ?? this.teacherEvaluationEnabled,
      teacherEvaluationTime:
          teacherEvaluationTime ?? this.teacherEvaluationTime,
      teacherReminderDays: teacherReminderDays != null
          ? List.unmodifiable(teacherReminderDays)
          : this.teacherReminderDays,
      teacherPendingEnabled:
          teacherPendingEnabled ?? this.teacherPendingEnabled,
      teacherAchievementEnabled:
          teacherAchievementEnabled ?? this.teacherAchievementEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SmartNotificationPreferences &&
            other.timezone == timezone &&
            other.studentMemorizationEnabled == studentMemorizationEnabled &&
            other.studentMemorizationTime == studentMemorizationTime &&
            other.studentRevisionEnabled == studentRevisionEnabled &&
            other.studentRevisionTime == studentRevisionTime &&
            other.studentStreakWarningEnabled == studentStreakWarningEnabled &&
            other.studentStreakWarningTime == studentStreakWarningTime &&
            other.studentAchievementEnabled == studentAchievementEnabled &&
            other.teacherEvaluationEnabled == teacherEvaluationEnabled &&
            other.teacherEvaluationTime == teacherEvaluationTime &&
            listEquals(other.teacherReminderDays, teacherReminderDays) &&
            other.teacherPendingEnabled == teacherPendingEnabled &&
            other.teacherAchievementEnabled == teacherAchievementEnabled);
  }

  @override
  int get hashCode => Object.hash(
        timezone,
        studentMemorizationEnabled,
        studentMemorizationTime,
        studentRevisionEnabled,
        studentRevisionTime,
        studentStreakWarningEnabled,
        studentStreakWarningTime,
        studentAchievementEnabled,
        teacherEvaluationEnabled,
        teacherEvaluationTime,
        Object.hashAll(teacherReminderDays),
        teacherPendingEnabled,
        teacherAchievementEnabled,
      );
}
