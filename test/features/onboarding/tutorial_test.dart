import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/app.dart';
import 'package:quran_mobile/core/router/app_router.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/features/onboarding/data/tutorial_store.dart';
import 'package:quran_mobile/features/onboarding/screens/tutorial_screen.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';

const _student = OnlineProfile(id: 's1', displayName: 'طالب', isStudent: true);
const _teacher = OnlineProfile(id: 't1', displayName: 'معلم', isTeacher: true);
const _dual = OnlineProfile(
  id: 'd1',
  displayName: 'الاثنان',
  isStudent: true,
  isTeacher: true,
);

const _next = Key('tutorial_next_btn');
const _skip = Key('tutorial_skip_btn');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedOnlineSessionStore.clearPreloaded();
    TutorialStore.clearPreloaded();
  });
  tearDown(TutorialStore.clearPreloaded);

  group('TutorialStore', () {
    test('shows nothing until preloaded', () {
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isFalse);
    });

    test('a new device shows it, and seen survives a restart', () async {
      await TutorialStore.preload();
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isTrue);

      await TutorialStore.markSeen(TutorialRole.student, 's1');
      TutorialStore.clearPreloaded();
      await TutorialStore.preload();

      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isFalse);
      expect(TutorialStore.shouldShow(TutorialRole.teacher, 's1'), isTrue);
      expect(TutorialStore.shouldShow(TutorialRole.student, 's2'), isTrue);
    });

    test('an account signed in before the update is not interrupted', () async {
      await TutorialStore.preload(signedInProfile: _student);
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isFalse);
      // A role the account activates later is still new to it.
      expect(TutorialStore.shouldShow(TutorialRole.teacher, 's1'), isTrue);
    });

    test('closing the app mid-tutorial does not mark it seen', () async {
      await TutorialStore.preload();
      TutorialStore.clearPreloaded();
      await TutorialStore.preload(signedInProfile: _student);
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isTrue);
    });
  });

  group('first launch', () {
    for (final (profile, path, home) in [
      (_student, '/tutorial/student', '/student'),
      (_teacher, '/tutorial/teacher', '/'),
    ]) {
      testWidgets('$path: finishing opens $home once', (tester) async {
        await TutorialStore.preload();
        final (router, _) = await _pumpApp(tester, profile);
        expect(_path(router), path);

        for (var i = 0; i < 3; i++) {
          expect(find.text('التالي'), findsOneWidget);
          await tester.tap(find.byKey(_next));
          await tester.pumpAndSettle();
        }
        expect(find.text('ابدأ الآن'), findsOneWidget);
        await tester.tap(find.byKey(_next));
        await tester.pumpAndSettle();

        expect(_path(router), home);
        router.go(home);
        await tester.pumpAndSettle();
        expect(_path(router), home);
      });
    }

    testWidgets('skip opens home', (tester) async {
      await TutorialStore.preload();
      final (router, _) = await _pumpApp(tester, _student);
      await tester.tap(find.byKey(_skip));
      await tester.pumpAndSettle();
      expect(_path(router), '/student');
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isFalse);
    });

    testWidgets('system back opens home', (tester) async {
      await TutorialStore.preload();
      final (router, _) = await _pumpApp(tester, _student);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_path(router), '/student');
      expect(TutorialStore.shouldShow(TutorialRole.student, 's1'), isFalse);
    });

    testWidgets('dual role sees each tutorial on first entry', (tester) async {
      await TutorialStore.preload();
      final (router, container) = await _pumpApp(tester, _dual);
      expect(_path(router), '/tutorial/teacher');
      await tester.tap(find.byKey(_skip));
      await tester.pumpAndSettle();
      expect(_path(router), '/');

      await container
          .read(appModeProvider.notifier)
          .switchMode(AppMode.onlineStudent, profile: _dual);
      await tester.pumpAndSettle();
      expect(_path(container.read(goRouterProvider)), '/tutorial/student');
    });

    testWidgets('a notification link opens its target', (tester) async {
      await TutorialStore.preload();
      final (router, _) = await _pumpApp(tester, _student);
      router.push('/online/notifications');
      await tester.pumpAndSettle();
      expect(_path(router), '/online/notifications');
    });
  });

  group('role access', () {
    testWidgets('a student cannot open the teacher tutorial', (tester) async {
      final (router, _) = await _pumpApp(tester, _student);
      router.go('/tutorial/teacher');
      await tester.pumpAndSettle();
      expect(_path(router), '/student');
    });

    testWidgets('a teacher cannot open the student tutorial', (tester) async {
      final (router, _) = await _pumpApp(tester, _teacher);
      router.go('/tutorial/student');
      await tester.pumpAndSettle();
      expect(_path(router), '/');
    });
  });

  testWidgets('the guide replays it and returns to the guide', (tester) async {
    await TutorialStore.preload(signedInProfile: _student);
    final (router, _) = await _pumpApp(tester, _student);
    router.go('/onboarding?next=studentHome');
    await tester.pumpAndSettle();

    const replay = Key('guide_replay_tutorial_btn');
    await tester.tap(find.byKey(replay));
    await tester.pumpAndSettle();
    expect(_path(router), '/tutorial/student');

    await tester.tap(find.byKey(_skip));
    await tester.pumpAndSettle();
    expect(_path(router), '/onboarding');

    // The teacher tab offers no replay to a student-only account.
    await tester.tap(find.byKey(const Key('guide_tab_teacher')));
    await tester.pumpAndSettle();
    expect(find.byKey(replay), findsNothing);
  });

  for (final role in TutorialRole.values) {
    testWidgets('${role.name} pages fit a small phone with large text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TutorialScreen(role: role, userId: 'u'),
          ),
        ),
      );
      // An overflow or a missing asset fails the test.
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(_next));
        await tester.pumpAndSettle();
      }
      expect(find.text('ابدأ الآن'), findsOneWidget);
    });
  }
}

class _FakeAuthRepo extends Fake implements CloudAuthRepository {
  _FakeAuthRepo(this._profile);

  final OnlineProfile _profile;

  @override
  bool get isConfigured => true;

  @override
  String? get currentUserId => _profile.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(_profile.id);

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => _profile;
}

Future<(GoRouter, ProviderContainer)> _pumpApp(
  WidgetTester tester,
  OnlineProfile profile,
) async {
  final db = openTestDatabase();
  addTearDown(db.close);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      cloudAuthRepositoryProvider.overrideWithValue(_FakeAuthRepo(profile)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return (container.read(goRouterProvider), container);
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;
