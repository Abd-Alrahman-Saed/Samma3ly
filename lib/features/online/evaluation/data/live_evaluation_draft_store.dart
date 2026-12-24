import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/timestamp_note.dart';

class LiveEvaluationDraft {
  const LiveEvaluationDraft({
    required this.clientSubmissionId,
    this.studentId,
    this.portion,
    this.outcome,
    this.includeScores = true,
    this.memScore = 8.0,
    this.tajweedScore = 8.0,
    this.fluencyScore = 8.0,
    this.accuracyScore = 8.0,
    this.generalNotes = '',
    this.notes = const [],
    required this.updatedAt,
  });

  final String clientSubmissionId;
  final String? studentId;
  final QuranPortion? portion;
  final String? outcome;
  final bool includeScores;
  final double memScore;
  final double tajweedScore;
  final double fluencyScore;
  final double accuracyScore;
  final String generalNotes;
  final List<TimestampNote> notes;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'clientSubmissionId': clientSubmissionId,
        'studentId': studentId,
        'portion': portion?.toJson(),
        'outcome': outcome,
        'includeScores': includeScores,
        'memScore': memScore,
        'tajweedScore': tajweedScore,
        'fluencyScore': fluencyScore,
        'accuracyScore': accuracyScore,
        'generalNotes': generalNotes,
        'notes': [for (final n in notes) n.toJson()],
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static LiveEvaluationDraft? fromJson(Map<String, dynamic> json) {
    final cid = json['clientSubmissionId'] as String?;
    if (cid == null || cid.isEmpty) return null;

    QuranPortion? portion;
    final rawPortion = json['portion'];
    if (rawPortion is Map<String, dynamic>) {
      portion = QuranPortion.fromJson(rawPortion);
    }

    final rawNotes = (json['notes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TimestampNote.fromJson)
        .toList();

    return LiveEvaluationDraft(
      clientSubmissionId: cid,
      studentId: json['studentId'] as String?,
      portion: portion,
      outcome: json['outcome'] as String?,
      includeScores: (json['includeScores'] as bool?) ?? true,
      memScore: (json['memScore'] as num?)?.toDouble() ?? 8.0,
      tajweedScore: (json['tajweedScore'] as num?)?.toDouble() ?? 8.0,
      fluencyScore: (json['fluencyScore'] as num?)?.toDouble() ?? 8.0,
      accuracyScore: (json['accuracyScore'] as num?)?.toDouble() ?? 8.0,
      generalNotes: (json['generalNotes'] as String?) ?? '',
      notes: rawNotes,
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Persists an in-progress live/phone-call evaluation locally per teacher
/// so an interrupted call or backgrounded app never loses live notes or scores.
class LiveEvaluationDraftStore {
  const LiveEvaluationDraftStore();

  static String _keyFor(String teacherId) => 'live_call_eval_draft_v1_$teacherId';

  Future<void> save(String teacherId, LiveEvaluationDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(teacherId), jsonEncode(draft.toJson()));
  }

  Future<LiveEvaluationDraft?> load(String teacherId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(teacherId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return LiveEvaluationDraft.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear(String teacherId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(teacherId));
  }
}
