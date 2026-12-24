import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/app.dart';
import 'package:quran_mobile/core/router/app_router.dart';
import 'package:quran_mobile/data/local/database/app_database.dart';
import 'package:quran_mobile/data/local/database/daos/user_dao.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/test_database.dart';

class _RouterFakeCloudAuthRepo implements CloudAuthRepository {
  _RouterFakeCloudAuthRepo({this.profile});

  OnlineProfile? profile;

  @override
  bool get isConfigured => true;

  @override
  String? get currentUserId => profile?.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(profile?.id);

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => profile;

  @override
  Future<OnlineProfile> signInWithGoogle() async => profile!;

  @override
  Future<void> signOut() async {
    profile = null;
  }

  @override
  Future<void> deleteCloudAccount() async {
    profile = null;
  }

  @override
  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  }) async =>
      profile!;

  @override
  Future<OnlineProfile> updateProfile({
    String? displayName,
    String? phone,
    bool? isTeacher,
    bool? isStudent,
  }) async =>
      profile!;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedOnlineSessionStore.clearPreloaded();
  });

  testWidgets(
    'AC-1: unauthenticated user with pre-existing local Drift teacher row is still routed to /setup',
    (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);

      await UserDao(db).insert(
        UsersCompanion.insert(
          username: 'teacher',
          passwordHash: 'cloud_google',
          fullName: 'معلم محلي سابق',
          role: const Value('teacher'),
        ),
      );

      final fakeRepo = _RouterFakeCloudAuthRepo(profile: null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            cloudAuthRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تسجيل الدخول بحساب جوجل'), findsOneWidget);
      expect(find.text('ابدأ'), findsNothing);
    },
  );

  testWidgets(
    'AC-2: signing out as teacher immediately redirects to /setup even with local Drift data',
    (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);

      await UserDao(db).insert(
        UsersCompanion.insert(
          username: 'teacher',
          passwordHash: 'cloud_google',
          fullName: 'الشيخ عمر',
          role: const Value('teacher'),
          cloudUserId: const Value('teacher-1'),
        ),
      );

      final fakeRepo = _RouterFakeCloudAuthRepo(
        profile: const OnlineProfile(
          id: 'teacher-1',
          displayName: 'الشيخ عمر',
          isTeacher: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially signed in on teacher dashboard.
      expect(
        container.read(goRouterProvider).routerDelegate.currentConfiguration.uri.path,
        '/',
      );

      // Sign out -> must immediately redirect to /setup, keeping local Drift user intact.
      await container.read(onlineAuthProvider.notifier).signOut();
      await tester.pumpAndSettle();

      expect(
        container.read(goRouterProvider).routerDelegate.currentConfiguration.uri.path,
        '/setup',
      );
      expect(find.text('تسجيل الدخول بحساب جوجل'), findsOneWidget);
      expect(await UserDao(db).getAll(), isNotEmpty);
    },
  );

  testWidgets(
    'AC-5a: authenticated user without role is routed to /online/onboarding',
    (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);

      final noRoleRepo = _RouterFakeCloudAuthRepo(
        profile: const OnlineProfile(
          id: 'u-norole',
          displayName: 'مستخدم جديد',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider.overrideWithValue(noRoleRepo),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container
            .read(goRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        '/online/onboarding',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets(
    'AC-5b: student-only user lands on /student and is blocked from teacher routes',
    (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);

      final studentRepo = _RouterFakeCloudAuthRepo(
        profile: const OnlineProfile(
          id: 'u-student',
          displayName: 'طالب',
          isStudent: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider.overrideWithValue(studentRepo),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(goRouterProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/student');

      router.go('/settings');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/student');

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets(
    'AC-5c: teacher-only user lands on / and is blocked from /student/* routes',
    (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);

      final teacherRepo = _RouterFakeCloudAuthRepo(
        profile: const OnlineProfile(
          id: 'u-teacher-only',
          displayName: 'الشيخ كريم',
          isTeacher: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider.overrideWithValue(teacherRepo),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(goRouterProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');

      router.go('/student');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');

      router.go('/student/record');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );

  testWidgets(
    'AC-5d: dual-role user lands on /student or / according to persisted AppMode',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'samma3ly_active_app_mode_v1': 'online_student',
      });

      final db = openTestDatabase();
      addTearDown(db.close);

      final dualRepo = _RouterFakeCloudAuthRepo(
        profile: const OnlineProfile(
          id: 'u-dual',
          displayName: 'معلم وطالب',
          isTeacher: true,
          isStudent: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider.overrideWithValue(dualRepo),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(goRouterProvider).routerDelegate.currentConfiguration.uri.path,
        '/student',
      );

      await container
          .read(appModeProvider.notifier)
          .switchMode(AppMode.onlineTeacher, profile: dualRepo.profile);
      await tester.pumpAndSettle();

      expect(
        container.read(goRouterProvider).routerDelegate.currentConfiguration.uri.path,
        '/',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );
}
