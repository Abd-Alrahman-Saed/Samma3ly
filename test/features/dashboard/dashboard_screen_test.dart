import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran_mobile/features/auth/providers/auth_provider.dart';
import 'package:quran_mobile/features/dashboard/screens/dashboard_screen.dart';
import 'package:quran_mobile/online_providers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ar'));

  testWidgets(
      'صفحة المعلم لا تعرض أقسام الأوفلاين المحذوفة (KPIs، الأهداف، أفضل 5 أوفلاين، آخر الجلسات)',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          onlineProfileProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: DashboardScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('الطلاب'), findsNothing);
    expect(find.text('جلسات اليوم'), findsNothing);
    expect(find.text('جلسات الأسبوع'), findsNothing);
    expect(find.text('نسبة الحضور'), findsNothing);
    expect(find.text('الأهداف النشطة'), findsNothing);
    expect(find.text('التقويم الأسبوعي'), findsNothing);
    expect(find.text('الجداول القادمة'), findsNothing);
    expect(find.text('أفضل 5 طلاب'), findsNothing);
    expect(find.text('آخر الجلسات'), findsNothing);
  });

  testWidgets(
      'يعرض زر تقييم المكالمة المباشرة ويفتح المسار الصحيح عند عدم وجود ملف أونلاين',
      (tester) async {
    String? pushedPath;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Directionality(
            textDirection: TextDirection.rtl,
            child: DashboardScreen(),
          ),
        ),
        GoRoute(
          path: '/online/teacher/live-evaluation',
          builder: (_, state) {
            pushedPath = state.matchedLocation;
            return const Scaffold(body: Text('LIVE_EVAL_TARGET'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          onlineProfileProvider.overrideWithValue(null),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تقييم مكالمة / تسميع لايف'), findsOneWidget);

    await tester.tap(find.text('تقييم مكالمة / تسميع لايف'));
    await tester.pumpAndSettle();

    expect(pushedPath, '/online/teacher/live-evaluation');
    expect(find.text('LIVE_EVAL_TARGET'), findsOneWidget);
  });
}
