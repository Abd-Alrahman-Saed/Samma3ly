import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_mobile/core/services/app_update_service.dart';
import 'package:quran_mobile/core/widgets/app_update_banner.dart';
import 'package:quran_mobile/features/online/settings/app_update_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppVersion & SemVer comparison', () {
    test('AppVersion.current matches pubspec.yaml version cleanly', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
          .firstMatch(pubspec);
      expect(match, isNotNull);
      expect(AppVersion.current, match!.group(1));
    });

    test('isNewerVersion compares major, minor, patch, and pre-release correctly', () {
      expect(AppUpdateService.isNewerVersion('v2.1.1', '2.1.0'), isTrue);
      expect(AppUpdateService.isNewerVersion('2.2.0', '2.1.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('3.0.0', '2.9.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('2.1.0', '2.1.0-beta.1'), isTrue);

      expect(AppUpdateService.isNewerVersion('v2.1.0', '2.1.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('2.0.9', '2.1.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('2.1.0-beta.1', '2.1.0'), isFalse);
      expect(AppUpdateService.isNewerVersion('invalid', '2.1.0'), isFalse);
    });
  });

  group('AppUpdateService GitHub Releases parsing, caching & snooze', () {
    final sampleRelease = {
      'tag_name': 'v2.2.0',
      'name': 'سمَّعلي v2.2.0',
      'html_url': 'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/tag/v2.2.0',
      'body': '<div dir="rtl">\n## مميزات جديدة\n- تحسينات رائعة\n</div>',
      'assets': [
        {
          'name': 'app-release.apk',
          'browser_download_url':
              'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/download/v2.2.0/app-release.apk',
        },
      ],
    };

    test('returns APK download URL and strips HTML wrapper tags', () async {
      var httpCalls = 0;
      final client = MockClient((_) async {
        httpCalls++;
        return http.Response.bytes(
          utf8.encode(jsonEncode(sampleRelease)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final now = DateTime(2026, 12, 25, 12, 0);
      final service = AppUpdateService(
        httpClient: client,
        currentVersion: '2.1.0',
        clock: () => now,
      );

      final info = await service.checkForUpdate();
      expect(info, isNotNull);
      expect(info!.latestVersion, '2.2.0');
      expect(
        info.downloadUrl,
        'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/download/v2.2.0/app-release.apk',
      );
      expect(info.releaseNotes, isNot(contains('<div')));
      expect(info.releaseNotes, contains('تحسينات رائعة'));
      expect(httpCalls, 1);

      // Second call within 6h uses cache (0 extra HTTP calls).
      final cached = await service.checkForUpdate();
      expect(cached?.latestVersion, '2.2.0');
      expect(httpCalls, 1);

      // Snooze hides auto-check, but force=true still surfaces it.
      await service.snoozeVersion('2.2.0');
      expect(await service.checkForUpdate(force: false), isNull);
      expect((await service.checkForUpdate(force: true))?.latestVersion, '2.2.0');
      expect(httpCalls, 2);
    });

    test('returns null when already on latest version or offline', () async {
      final upToDateClient = MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode(sampleRelease)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      final upToDate = AppUpdateService(
        httpClient: upToDateClient,
        currentVersion: '2.2.0',
      );
      expect(await upToDate.checkForUpdate(force: true), isNull);

      final offlineClient = MockClient((_) async => throw Exception('offline'));
      final offline = AppUpdateService(
        httpClient: offlineClient,
        currentVersion: '2.1.0',
      );
      expect(await offline.checkForUpdate(force: true), isNull);
    });
  });

  group('AppUpdateBanner widget', () {
    testWidgets('shows banner when update is available and hides on snooze', (tester) async {
      final client = MockClient((_) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'tag_name': 'v2.2.0',
              'html_url':
                  'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/tag/v2.2.0',
              'body': 'تحسينات جديدة',
              'assets': [
                {
                  'name': 'app-release.apk',
                  'browser_download_url':
                      'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/download/v2.2.0/app-release.apk',
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = AppUpdateService(
        httpClient: client,
        currentVersion: '2.1.0',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appUpdateServiceProvider.overrideWithValue(service),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: AppUpdateBanner()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_update_banner')), findsOneWidget);
      expect(find.textContaining('v2.2.0'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app_update_snooze_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_update_banner')), findsNothing);
    });
  });
}
