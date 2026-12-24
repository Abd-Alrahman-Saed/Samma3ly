// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'student_badge.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BadgeDefinition _$BadgeDefinitionFromJson(Map<String, dynamic> json) =>
    _BadgeDefinition(
      code: json['code'] as String,
      kind: $enumDecode(_$BadgeKindEnumMap, json['kind']),
      titleAr: json['titleAr'] as String,
      descriptionAr: json['descriptionAr'] as String,
      iconKey: json['iconKey'] as String,
      streakThreshold: (json['streakThreshold'] as num?)?.toInt(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$BadgeDefinitionToJson(_BadgeDefinition instance) =>
    <String, dynamic>{
      'code': instance.code,
      'kind': _$BadgeKindEnumMap[instance.kind]!,
      'titleAr': instance.titleAr,
      'descriptionAr': instance.descriptionAr,
      'iconKey': instance.iconKey,
      'streakThreshold': instance.streakThreshold,
      'sortOrder': instance.sortOrder,
    };

const _$BadgeKindEnumMap = {
  BadgeKind.streak: 'streak',
  BadgeKind.teacherAward: 'teacher_award',
  BadgeKind.founder: 'founder',
};

_EarnedBadge _$EarnedBadgeFromJson(Map<String, dynamic> json) => _EarnedBadge(
      id: json['id'] as String,
      badgeCode: json['badgeCode'] as String,
      kind: $enumDecode(_$BadgeKindEnumMap, json['kind']),
      titleAr: json['titleAr'] as String,
      descriptionAr: json['descriptionAr'] as String,
      iconKey: json['iconKey'] as String,
      streakThreshold: (json['streakThreshold'] as num?)?.toInt(),
      awardedByName: json['awardedByName'] as String?,
      noteAr: json['noteAr'] as String?,
      earnedAt: DateTime.parse(json['earnedAt'] as String),
    );

Map<String, dynamic> _$EarnedBadgeToJson(_EarnedBadge instance) =>
    <String, dynamic>{
      'id': instance.id,
      'badgeCode': instance.badgeCode,
      'kind': _$BadgeKindEnumMap[instance.kind]!,
      'titleAr': instance.titleAr,
      'descriptionAr': instance.descriptionAr,
      'iconKey': instance.iconKey,
      'streakThreshold': instance.streakThreshold,
      'awardedByName': instance.awardedByName,
      'noteAr': instance.noteAr,
      'earnedAt': instance.earnedAt.toIso8601String(),
    };

_NextStreakMilestone _$NextStreakMilestoneFromJson(Map<String, dynamic> json) =>
    _NextStreakMilestone(
      code: json['code'] as String,
      titleAr: json['titleAr'] as String,
      descriptionAr: json['descriptionAr'] as String,
      iconKey: json['iconKey'] as String,
      streakThreshold: (json['streakThreshold'] as num).toInt(),
      daysRemaining: (json['daysRemaining'] as num).toInt(),
    );

Map<String, dynamic> _$NextStreakMilestoneToJson(
        _NextStreakMilestone instance) =>
    <String, dynamic>{
      'code': instance.code,
      'titleAr': instance.titleAr,
      'descriptionAr': instance.descriptionAr,
      'iconKey': instance.iconKey,
      'streakThreshold': instance.streakThreshold,
      'daysRemaining': instance.daysRemaining,
    };

_StudentProfileSummary _$StudentProfileSummaryFromJson(
        Map<String, dynamic> json) =>
    _StudentProfileSummary(
      studentId: json['studentId'] as String,
      displayName: json['displayName'] as String,
      isFounder: json['isFounder'] as bool? ?? false,
      teacherId: json['teacherId'] as String,
      teacherDisplayName: json['teacherDisplayName'] as String,
      linkId: json['linkId'] as String,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      totalPeers: (json['totalPeers'] as num?)?.toInt() ?? 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      longestStreakDays: (json['longestStreakDays'] as num?)?.toInt() ?? 0,
      overallScore: (json['overallScore'] as num?)?.toDouble(),
      memorizedJuzCount: (json['memorizedJuzCount'] as num?)?.toInt() ?? 0,
      totalEvaluatedCount: (json['totalEvaluatedCount'] as num?)?.toInt() ?? 0,
      badgeCount: (json['badgeCount'] as num?)?.toInt() ?? 0,
      nextStreakMilestone: json['nextStreakMilestone'] == null
          ? null
          : NextStreakMilestone.fromJson(
              json['nextStreakMilestone'] as Map<String, dynamic>),
      earnedBadges: (json['earnedBadges'] as List<dynamic>?)
              ?.map((e) => EarnedBadge.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      lockedStreakBadges: (json['lockedStreakBadges'] as List<dynamic>?)
              ?.map((e) => BadgeDefinition.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$StudentProfileSummaryToJson(
        _StudentProfileSummary instance) =>
    <String, dynamic>{
      'studentId': instance.studentId,
      'displayName': instance.displayName,
      'isFounder': instance.isFounder,
      'teacherId': instance.teacherId,
      'teacherDisplayName': instance.teacherDisplayName,
      'linkId': instance.linkId,
      'rank': instance.rank,
      'totalPeers': instance.totalPeers,
      'streakDays': instance.streakDays,
      'longestStreakDays': instance.longestStreakDays,
      'overallScore': instance.overallScore,
      'memorizedJuzCount': instance.memorizedJuzCount,
      'totalEvaluatedCount': instance.totalEvaluatedCount,
      'badgeCount': instance.badgeCount,
      'nextStreakMilestone': instance.nextStreakMilestone,
      'earnedBadges': instance.earnedBadges,
      'lockedStreakBadges': instance.lockedStreakBadges,
    };
