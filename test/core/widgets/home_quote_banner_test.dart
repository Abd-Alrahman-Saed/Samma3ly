import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/widgets/home_quote_banner.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/features/dashboard/screens/dashboard_screen.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/features/online/auth/screens/student_shell_screens.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';

class _QuoteFakeAuthRepo implements CloudAuthRepository {
  _QuoteFakeAuthRepo(this.profile);

  final OnlineProfile profile;

  @override
  bool get isConfigured => true;

  @override
  String? get currentUserId => profile.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(profile.id);

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => profile;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedOnlineSessionStore.clearPreloaded();
  });

  testWidgets('AC-7: Student Home displays exact student motivational quote banner', (tester) async {
    const studentProfile = OnlineProfile(
      id: 'student-quote-1',
      displayName: 'بلال',
      isStudent: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cloudAuthRepositoryProvider
              .overrideWithValue(_QuoteFakeAuthRepo(studentProfile)),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StudentHomePlaceholderScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeQuoteBanner), findsOneWidget);
    expect(find.text('داوم ولو آية'), findsOneWidget);
    expect(find.text('كل يوم خطوة، وكل آية أثر.'), findsOneWidget);
  });

  testWidgets('AC-8: Teacher Home displays exact teacher motivational quote banner', (tester) async {
    final db = openTestDatabase();
    addTearDown(db.close);

    const teacherProfile = OnlineProfile(
      id: 'teacher-quote-1',
      displayName: 'الشيخ طارق',
      isTeacher: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cloudAuthRepositoryProvider
              .overrideWithValue(_QuoteFakeAuthRepo(teacherProfile)),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: DashboardScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeQuoteBanner), findsOneWidget);
    expect(find.text('خيركم من تعلّم القرآن وعلّمه'), findsOneWidget);
    expect(find.text('علّم ولو آية'), findsOneWidget);
  });
}
