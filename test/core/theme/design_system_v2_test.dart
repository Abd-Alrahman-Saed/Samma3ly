import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/theme/app_theme.dart';
import 'package:quran_mobile/core/utils/grade_utils.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/core/widgets/score_display.dart';
import 'package:quran_mobile/domain/entities/dashboard_data.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/features/online/auth/providers/app_mode_provider.dart';
import 'package:quran_mobile/features/online/auth/providers/online_auth_provider.dart';
import 'package:quran_mobile/features/reports/widgets/attendance_trend_chart.dart';

class _FixedAppModeNotifier extends AppModeNotifier {
  _FixedAppModeNotifier(super.ref, AppMode initial) {
    state = initial;
  }
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('ar');
  });

  group('AC-1: AppTheme & GradeUtils Design System v2 tokens', () {
    test('AppTheme.light configures brand Emerald FAB, SegmentedButton, Chip, and Cairo titleMedium', () {
      final theme = AppTheme.light;

      expect(theme.floatingActionButtonTheme.backgroundColor, AppColors.primary);
      expect(theme.floatingActionButtonTheme.foregroundColor, AppColors.onPrimary);
      expect(theme.chipTheme.selectedColor, AppColors.primarySoft);

      // Dropdowns and inputs inherit titleMedium — must stay Cairo (no Reem Kufi leak).
      expect(theme.textTheme.titleMedium?.fontFamily, 'Cairo');

      final segBgSelected = theme.segmentedButtonTheme.style?.backgroundColor
          ?.resolve({WidgetState.selected});
      final segFgSelected = theme.segmentedButtonTheme.style?.foregroundColor
          ?.resolve({WidgetState.selected});
      expect(segBgSelected, AppColors.primary);
      expect(segFgSelected, AppColors.onPrimary);
    });

    test('GradeUtils maps scores to harmonious Emerald/Gold/Terracotta palette', () {
      expect(GradeUtils.colorForScore(9.5), '#1B5E4A');
      expect(GradeUtils.colorForScore(8.2), '#2F8F5B');
      expect(GradeUtils.colorForScore(7.0), '#96731A');
      expect(GradeUtils.colorForScore(5.5), '#B45309');
      expect(GradeUtils.colorForScore(4.0), '#C0392B');

      expect(GradeUtils.bgColorForScore(9.0), '#E8F3EE');
      expect(GradeUtils.bgColorForScore(7.0), '#FBF3DD');
      expect(GradeUtils.bgColorForScore(5.5), '#FEF3C7');
      expect(GradeUtils.bgColorForScore(3.0), '#FBEAE7');
    });

    testWidgets('ScoreDisplay(pill: true) renders soft-tinted pill badge', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: ScoreDisplay(score: 9.2, pill: true),
            ),
          ),
        ),
      );

      expect(find.text('9.2/10'), findsOneWidget);
      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, ScoreDisplay.bgColorFor(9.2));
    });
  });

  group('AC-2: ModeSwitcherBar compact header pill', () {
    const dualProfile = OnlineProfile(
      id: 'u-dual',
      displayName: 'معلم وطالب',
      isTeacher: true,
      isStudent: true,
    );
    const singleProfile = OnlineProfile(
      id: 'u-single',
      displayName: 'طالب فقط',
      isTeacher: false,
      isStudent: true,
    );

    testWidgets('renders compact teacher pill for dual-role user in teacher mode', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineProfileProvider.overrideWithValue(dualProfile),
            appModeProvider.overrideWith(
              (ref) => _FixedAppModeNotifier(ref, AppMode.onlineTeacher),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: ModeSwitcherBar(compact: true),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('معلم'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('التبديل لوضع الطالب')),
        findsOneWidget,
      );
    });

    testWidgets('renders compact student pill for dual-role user in student mode', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineProfileProvider.overrideWithValue(dualProfile),
            appModeProvider.overrideWith(
              (ref) => _FixedAppModeNotifier(ref, AppMode.onlineStudent),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: ModeSwitcherBar(compact: true),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('طالب'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('التبديل لوضع المعلم')),
        findsOneWidget,
      );
    });

    testWidgets('hides completely for single-role user', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineProfileProvider.overrideWithValue(singleProfile),
            appModeProvider.overrideWith(
              (ref) => _FixedAppModeNotifier(ref, AppMode.onlineStudent),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ModeSwitcherBar(compact: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('طالب'), findsNothing);
      expect(find.text('معلم'), findsNothing);
    });
  });

  group('AC-4: AttendanceTrendChart Arabic labels, percentages & gridlines', () {
    testWidgets('renders readable Arabic weekday names, percentage labels, and gridlines', (tester) async {
      // Saturday 2026-12-19 through Friday 2026-12-25.
      final week = List.generate(
        7,
        (i) => WeeklyAttendanceData(
          date: DateTime(2026, 12, 19 + i),
          percent: i == 0 ? 0 : (50 + i * 5).toDouble(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: AttendanceTrendChart(data: week),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('سبت'), findsOneWidget);
      expect(find.text('أحد'), findsOneWidget);
      expect(find.text('اثنين'), findsOneWidget);
      expect(find.text('ثلاثاء'), findsOneWidget);
      expect(find.text('أربعاء'), findsOneWidget);
      expect(find.text('خميس'), findsOneWidget);
      expect(find.text('جمعة'), findsOneWidget);
      expect(find.text('55%'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      // 3 horizontal reference gridlines (0%, 50%, 100%).
      expect(find.byType(Divider), findsNWidgets(3));
    });
  });
}
