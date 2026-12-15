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
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/features/online/auth/screens/online_onboarding_screen.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCloudAuthRepository implements CloudAuthRepository {
  FakeCloudAuthRepository({
    this.profile,
    this.configured = true,
    this.userDao,
    this.studentDao,
    this.draftDao,
    this.audioCacheDao,
  });

  OnlineProfile? profile;
  final bool configured;
  final UserDao? userDao;
  final StudentDao? studentDao;
  final RecitationDraftDao? draftDao;
  final AudioCacheDao? audioCacheDao;
  bool signedOut = false;
  bool deleted = false;

  @override
  bool get isConfigured => configured;

  @override
  String? get currentUserId => profile?.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(profile?.id);

  @override
  Future<OnlineProfile> signInWithGoogle() async {
    profile ??= const OnlineProfile(id: 'cloud-u1', displayName: 'معلم تجريبي');
    return profile!;
  }

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => profile;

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
    expect(container.read(appModeProvider), AppMode.offlineTeacher);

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
}
