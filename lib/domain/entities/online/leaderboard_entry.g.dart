// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'leaderboard_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LeaderboardEntry _$LeaderboardEntryFromJson(Map<String, dynamic> json) =>
    _LeaderboardEntry(
      rank: (json['rank'] as num).toInt(),
      studentId: json['studentId'] as String?,
      displayName: json['displayName'] as String,
      isMe: json['isMe'] as bool? ?? false,
      isFounder: json['isFounder'] as bool? ?? false,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      longestStreakDays: (json['longestStreakDays'] as num?)?.toInt() ?? 0,
      overallScore: (json['overallScore'] as num?)?.toDouble(),
      memorizedJuzCount: (json['memorizedJuzCount'] as num?)?.toInt() ?? 0,
      totalEvaluatedCount: (json['totalEvaluatedCount'] as num?)?.toInt() ?? 0,
      badgeCount: (json['badgeCount'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$LeaderboardEntryToJson(_LeaderboardEntry instance) =>
    <String, dynamic>{
      'rank': instance.rank,
      'studentId': instance.studentId,
      'displayName': instance.displayName,
      'isMe': instance.isMe,
      'isFounder': instance.isFounder,
      'streakDays': instance.streakDays,
      'longestStreakDays': instance.longestStreakDays,
      'overallScore': instance.overallScore,
      'memorizedJuzCount': instance.memorizedJuzCount,
      'totalEvaluatedCount': instance.totalEvaluatedCount,
      'badgeCount': instance.badgeCount,
    };

_TeacherLeaderboard _$TeacherLeaderboardFromJson(Map<String, dynamic> json) =>
    _TeacherLeaderboard(
      teacherId: json['teacherId'] as String,
      teacherDisplayName: json['teacherDisplayName'] as String,
      generatedAt: DateTime.parse(json['generatedAt'] as String),
      entries: (json['entries'] as List<dynamic>?)
              ?.map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$TeacherLeaderboardToJson(_TeacherLeaderboard instance) =>
    <String, dynamic>{
      'teacherId': instance.teacherId,
      'teacherDisplayName': instance.teacherDisplayName,
      'generatedAt': instance.generatedAt.toIso8601String(),
      'entries': instance.entries,
    };
