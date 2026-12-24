import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/features/onboarding/screens/onboarding_screen.dart';

void main() {
  group('OnboardingScreen (دليل الاستخدام)', () {
    testWidgets('opens Teacher tab by default for dashboard and covers all new teacher features', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: OnboardingScreen(nextRoute: 'dashboard'),
          ),
        ),
      );

      expect(find.text('دليل استخدام سمَّعلي'), findsOneWidget);
      expect(find.text('دليل المعلم'), findsOneWidget);
      expect(find.text('دليل الطالب'), findsOneWidget);
      expect(find.text('ربط الطلاب وإدارة الحلقات'), findsOneWidget);
      expect(
        find.text('المهام وصندوق التسميعات والملاحظات الصوتية'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('التقييم المباشر للمكالمات الحية (Live)'),
        300,
      );
      expect(
        find.text('التقييم المباشر للمكالمات الحية (Live)'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('ترتيب الحلقة (Leaderboard) وسلاسل المواظبة'),
        300,
      );
      expect(
        find.text('ترتيب الحلقة (Leaderboard) وسلاسل المواظبة'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('الشارات وبورتفوليو إنجازات الطالب'),
        300,
      );
      expect(
        find.text('الشارات وبورتفوليو إنجازات الطالب'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('إشعارات وتذكيرات ذكية على مقاسك'),
        300,
      );
      expect(
        find.text('إشعارات وتذكيرات ذكية على مقاسك'),
        findsOneWidget,
      );
    });

    testWidgets('opens Student tab when nextRoute is studentHome and allows switching tabs', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: OnboardingScreen(nextRoute: 'studentHome'),
          ),
        ),
      );

      expect(find.text('اربط حسابك بمعلمك في ثوانٍ'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('تذكيرات ذكية تحمي الستريك بتاعك'),
        300,
      );
      expect(find.text('تذكيرات ذكية تحمي الستريك بتاعك'), findsOneWidget);

      // Switch to Teacher tab.
      await tester.tap(find.byKey(const Key('guide_tab_teacher')));
      await tester.pumpAndSettle();
      expect(find.text('كل أدوات إدارة حلقتك في مكان واحد'), findsOneWidget);
    });
  });
}
