import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/teacher_student_link.dart';
import '../../domain/repositories/online/relationship_repository.dart';
import '../local/database/daos/student_dao.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

class SupabaseRelationshipRepo implements RelationshipRepository {
  SupabaseRelationshipRepo({
    required StudentDao studentDao,
    SupabaseClient? clientOverride,
  })  : _studentDao = studentDao,
        _clientOverride = clientOverride;

  final StudentDao _studentDao;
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
  Future<InviteCode> generateInviteCode() async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final data = await client.rpc('rpc_generate_invite_code') as Map<String, dynamic>;
      return InviteCode(
        code: data['code'] as String,
        createdAt: DateTime.parse(data['created_at'] as String),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<InviteCode?> fetchActiveInviteCode() async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final row = await client
          .from('invite_codes')
          .select('code, created_at, revoked_at')
          .eq('teacher_id', uid)
          .isFilter('revoked_at', null)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row == null) return null;
      return InviteCode(
        code: row['code'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<String> lookupInviteCode(String code) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final data = await client.rpc(
        'rpc_lookup_invite_code',
        params: {'p_code': code.trim().toUpperCase()},
      ) as Map<String, dynamic>;
      if (data['code'] != null) {
        throw SupabaseErrorMapper.mapCode(data['code'].toString());
      }
      return (data['teacher_display_name'] as String?) ?? 'معلم سمعلي';
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<TeacherStudentLink> redeemInviteCode(String code) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final data = await client.rpc(
        'rpc_redeem_invite_code',
        params: {'p_code': code.trim().toUpperCase()},
      ) as Map<String, dynamic>;
      if (data['code'] != null) {
        throw SupabaseErrorMapper.mapCode(data['code'].toString());
      }
      return TeacherStudentLink(
        id: data['link_id'] as String,
        teacherId: data['teacher_id'] as String,
        studentId: uid,
        status: LinkStatus.pending,
        teacherDisplayName: data['teacher_name'] as String?,
        createdAt: DateTime.now().toUtc(),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<TeacherStudentLink> respondConnectionRequest({
    required String linkId,
    required bool approve,
    String? reason,
  }) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_respond_connection_request',
        params: {
          'p_link_id': linkId,
          'p_approve': approve,
          if (reason != null && reason.trim().isNotEmpty)
            'p_reason': reason.trim(),
        },
      );
      final row = await client
          .from('teacher_student_links')
          .select(
            '*, student:profiles!teacher_student_links_student_id_fkey(display_name), teacher:profiles!teacher_student_links_teacher_id_fkey(display_name)',
          )
          .eq('id', linkId)
          .single();
      return _linkFromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> cancelConnectionRequest(String linkId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      await client.rpc(
        'rpc_cancel_connection_request',
        params: {'p_link_id': linkId},
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> terminateLink(String linkId) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final res = await client.functions.invoke(
        'lifecycle-action',
        body: {'action': 'terminate_link', 'link_id': linkId},
      );
      if (res.status != 200) {
        throw FunctionException(status: res.status, details: res.data);
      }
      await _studentDao.clearCloudLinkForLinkId(linkId);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<TeacherStudentLink>> listTeacherLinks({LinkStatus? status}) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      var query = client
          .from('teacher_student_links')
          .select(
            '*, student:profiles!teacher_student_links_student_id_fkey(display_name), teacher:profiles!teacher_student_links_teacher_id_fkey(display_name)',
          )
          .eq('teacher_id', uid);
      if (status != null) {
        query = query.eq('status', status.name);
      }
      final rows = await query.order('requested_at', ascending: false);
      return rows.map<TeacherStudentLink>(_linkFromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<TeacherStudentLink?> fetchStudentActiveOrPendingLink() async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final row = await client
          .from('teacher_student_links')
          .select(
            '*, student:profiles!teacher_student_links_student_id_fkey(display_name), teacher:profiles!teacher_student_links_teacher_id_fkey(display_name)',
          )
          .eq('student_id', uid)
          .inFilter('status', ['active', 'pending'])
          .order('requested_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row == null) return null;
      return _linkFromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<List<TeacherStudentLink>> listStudentLinkHistory() async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final rows = await client
          .from('teacher_student_links')
          .select(
            '*, student:profiles!teacher_student_links_student_id_fkey(display_name), teacher:profiles!teacher_student_links_teacher_id_fkey(display_name)',
          )
          .eq('student_id', uid)
          .order('requested_at', ascending: false);
      return rows.map<TeacherStudentLink>(_linkFromRow).toList();
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  TeacherStudentLink _linkFromRow(Map<String, dynamic> row) {
    final studentMap = row['student'] as Map<String, dynamic>?;
    final teacherMap = row['teacher'] as Map<String, dynamic>?;
    final rawStatus = (row['status'] as String?) ?? 'pending';
    final status = LinkStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => LinkStatus.pending,
    );
    return TeacherStudentLink(
      id: row['id'] as String,
      teacherId: row['teacher_id'] as String,
      studentId: row['student_id'] as String,
      status: status,
      studentDisplayName: studentMap?['display_name'] as String?,
      teacherDisplayName: teacherMap?['display_name'] as String?,
      rejectionReason: row['rejection_reason'] as String?,
      endedBy: row['ended_by'] as String?,
      memorizedJuzCount: (row['memorized_juz_count'] as num?)?.toInt() ?? 0,
      createdAt: row['requested_at'] != null
          ? DateTime.tryParse(row['requested_at'] as String)
          : null,
      approvedAt: status == LinkStatus.active && row['responded_at'] != null
          ? DateTime.tryParse(row['responded_at'] as String)
          : null,
      endedAt: row['ended_at'] != null
          ? DateTime.tryParse(row['ended_at'] as String)
          : null,
    );
  }
}
