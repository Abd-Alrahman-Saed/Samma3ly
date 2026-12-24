import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/student_badge.dart';
import '../../domain/repositories/online/badges_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseBadgesRepo implements BadgesRepository {
  SupabaseBadgesRepo({SupabaseClient? clientOverride})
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
  Future<List<BadgeDefinition>> listTeacherAwardDefinitions() async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final rows = await client
          .from('badge_definitions')
          .select(
            'code, kind, title_ar, description_ar, icon_key, streak_threshold, sort_order',
          )
          .eq('kind', 'teacher_award')
          .order('sort_order', ascending: true);
      return (rows as List)
          .whereType<Map>()
          .map((r) => parseBadgeDefinition(Map<String, dynamic>.from(r)))
          .toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<StudentProfileSummary> fetchStudentProfileSummary({
    String? studentId,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_get_student_profile_summary',
        params: studentId != null ? {'p_student_id': studentId} : const {},
      );
      if (raw is! Map) {
        throw const AppError.unknown(
          message: 'تعذر قراءة ملخص ملف الطالب.',
        );
      }
      return parseProfileSummary(Map<String, dynamic>.from(raw));
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<EarnedBadge> awardStudentBadge({
    required String studentId,
    required String badgeCode,
    String? noteAr,
  }) async {
    final trimmedNote = noteAr?.trim();
    if (trimmedNote != null && trimmedNote.length > 200) {
      throw const AppError.validation(
        message: 'ملاحظة الشارة يجب ألا تتجاوز 200 حرف.',
      );
    }
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_award_student_badge',
        params: {
          'p_student_id': studentId,
          'p_badge_code': badgeCode,
          if (trimmedNote != null && trimmedNote.isNotEmpty)
            'p_note_ar': trimmedNote,
        },
      );
      if (raw is! Map) {
        throw const AppError.unknown(message: 'تعذر منح الشارة حالياً.');
      }
      final map = Map<String, dynamic>.from(raw);
      return EarnedBadge(
        id: (map['badge_id'] as String?) ?? '',
        badgeCode: (map['badge_code'] as String?) ?? badgeCode,
        kind: BadgeKind.teacherAward,
        titleAr: (map['title_ar'] as String?) ?? '',
        descriptionAr: '',
        iconKey: 'ribbon_honor',
        noteAr: map['note_ar'] as String?,
        earnedAt: map['earned_at'] != null
            ? (DateTime.tryParse(map['earned_at'].toString()) ??
                DateTime.now().toUtc())
            : DateTime.now().toUtc(),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  static BadgeKind _parseKind(String? raw) {
    return switch (raw) {
      'teacher_award' => BadgeKind.teacherAward,
      'founder' => BadgeKind.founder,
      _ => BadgeKind.streak,
    };
  }

  static BadgeDefinition parseBadgeDefinition(Map<String, dynamic> map) {
    return BadgeDefinition(
      code: (map['code'] as String?) ?? '',
      kind: _parseKind(map['kind'] as String?),
      titleAr: (map['title_ar'] as String?) ?? '',
      descriptionAr: (map['description_ar'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? 'ribbon_honor',
      streakThreshold: (map['streak_threshold'] as num?)?.toInt(),
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  static EarnedBadge parseEarnedBadge(Map<String, dynamic> map) {
    return EarnedBadge(
      id: (map['id'] as String?) ?? '',
      badgeCode: (map['badge_code'] as String?) ?? '',
      kind: _parseKind(map['kind'] as String?),
      titleAr: (map['title_ar'] as String?) ?? '',
      descriptionAr: (map['description_ar'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? 'ribbon_honor',
      streakThreshold: (map['streak_threshold'] as num?)?.toInt(),
      awardedByName: map['awarded_by_name'] as String?,
      noteAr: map['note_ar'] as String?,
      earnedAt: map['earned_at'] != null
          ? (DateTime.tryParse(map['earned_at'].toString()) ??
              DateTime.now().toUtc())
          : DateTime.now().toUtc(),
    );
  }

  static NextStreakMilestone? parseNextMilestone(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    return NextStreakMilestone(
      code: (map['code'] as String?) ?? '',
      titleAr: (map['title_ar'] as String?) ?? '',
      descriptionAr: (map['description_ar'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? 'flame_bronze',
      streakThreshold: (map['streak_threshold'] as num?)?.toInt() ?? 0,
      daysRemaining: (map['days_remaining'] as num?)?.toInt() ?? 0,
    );
  }

  static StudentProfileSummary parseProfileSummary(Map<String, dynamic> data) {
    final rawScore = data['overall_score'];
    final rawEarned = (data['earned_badges'] as List?) ?? const [];
    final rawLocked = (data['locked_streak_badges'] as List?) ?? const [];
    return StudentProfileSummary(
      studentId: (data['student_id'] as String?) ?? '',
      displayName: (data['display_name'] as String?) ?? 'طالب',
      isFounder: (data['is_founder'] as bool?) ?? false,
      teacherId: (data['teacher_id'] as String?) ?? '',
      teacherDisplayName: (data['teacher_display_name'] as String?) ?? '',
      linkId: (data['link_id'] as String?) ?? '',
      rank: (data['rank'] as num?)?.toInt() ?? 0,
      totalPeers: (data['total_peers'] as num?)?.toInt() ?? 0,
      streakDays: (data['streak_days'] as num?)?.toInt() ?? 0,
      longestStreakDays: (data['longest_streak_days'] as num?)?.toInt() ?? 0,
      overallScore: rawScore == null ? null : (rawScore as num).toDouble(),
      memorizedJuzCount: (data['memorized_juz_count'] as num?)?.toInt() ?? 0,
      totalEvaluatedCount:
          (data['total_evaluated_count'] as num?)?.toInt() ?? 0,
      badgeCount: (data['badge_count'] as num?)?.toInt() ?? 0,
      nextStreakMilestone: parseNextMilestone(data['next_streak_milestone']),
      earnedBadges: rawEarned
          .whereType<Map>()
          .map((e) => parseEarnedBadge(Map<String, dynamic>.from(e)))
          .toList(),
      lockedStreakBadges: rawLocked
          .whereType<Map>()
          .map((e) => parseBadgeDefinition(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
