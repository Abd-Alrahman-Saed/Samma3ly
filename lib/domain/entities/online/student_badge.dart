import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_badge.freezed.dart';
part 'student_badge.g.dart';

enum BadgeKind {
  @JsonValue('streak')
  streak,
  @JsonValue('teacher_award')
  teacherAward,
  @JsonValue('founder')
  founder,
}

@freezed
abstract class BadgeDefinition with _$BadgeDefinition {
  const factory BadgeDefinition({
    required String code,
    required BadgeKind kind,
    required String titleAr,
    required String descriptionAr,
    required String iconKey,
    int? streakThreshold,
    @Default(0) int sortOrder,
  }) = _BadgeDefinition;

  factory BadgeDefinition.fromJson(Map<String, dynamic> json) =>
      _$BadgeDefinitionFromJson(json);
}

@freezed
abstract class EarnedBadge with _$EarnedBadge {
  const factory EarnedBadge({
    required String id,
    required String badgeCode,
    required BadgeKind kind,
    required String titleAr,
    required String descriptionAr,
    required String iconKey,
    int? streakThreshold,
    String? awardedByName,
    String? noteAr,
    required DateTime earnedAt,
  }) = _EarnedBadge;

  const EarnedBadge._();

  bool get isTeacherAward => kind == BadgeKind.teacherAward;
  bool get isStreak => kind == BadgeKind.streak;
  bool get isFounder => kind == BadgeKind.founder;

  factory EarnedBadge.fromJson(Map<String, dynamic> json) =>
      _$EarnedBadgeFromJson(json);
}

@freezed
abstract class NextStreakMilestone with _$NextStreakMilestone {
  const factory NextStreakMilestone({
    required String code,
    required String titleAr,
    required String descriptionAr,
    required String iconKey,
    required int streakThreshold,
    required int daysRemaining,
  }) = _NextStreakMilestone;

  factory NextStreakMilestone.fromJson(Map<String, dynamic> json) =>
      _$NextStreakMilestoneFromJson(json);
}

@freezed
abstract class StudentProfileSummary with _$StudentProfileSummary {
  const factory StudentProfileSummary({
    required String studentId,
    required String displayName,
    @Default(false) bool isFounder,
    required String teacherId,
    required String teacherDisplayName,
    required String linkId,
    @Default(0) int rank,
    @Default(0) int totalPeers,
    @Default(0) int streakDays,
    @Default(0) int longestStreakDays,
    double? overallScore,
    @Default(0) int memorizedJuzCount,
    @Default(0) int totalEvaluatedCount,
    @Default(0) int badgeCount,
    NextStreakMilestone? nextStreakMilestone,
    @Default([]) List<EarnedBadge> earnedBadges,
    @Default([]) List<BadgeDefinition> lockedStreakBadges,
  }) = _StudentProfileSummary;

  factory StudentProfileSummary.fromJson(Map<String, dynamic> json) =>
      _$StudentProfileSummaryFromJson(json);
}
