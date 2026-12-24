import 'package:freezed_annotation/freezed_annotation.dart';

part 'leaderboard_entry.freezed.dart';
part 'leaderboard_entry.g.dart';

@freezed
abstract class LeaderboardEntry with _$LeaderboardEntry {
  const factory LeaderboardEntry({
    required int rank,
    String? studentId,
    required String displayName,
    @Default(false) bool isMe,
    @Default(false) bool isFounder,
    @Default(0) int streakDays,
    @Default(0) int longestStreakDays,
    double? overallScore,
    @Default(0) int memorizedJuzCount,
    @Default(0) int totalEvaluatedCount,
    @Default(0) int badgeCount,
  }) = _LeaderboardEntry;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      _$LeaderboardEntryFromJson(json);
}

@freezed
abstract class TeacherLeaderboard with _$TeacherLeaderboard {
  const factory TeacherLeaderboard({
    required String teacherId,
    required String teacherDisplayName,
    required DateTime generatedAt,
    @Default([]) List<LeaderboardEntry> entries,
  }) = _TeacherLeaderboard;

  factory TeacherLeaderboard.fromJson(Map<String, dynamic> json) =>
      _$TeacherLeaderboardFromJson(json);
}
