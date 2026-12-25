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
      final match =
          RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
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

  group('AppUpdateService cooldown, timeout, and resilient cache retention', () {
    final sampleRelease = {
      'tag_name': 'v2.2.0',
      'name': 'سمَّعلي v2.2.0',
      'html_url':
          'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/tag/v2.2.0',
      'body': '<div dir="rtl">\n## مميزات جديدة\n- تحسينات رائعة\n</div>',
      'assets': [
        {
          'name': 'app-release.apk',
          'browser_download_url':
              'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/download/v2.2.0/app-release.apk',
        },
      ],
    };

    test('enforces 5-minute cooldown and 6-second timeout defaults', () {
      expect(AppUpdateService.autoCheckInterval, const Duration(minutes: 5));
      expect(AppUpdateService.httpTimeout, const Duration(seconds: 6));
    });

    test('uses 5-minute cache cooldown and re-checks after cooldown expires', () async {
      var httpCalls = 0;
      final client = MockClient((_) async {
        httpCalls++;
        return http.Response.bytes(
          utf8.encode(jsonEncode(sampleRelease)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      var now = DateTime(2026, 12, 25, 12, 0);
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

      // Within 5-minute cooldown: uses cache (0 extra HTTP calls).
      now = now.add(const Duration(minutes: 4, seconds: 59));
      final cached = await service.checkForUpdate();
      expect(cached?.latestVersion, '2.2.0');
      expect(httpCalls, 1);

      // After 5 minutes: performs a fresh HTTP check.
      now = now.add(const Duration(seconds: 2));
      final refreshed = await service.checkForUpdate();
      expect(refreshed?.latestVersion, '2.2.0');
      expect(httpCalls, 2);

      // Backward device clock jump does not pin the cooldown cache.
      now = now.subtract(const Duration(minutes: 10));
      final afterClockJump = await service.checkForUpdate();
      expect(afterClockJump?.latestVersion, '2.2.0');
      expect(httpCalls, 3);
    });

    test('retains cached newer update silently on offline, HTTP 403/500, and timeout failures', () async {
      var mode = 'ok';
      final client = MockClient((_) async {
        if (mode == 'ok') {
          return http.Response.bytes(
            utf8.encode(jsonEncode(sampleRelease)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (mode == 'rate_limit') {
          return http.Response('{"message":"API rate limit exceeded"}', 403);
        }
        if (mode == 'server_error') {
          return http.Response('Internal Server Error', 500);
        }
        if (mode == 'timeout') {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response('{}', 200);
        }
        throw const SocketException('No Internet');
      });

      var now = DateTime(2026, 12, 25, 12, 0);
      final service = AppUpdateService(
        httpClient: client,
        currentVersion: '2.1.0',
        clock: () => now,
        requestTimeout: const Duration(milliseconds: 50),
      );

      // Seed cache with a successful discovery.
      final initial = await service.checkForUpdate();
      expect(initial?.latestVersion, '2.2.0');

      // Advance past cooldown and fail with 403, 500, timeout, and offline.
      for (final failureMode in ['rate_limit', 'server_error', 'timeout', 'offline']) {
        mode = failureMode;
        now = now.add(const Duration(minutes: 6));
        final retained = await service.checkForUpdate();
        expect(
          retained?.latestVersion,
          '2.2.0',
          reason: 'Cached update must be retained on $failureMode',
        );
      }
    });

    test('returns null silently when already on latest version or offline with no cache', () async {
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

      SharedPreferences.setMockInitialValues({});
      final offlineClient = MockClient((_) async => throw Exception('offline'));
      final offline = AppUpdateService(
        httpClient: offlineClient,
        currentVersion: '2.1.0',
      );
      expect(await offline.checkForUpdate(force: true), isNull);

      SharedPreferences.setMockInitialValues({});
      final timeoutClient = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });
      final timedOut = AppUpdateService(
        httpClient: timeoutClient,
        currentVersion: '2.1.0',
        requestTimeout: const Duration(milliseconds: 50),
      );
      expect(await timedOut.checkForUpdate(force: true), isNull);
    });
  });

  group('AppUpdateBanner widget', () {
    testWidgets('shows persistent banner with "حدّث الآن" and no snooze/close button', (tester) async {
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
      expect(find.text('حدّث الآن'), findsOneWidget);
      expect(find.byKey(const Key('app_update_snooze_btn')), findsNothing);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
    });

    testWidgets('disappears once installed version is up to date', (tester) async {
      final client = MockClient((_) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'tag_name': 'v2.2.0',
              'html_url':
                  'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/tag/v2.2.0',
              'body': 'تحسينات جديدة',
              'assets': [],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = AppUpdateService(
        httpClient: client,
        currentVersion: '2.2.0',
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

      expect(find.byKey(const Key('app_update_banner')), findsNothing);
    });
  });
}
