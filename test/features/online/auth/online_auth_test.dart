import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/config/online_config.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/audio_cache_dao.dart';
import 'package:quran_mobile/data/local/database/daos/recitation_draft_dao.dart';
import 'package:quran_mobile/data/local/database/daos/student_dao.dart';
import 'package:quran_mobile/data/local/database/daos/user_dao.dart';
import 'package:quran_mobile/data/remote/google_oauth_adapter.dart';
import 'package:quran_mobile/data/remote/supabase_cloud_auth_repo.dart';
import 'package:quran_mobile/data/remote/supabase_error_mapper.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/teacher_student_link.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/domain/repositories/online/relationship_repository.dart';
import 'package:quran_mobile/features/auth/providers/auth_provider.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/features/online/auth/screens/online_onboarding_screen.dart';
import 'package:quran_mobile/features/online/relationships/providers/relationship_provider.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeCloudAuthRepository implements CloudAuthRepository {
  FakeCloudAuthRepository({
    this.profile,
    this.configured = true,
    this.currentUidOverride,
    this.fetchError,
    this.fetchReturnsNull = false,
    this.userDao,
    this.studentDao,
    this.draftDao,
    this.audioCacheDao,
  });

  OnlineProfile? profile;
  final bool configured;
  final String? currentUidOverride;
  Object? fetchError;
  bool fetchReturnsNull;
  final UserDao? userDao;
  final StudentDao? studentDao;
  final RecitationDraftDao? draftDao;
  final AudioCacheDao? audioCacheDao;
  bool signedOut = false;
  bool deleted = false;

  @override
  bool get isConfigured => configured;

  @override
  String? get currentUserId => currentUidOverride ?? profile?.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(currentUserId);

  @override
  Future<OnlineProfile> signInWithGoogle() async {
    profile ??= const OnlineProfile(id: 'cloud-u1', displayName: 'معلم تجريبي');
    if (profile!.isTeacher && userDao != null) {
      final existing = await userDao!.getAll();
      if (existing.isEmpty) {
        await userDao!.insert(
          UsersCompanion.insert(
            username: 'teacher',
            passwordHash: 'cloud_google',
            fullName: profile!.displayName,
            role: const Value('teacher'),
            cloudUserId: Value(profile!.id),
          ),
        );
      } else {
        await userDao!.setCloudUserId(existing.first.id, profile!.id);
      }
    }
    return profile!;
  }

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async {
    if (fetchError != null) throw fetchError!;
    if (fetchReturnsNull) return null;
    return profile;
  }

  @override
  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  }) async {
    if (isMinorSelfDeclared && !guardianConsentConfirmed) {
      throw const AppError.validation(message: 'يلزم موافقة ولي الأمر');
    }
    profile = OnlineProfile(
      id: profile?.id ?? 'cloud-u1',
      displayName: displayName,
      isTeacher: isTeacher,
      isStudent: isStudent,
      isMinorSelfDeclared: isMinorSelfDeclared,
      guardianConsentConfirmedAt:
          guardianConsentConfirmed ? DateTime.now().toUtc() : null,
    );
    return profile!;
  }

  @override
  Future<OnlineProfile> updateProfile({
    String? displayName,
    String? phone,
    bool? isTeacher,
    bool? isStudent,
  }) async {
    profile = profile!.copyWith(
      displayName: displayName ?? profile!.displayName,
      phone: phone ?? profile!.phone,
      isTeacher: isTeacher ?? profile!.isTeacher,
      isStudent: isStudent ?? profile!.isStudent,
    );
    return profile!;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    profile = null;
  }

  @override
  Future<void> deleteCloudAccount() async {
    final uid = profile?.id;
    deleted = true;
    if (uid != null) {
      await draftDao?.clearForOwner(uid);
      await audioCacheDao?.clearForOwner(uid);
      await userDao?.clearCloudUserId(uid);
      await studentDao?.clearAllCloudLinks();
    }
    profile = null;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedOnlineSessionStore.clearPreloaded();
  });

  test('AC-002: OnlineConfig defaults to unconfigured in offline dev/CI', () {
    expect(OnlineConfig.isConfigured, isFalse);
  });

  test('AC-029: deleteCloudAccount clears cloud drafts/cache/links while preserving local Students', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final userDao = UserDao(db);
    final studentDao = StudentDao(db);
    final draftDao = RecitationDraftDao(db);
    final cacheDao = AudioCacheDao(db);

    final uid = await userDao.insert(
      UsersCompanion.insert(
        username: 'teacher',
        passwordHash: 'none',
        fullName: 'أستاذ أحمد',
        role: const Value('teacher'),
        cloudUserId: const Value('cloud-u1'),
      ),
    );
    final sid = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: 'طالب محلي',
        age: 12,
        phone: '01000000000',
        address: 'القاهرة',
        cloudStudentId: const Value('cloud-s1'),
        cloudLinkId: const Value('link-1'),
      ),
    );
    await draftDao.save(
      'cloud-u1',
      OnlineRecitationDraft(
        clientSubmissionId: 'draft-1',
        ownerCloudUserId: 'cloud-u1',
        attemptNumber: 1,
        recitationType: 'revision',
        selectionMode: 'full_surah',
        selectionMetaJson: '{}',
        segmentsJson: '[]',
        portionLabelAr: 'الفاتحة',
        localAudioPath: '/tmp/a.m4a',
        durationSec: 10,
        sizeBytes: 1024,
        status: 'draft_local',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    final fakeRepo = FakeCloudAuthRepository(
      profile: const OnlineProfile(
        id: 'cloud-u1',
        displayName: 'أستاذ أحمد',
        isTeacher: true,
      ),
      userDao: userDao,
      studentDao: studentDao,
      draftDao: draftDao,
      audioCacheDao: cacheDao,
    );

    final container = ProviderContainer(
      overrides: [cloudAuthRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    await container.read(onlineAuthProvider.notifier).deleteCloudAccount();

    expect(fakeRepo.deleted, isTrue);
    expect(container.read(onlineProfileProvider), isNull);
    expect(container.read(appModeProvider), AppMode.onlineTeacher);

    // Cloud drafts & cloud link columns wiped, but local User and Student rows remain intact!
    expect(await draftDao.listForOwner('cloud-u1'), isEmpty);
    final localUser = await userDao.getById(uid);
    expect(localUser, isNotNull);
    expect(localUser!.cloudUserId, isNull);

    final localStudent = await studentDao.getById(sid);
    expect(localStudent, isNotNull);
    expect(localStudent!.fullName, 'طالب محلي');
    expect(localStudent.cloudStudentId, isNull);
    expect(localStudent.cloudLinkId, isNull);
  });

  testWidgets('DEC-012: onboarding blocks minor submission without guardian consent', (tester) async {
    final fakeRepo = FakeCloudAuthRepository(
      profile: const OnlineProfile(id: 'cloud-s1', displayName: 'طالب'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [cloudAuthRepositoryProvider.overrideWithValue(fakeRepo)],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: OnlineOnboardingScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select Student role and toggle minor self-declaration without checking consent.
    await tester.tap(find.text('طالب (إرسال التسميع الصوتي للمعلم)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الطالب دون سن الرشد (قاصر)'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('حفظ والمتابعة'));
    await tester.tap(find.text('حفظ والمتابعة'));
    await tester.pumpAndSettle();

    expect(find.textContaining('موافقة ولي الأمر'), findsWidgets);
    expect(fakeRepo.profile!.isStudent, isFalse);
  });

  test('AC-3: signed-in user opening app offline retains cached OnlineProfile', () async {
    const store = CachedOnlineSessionStore();
    const cachedTeacher = OnlineProfile(
      id: 'teacher-1',
      displayName: 'الشيخ محمود',
      isTeacher: true,
    );
    await store.saveProfile(cachedTeacher);

    final offlineRepo = FakeCloudAuthRepository(
      currentUidOverride: 'teacher-1',
      fetchError: const AppError.network(),
    );

    final container = ProviderContainer(
      overrides: [cloudAuthRepositoryProvider.overrideWithValue(offlineRepo)],
    );
    addTearDown(container.dispose);

    // Trigger hydration and allow async microtasks to settle.
    container.read(onlineAuthProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final profile = container.read(onlineProfileProvider);
    expect(profile, isNotNull);
    expect(profile!.id, 'teacher-1');
    expect(profile.displayName, 'الشيخ محمود');
    expect(profile.isTeacher, isTrue);
  });

  test('AC-4: AuthError or null profile clears cached session and signs out', () async {
    const store = CachedOnlineSessionStore();
    const cachedStudent = OnlineProfile(
      id: 'student-1',
      displayName: 'أحمد',
      isStudent: true,
    );
    await store.saveProfile(cachedStudent);

    final revokedRepo = FakeCloudAuthRepository(
      currentUidOverride: 'student-1',
      fetchError: const AppError.auth(),
    );

    final container = ProviderContainer(
      overrides: [cloudAuthRepositoryProvider.overrideWithValue(revokedRepo)],
    );
    addTearDown(container.dispose);

    container.read(onlineAuthProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(container.read(onlineProfileProvider), isNull);
    expect(await store.loadProfile(), isNull);
  });

  test('AC-2: signOut clears cached profile, cached student link, and resets AppMode', () async {
    const store = CachedOnlineSessionStore();
    const studentProfile = OnlineProfile(
      id: 'student-2',
      displayName: 'يوسف',
      isStudent: true,
    );
    const activeLink = TeacherStudentLink(
      id: 'link-99',
      teacherId: 'teacher-1',
      studentId: 'student-2',
      status: LinkStatus.active,
      teacherDisplayName: 'الشيخ علي',
    );
    await store.saveProfile(studentProfile);
    await store.saveStudentLink(activeLink);

    final fakeRepo = FakeCloudAuthRepository(profile: studentProfile);
    final container = ProviderContainer(
      overrides: [cloudAuthRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    await container
        .read(appModeProvider.notifier)
        .switchMode(AppMode.onlineStudent, profile: studentProfile);
    expect(container.read(appModeProvider), AppMode.onlineStudent);

    await container.read(onlineAuthProvider.notifier).signOut();

    expect(fakeRepo.signedOut, isTrue);
    expect(container.read(onlineProfileProvider), isNull);
    expect(container.read(appModeProvider), AppMode.onlineTeacher);
    expect(await store.loadProfile(), isNull);
    expect(await store.loadStudentLink('student-2'), isNull);
  });

  test('AC-3: studentActiveLinkProvider falls back to cached active link offline', () async {
    const store = CachedOnlineSessionStore();
    const studentProfile = OnlineProfile(
      id: 'student-3',
      displayName: 'عمر',
      isStudent: true,
    );
    const cachedLink = TeacherStudentLink(
      id: 'link-3',
      teacherId: 'teacher-9',
      studentId: 'student-3',
      status: LinkStatus.active,
      teacherDisplayName: 'الشيخ حسن',
    );
    await store.saveProfile(studentProfile);
    await store.saveStudentLink(cachedLink);

    final offlineAuthRepo = FakeCloudAuthRepository(
      currentUidOverride: 'student-3',
      fetchError: const AppError.network(),
    );
    final offlineRelRepo = _OfflineRelationshipRepository();

    final container = ProviderContainer(
      overrides: [
        cloudAuthRepositoryProvider.overrideWithValue(offlineAuthRepo),
        relationshipRepositoryProvider.overrideWithValue(offlineRelRepo),
      ],
    );
    addTearDown(container.dispose);

    container.read(onlineAuthProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final link = await container.read(studentActiveLinkProvider.future);
    expect(link, isNotNull);
    expect(link!.id, 'link-3');
    expect(link.isActive, isTrue);
    expect(link.teacherDisplayName, 'الشيخ حسن');
  });

  test('RF-1 / AC-3: AuthRetryableFetchException maps to NetworkError and keeps cached session offline', () async {
    final mapped = SupabaseErrorMapper.map(
      AuthRetryableFetchException(message: 'SocketException: Failed host lookup'),
    );
    expect(mapped, isA<NetworkError>());

    const store = CachedOnlineSessionStore();
    const cachedTeacher = OnlineProfile(
      id: 'teacher-offline-jwt',
      displayName: 'الشيخ إبراهيم',
      isTeacher: true,
    );
    await store.saveProfile(cachedTeacher);

    final offlineJwtRepo = FakeCloudAuthRepository(
      currentUidOverride: 'teacher-offline-jwt',
      fetchError: mapped,
    );

    final container = ProviderContainer(
      overrides: [cloudAuthRepositoryProvider.overrideWithValue(offlineJwtRepo)],
    );
    addTearDown(container.dispose);

    container.read(onlineAuthProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final profile = container.read(onlineProfileProvider);
    expect(profile, isNotNull);
    expect(profile!.id, 'teacher-offline-jwt');
    expect(await store.loadProfile(), isNotNull);
  });

  test('AC-6: returning teacher sign-in links local Drift teacher row, caches profile, and refreshes authStateProvider', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final userDao = UserDao(db);
    final repo = SupabaseCloudAuthRepo(
      googleOAuth: _NoOpGoogleOAuthGateway(),
      userDao: userDao,
      studentDao: StudentDao(db),
      draftDao: RecitationDraftDao(db),
      audioCacheDao: AudioCacheDao(db),
    );

    // 1. Fresh DB: ensureLocalTeacherLinked inserts a linked local teacher row.
    expect(await userDao.getAll(), isEmpty);
    await repo.ensureLocalTeacherLinked(
      uid: 'teacher-fresh-1',
      displayName: 'الشيخ عبد الله',
    );
    final inserted = await userDao.getAll();
    expect(inserted, hasLength(1));
    expect(inserted.first.fullName, 'الشيخ عبد الله');
    expect(inserted.first.cloudUserId, 'teacher-fresh-1');

    // 2. Existing local teacher row: ensureLocalTeacherLinked updates cloudUserId without duplicating.
    await repo.ensureLocalTeacherLinked(
      uid: 'teacher-fresh-2',
      displayName: 'الشيخ عبد الله',
    );
    final updated = await userDao.getAll();
    expect(updated, hasLength(1));
    expect(updated.first.cloudUserId, 'teacher-fresh-2');

    // 3. OnlineAuthNotifier.signInWithGoogle caches profile, refreshes authStateProvider, and sets AppMode.
    final freshDb = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(freshDb.close);
    final fakeRepo = FakeCloudAuthRepository(
      profile: const OnlineProfile(
        id: 'teacher-return-1',
        displayName: 'الشيخ مصطفى',
        isTeacher: true,
      ),
      userDao: UserDao(freshDb),
    );

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(freshDb),
        cloudAuthRepositoryProvider.overrideWithValue(fakeRepo),
      ],
    );
    addTearDown(container.dispose);

    // Prime authStateProvider on the empty DB so we prove signInWithGoogle's
    // invalidation refreshes currentUserProvider automatically.
    container.read(authStateProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(currentUserProvider), isNull);

    await container.read(onlineAuthProvider.notifier).signInWithGoogle();
    container.read(authStateProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final cached = await const CachedOnlineSessionStore().loadProfile();
    expect(cached?.id, 'teacher-return-1');
    expect(container.read(currentUserProvider)?.fullName, 'الشيخ مصطفى');
    expect(container.read(appModeProvider), AppMode.onlineTeacher);
  });
}

class _NoOpGoogleOAuthGateway implements GoogleOAuthGateway {
  @override
  Future<GoogleAuthTokens> signIn() async =>
      const GoogleAuthTokens(idToken: 'id', accessToken: 'access');

  @override
  Future<void> signOut() async {}
}

class _OfflineRelationshipRepository implements RelationshipRepository {
  @override
  Future<TeacherStudentLink?> fetchStudentActiveOrPendingLink() async {
    throw const AppError.network();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
