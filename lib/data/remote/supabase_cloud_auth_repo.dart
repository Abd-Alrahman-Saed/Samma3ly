import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/online_profile.dart';
import '../../domain/repositories/online/cloud_auth_repository.dart';
import '../local/database/app_database.dart';
import '../local/database/daos/audio_cache_dao.dart';
import '../local/database/daos/recitation_draft_dao.dart';
import '../local/database/daos/student_dao.dart';
import '../local/database/daos/user_dao.dart';
import 'google_oauth_adapter.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';

typedef PreSignOutHook = Future<void> Function();

class SupabaseCloudAuthRepo implements CloudAuthRepository {
  SupabaseCloudAuthRepo({
    required GoogleOAuthGateway googleOAuth,
    required UserDao userDao,
    required StudentDao studentDao,
    required RecitationDraftDao draftDao,
    required AudioCacheDao audioCacheDao,
    SupabaseClient? clientOverride,
    this.onBeforeSignOut,
  })  : _googleOAuth = googleOAuth,
        _userDao = userDao,
        _studentDao = studentDao,
        _draftDao = draftDao,
        _audioCacheDao = audioCacheDao,
        _clientOverride = clientOverride;

  final GoogleOAuthGateway _googleOAuth;
  final UserDao _userDao;
  final StudentDao _studentDao;
  final RecitationDraftDao _draftDao;
  final AudioCacheDao _audioCacheDao;
  final SupabaseClient? _clientOverride;
  final PreSignOutHook? onBeforeSignOut;

  SupabaseClient? get _client => _clientOverride ?? SupabaseClientFactory.clientOrNull;

  SupabaseClient _requireClient() {
    final c = _client;
    if (c == null) {
      throw const AppError.network(
        message: 'الميزات السحابية غير مفعلة في هذه النسخة.',
      );
    }
    return c;
  }

  @override
  bool get isConfigured => _client != null;

  @override
  String? get currentUserId => _client?.auth.currentUser?.id;

  @override
  Stream<String?> watchAuthUserId() {
    final c = _client;
    if (c == null) return Stream<String?>.value(null);
    return c.auth.onAuthStateChange.map((event) => event.session?.user.id);
  }

  @override
  Future<OnlineProfile> signInWithGoogle() async {
    final client = _requireClient();
    final tokens = await _googleOAuth.signIn();
    try {
      await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      );
      final profile = await fetchCurrentProfile();
      if (profile == null) {
        throw const AppError.auth(
          message: 'تعذر تحميل ملف الحساب السحابي. حاول مرة أخرى.',
        );
      }
      if (profile.isTeacher) {
        await _ensureLocalTeacherLinked(
          uid: profile.id,
          displayName: profile.displayName,
        );
      }
      return profile;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async {
    final client = _client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return null;
    try {
      final row = await client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (row == null) return null;
      return _profileFromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  }) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw const AppError.validation(
        message: 'يرجى إدخال اسم صحيح (حتى 80 حرفاً).',
      );
    }
    if (!isTeacher && !isStudent) {
      throw const AppError.validation(
        message: 'اختر دوراً واحداً على الأقل (معلم أو طالب).',
      );
    }
    if (isMinorSelfDeclared && !guardianConsentConfirmed) {
      throw const AppError.validation(
        message: 'يلزم تأكيد موافقة ولي الأمر للحسابات دون سن الرشد.',
      );
    }

    final client = _requireClient();
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();

    try {
      final payload = <String, dynamic>{
        'display_name': trimmed,
        'is_teacher': isTeacher,
        'is_student': isStudent,
        'is_minor': isMinorSelfDeclared,
        'guardian_consent_confirmed': guardianConsentConfirmed,
        if (guardianConsentConfirmed)
          'guardian_consent_at': DateTime.now().toUtc().toIso8601String(),
      };
      final row = await client
          .from('profiles')
          .update(payload)
          .eq('id', uid)
          .select()
          .single();

      // Ensure a local teacher row exists and is linked when teacher role is active.
      if (isTeacher) {
        await _ensureLocalTeacherLinked(uid: uid, displayName: trimmed);
      }

      return _profileFromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<OnlineProfile> updateProfile({
    String? displayName,
    String? phone,
    bool? isTeacher,
    bool? isStudent,
  }) async {
    final client = _requireClient();
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();

    final payload = <String, dynamic>{};
    if (displayName != null) {
      final trimmed = displayName.trim();
      if (trimmed.isEmpty || trimmed.length > 80) {
        throw const AppError.validation(
          message: 'يرجى إدخال اسم صحيح (حتى 80 حرفاً).',
        );
      }
      payload['display_name'] = trimmed;
    }
    if (phone != null) {
      final trimmedPhone = phone.trim();
      if (trimmedPhone.length > 30) {
        throw const AppError.validation(
          message: 'رقم الهاتف طويل جداً (الحد الأقصى 30 رمزاً).',
        );
      }
      payload['phone'] = trimmedPhone.isEmpty ? null : trimmedPhone;
    }
    if (isTeacher != null) payload['is_teacher'] = isTeacher;
    if (isStudent != null) payload['is_student'] = isStudent;
    if (payload.isEmpty) {
      final current = await fetchCurrentProfile();
      if (current == null) throw const AppError.auth();
      return current;
    }

    try {
      final row = await client
          .from('profiles')
          .update(payload)
          .eq('id', uid)
          .select()
          .single();
      if (isTeacher == true) {
        await _ensureLocalTeacherLinked(
          uid: uid,
          displayName: (row['display_name'] as String?) ?? 'معلم سمعلي',
        );
      }
      return _profileFromRow(row);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> signOut() async {
    final client = _client;
    if (onBeforeSignOut != null) {
      try {
        await onBeforeSignOut!();
      } catch (_) {
        // Never block sign-out on push token cleanup failure.
      }
    }
    await _googleOAuth.signOut();
    if (client != null) {
      try {
        await client.auth.signOut();
      } catch (_) {
        // Offline sign-out fallback: always clear local session so the user
        // is never trapped in the signed-in state when offline.
        await client.auth.signOut(scope: SignOutScope.local);
      }
    }
  }

  @override
  Future<void> deleteCloudAccount() async {
    final client = _requireClient();
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();

    try {
      final res = await client.functions.invoke(
        'lifecycle-action',
        body: const {
          'action': 'delete_cloud_account',
          'confirmation': 'DELETE_CLOUD_ACCOUNT',
        },
      );
      if (res.status != 200) {
        throw FunctionException(
          status: res.status,
          details: res.data,
        );
      }
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }

    // Wipe ONLY cloud-scoped local cache/drafts and cloud link IDs.
    // Local Students, Sessions, Groups, Goals, Schedules remain 100% intact (AC-029).
    await _draftDao.clearForOwner(uid);
    await _audioCacheDao.clearForOwner(uid);
    await _userDao.clearCloudUserId(uid);
    await _studentDao.clearAllCloudLinks();

    await signOut();
  }

  @visibleForTesting
  Future<void> ensureLocalTeacherLinked({
    required String uid,
    required String displayName,
  }) =>
      _ensureLocalTeacherLinked(uid: uid, displayName: displayName);

  Future<void> _ensureLocalTeacherLinked({
    required String uid,
    required String displayName,
  }) async {
    final localUsers = await _userDao.getAll();
    if (localUsers.isNotEmpty) {
      await _userDao.setCloudUserId(localUsers.first.id, uid);
    } else {
      await _userDao.insert(
        UsersCompanion.insert(
          username: 'teacher',
          passwordHash: 'cloud_google',
          fullName: displayName,
          role: const Value('teacher'),
          cloudUserId: Value(uid),
        ),
      );
    }
  }

  OnlineProfile _profileFromRow(Map<String, dynamic> row) {
    return OnlineProfile(
      id: row['id'] as String,
      displayName: (row['display_name'] as String?) ?? 'مستخدم سمعلي',
      phone: row['phone'] as String?,
      isTeacher: (row['is_teacher'] as bool?) ?? false,
      isStudent: (row['is_student'] as bool?) ?? false,
      isOperator: (row['is_operator'] as bool?) ?? false,
      isFounder: (row['is_founder'] as bool?) ?? false,
      isMinorSelfDeclared: (row['is_minor'] as bool?) ?? false,
      guardianConsentConfirmedAt: row['guardian_consent_at'] != null
          ? DateTime.tryParse(row['guardian_consent_at'] as String)
          : null,
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String)
          : null,
      updatedAt: row['updated_at'] != null
          ? DateTime.tryParse(row['updated_at'] as String)
          : null,
    );
  }
}
