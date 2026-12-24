import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/leaderboard_entry.dart';
import '../../domain/repositories/online/leaderboard_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseLeaderboardRepo implements LeaderboardRepository {
  SupabaseLeaderboardRepo({SupabaseClient? clientOverride})
      : _clientOverride = clientOverride;

  final SupabaseClient? _clientOverride;

  SupabaseClient _requireClient() {
    final c = _clientOverride ?? SupabaseClientFactory.clientOrNull;
    if (c == null) {
      throw const AppError.network(
        message: 'الميزات السحابية غير مفعلة في هذه النسخة.',
      );
    }
    return c;
  }

  void _requireUid(SupabaseClient client) {
    if (client.auth.currentUser?.id == null) {
      throw const AppError.auth();
    }
  }

  @override
  Future<TeacherLeaderboard> fetchTeacherLeaderboard({String? teacherId}) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_get_teacher_leaderboard',
        params: teacherId != null ? {'p_teacher_id': teacherId} : const {},
      );
      if (raw is! Map) {
        throw const AppError.unknown(
          message: 'تعذر قراءة بيانات لوحة الترتيب.',
        );
      }
      return parseLeaderboardResponse(Map<String, dynamic>.from(raw));
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<int> setStudentMemorizedJuz({
    required String studentId,
    required int juzCount,
  }) async {
    if (juzCount < 0 || juzCount > 30) {
      throw const AppError.validation(
        message: 'عدد الأجزاء المحفوظة يجب أن يكون بين 0 و 30 جزءاً.',
      );
    }
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_set_student_memorized_juz',
        params: {
          'p_student_id': studentId,
          'p_juz_count': juzCount,
        },
      );
      if (raw is Map && raw['memorized_juz_count'] != null) {
        return (raw['memorized_juz_count'] as num).toInt();
      }
      return juzCount;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  static TeacherLeaderboard parseLeaderboardResponse(
    Map<String, dynamic> data,
  ) {
    final rawEntries = (data['entries'] as List?) ?? const [];
    final entries = rawEntries
        .whereType<Map>()
        .map((e) => _entryFromMap(Map<String, dynamic>.from(e)))
        .toList();
    return TeacherLeaderboard(
      teacherId: (data['teacher_id'] as String?) ?? '',
      teacherDisplayName: (data['teacher_display_name'] as String?) ?? '',
      generatedAt: data['generated_at'] != null
          ? (DateTime.tryParse(data['generated_at'].toString()) ??
              DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      entries: entries,
    );
  }

  static LeaderboardEntry _entryFromMap(Map<String, dynamic> map) {
    final rawScore = map['overall_score'];
    return LeaderboardEntry(
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      studentId: map['student_id'] as String?,
      displayName: (map['display_name'] as String?) ?? 'طالب',
      isMe: (map['is_me'] as bool?) ?? false,
      isFounder: (map['is_founder'] as bool?) ?? false,
      streakDays: (map['streak_days'] as num?)?.toInt() ?? 0,
      longestStreakDays: (map['longest_streak_days'] as num?)?.toInt() ?? 0,
      overallScore: rawScore == null ? null : (rawScore as num).toDouble(),
      memorizedJuzCount: (map['memorized_juz_count'] as num?)?.toInt() ?? 0,
      totalEvaluatedCount: (map['total_evaluated_count'] as num?)?.toInt() ?? 0,
      badgeCount: (map['badge_count'] as num?)?.toInt() ?? 0,
    );
  }
}
