import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/quran_portion.dart';
import '../../domain/entities/online/recitation_assignment.dart';
import '../../domain/repositories/online/assignment_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseAssignmentRepo implements AssignmentRepository {
  SupabaseAssignmentRepo({SupabaseClient? clientOverride})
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

  String _requireUid(SupabaseClient client) {
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();
    return uid;
  }

  @override
  Future<RecitationAssignment> upsertAssignment({
    String? assignmentId,
    required String studentId,
    required QuranPortion portion,
    DateTime? dueDate,
    String? instructions,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.rpc(
        'rpc_upsert_assignment',
        params: {
          'p_assignment_id': assignmentId,
          'p_student_id': studentId,
          'p_recitation_type': portion.recitationType.dbValue,
          'p_selection_mode': portion.selectionMode.dbValue,
          'p_selection_meta': portion.toSelectionMeta(),
          'p_segments': [
            for (final s in portion.segments)
              {
                'surah_id': s.surahId,
                'from_ayah': s.fromAyah,
                'to_ayah': s.toAyah,
                'is_full_surah': s.isFullSurah,
              },
          ],
          'p_due_date': dueDate == null
              ? null
              : '${dueDate.year.toString().padLeft(4, '0')}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}',
          'p_instructions': instructions?.trim().isEmpty == true
              ? null
              : instructions?.trim(),
        },
      ) as Map<String, dynamic>;

      final id = res['assignment_id'] as String;
      final row = await client
          .from('recitation_assignments')
          .select(
            '*, segments:recitation_assignment_segments(*), student:profiles!recitation_assignments_student_id_fkey(display_name), teacher:profiles!recitation_assignments_teacher_id_fkey(display_name)',
          )
          .eq('id', id)
          .single();
      return _fromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> cancelAssignment(String assignmentId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_cancel_assignment',
        params: {'p_assignment_id': assignmentId},
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<RecitationAssignment>> listTeacherAssignments({
    String? studentId,
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      var query = client
          .from('recitation_assignments')
          .select(
            '*, segments:recitation_assignment_segments(*), student:profiles!recitation_assignments_student_id_fkey(display_name), teacher:profiles!recitation_assignments_teacher_id_fkey(display_name)',
          )
          .eq('teacher_id', uid);
      if (studentId != null) query = query.eq('student_id', studentId);
      if (status != null) query = query.eq('status', _statusToDb(status));
      final rows = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return rows.map<RecitationAssignment>(_fromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<RecitationAssignment>> listStudentAssignments({
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      var query = client
          .from('recitation_assignments')
          .select(
            '*, segments:recitation_assignment_segments(*), student:profiles!recitation_assignments_student_id_fkey(display_name), teacher:profiles!recitation_assignments_teacher_id_fkey(display_name)',
          )
          .eq('student_id', uid);
      if (status != null) query = query.eq('status', _statusToDb(status));
      final rows = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return rows.map<RecitationAssignment>(_fromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  static String _statusToDb(AssignmentStatus s) => switch (s) {
        AssignmentStatus.assigned => 'assigned',
        AssignmentStatus.submitted => 'submitted',
        AssignmentStatus.needsRepeat => 'needs_repeat',
        AssignmentStatus.completed => 'completed',
        AssignmentStatus.cancelled => 'cancelled',
      };

  static AssignmentStatus _statusFromDb(String s) => switch (s) {
        'assigned' => AssignmentStatus.assigned,
        'submitted' => AssignmentStatus.submitted,
        'needs_repeat' => AssignmentStatus.needsRepeat,
        'completed' => AssignmentStatus.completed,
        'cancelled' => AssignmentStatus.cancelled,
        _ => AssignmentStatus.assigned,
      };

  RecitationAssignment _fromRow(Map<String, dynamic> row) {
    final rawSegs = (row['segments'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
      ..sort(
        (a, b) => (a['segment_order'] as int).compareTo(b['segment_order'] as int),
      );
    final segments = [
      for (final s in rawSegs)
        QuranSegment(
          segmentOrder: s['segment_order'] as int,
          surahId: s['surah_id'] as int,
          fromAyah: s['from_ayah'] as int,
          toAyah: s['to_ayah'] as int,
          isFullSurah: (s['is_full_surah'] as bool?) ?? false,
        ),
    ];

    final recType = (row['recitation_type'] as String) == 'revision'
        ? RecitationType.revision
        : RecitationType.newMemorization;
    final selMode = switch (row['selection_mode'] as String) {
      'full_surah' => SelectionMode.fullSurah,
      'page_range' => SelectionMode.pageRange,
      'juz_quarter' => SelectionMode.juzQuarter,
      _ => SelectionMode.surahAyah,
    };

    return RecitationAssignment(
      id: row['id'] as String,
      linkId: row['link_id'] as String,
      teacherId: row['teacher_id'] as String,
      studentId: row['student_id'] as String,
      studentDisplayName:
          (row['student'] as Map<String, dynamic>?)?['display_name'] as String?,
      teacherDisplayName:
          (row['teacher'] as Map<String, dynamic>?)?['display_name'] as String?,
      status: _statusFromDb((row['status'] as String?) ?? 'assigned'),
      dueDate: row['due_date'] != null
          ? DateTime.tryParse(row['due_date'] as String)
          : null,
      instructions: row['instructions'] as String?,
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String)
          : null,
      updatedAt: row['updated_at'] != null
          ? DateTime.tryParse(row['updated_at'] as String)
          : null,
      portion: QuranPortion(
        recitationType: recType,
        selectionMode: selMode,
        segments: segments,
        portionLabelAr: (row['portion_label_ar'] as String?) ?? '',
        fromPage: row['from_page'] as int?,
        toPage: row['to_page'] as int?,
        juzNumber: row['juz_number'] as int?,
        fromQuarter: row['from_quarter'] as int?,
        toQuarter: row['to_quarter'] as int?,
      ),
    );
  }
}
