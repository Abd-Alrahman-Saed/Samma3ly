// Smoke test: boots QuranApp against an in-memory database with no signed-in
// cloud account and verifies the router lands on the Google Sign-In screen
// (/setup) with no offline guest bypass.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/app.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_database.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CachedOnlineSessionStore.clearPreloaded();
  });

  testWidgets('يقلع التطبيق ويوجّه لشاشة تسجيل الدخول بحساب جوجل بدون خيار دخول أوفلاين', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(openTestDatabase())],
        child: const QuranApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرحباً بك'), findsOneWidget);
    expect(find.text('تسجيل الدخول بحساب جوجل'), findsOneWidget);
    expect(find.text('ابدأ'), findsNothing);
  });
}
