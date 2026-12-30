import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/features/online/auth/providers/app_mode_provider.dart';
import 'package:quran_mobile/features/online/dashboard/providers/swr_helpers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('loadWithSwr returns cached value immediately and updates when fresh arrives',
      () async {
    final networkCompleter = Completer<String>();
    String? latestState;
    String? savedCache;

    final result = await loadWithSwr<String>(
      readCache: () async => 'cached-value',
      fetchFresh: () => networkCompleter.future,
      saveCache: (v) async => savedCache = v,
      onFresh: (v) => latestState = v,
      onError: (_, __) => fail('Should not emit error on success'),
      isActive: () => true,
    );

    expect(result, 'cached-value');
    expect(latestState, isNull);

    networkCompleter.complete('fresh-value');
    await Future<void>.delayed(Duration.zero);

    expect(latestState, 'fresh-value');
    expect(savedCache, 'fresh-value');
  });

  test('loadWithSwr retains cached value silently on transient network error',
      () async {
    var errorReported = false;
    String? updatedState;

    final result = await loadWithSwr<String>(
      readCache: () async => 'cached-value',
      fetchFresh: () async => throw const AppError.network(),
      saveCache: (_) async {},
      onFresh: (v) => updatedState = v,
      onError: (_, __) => errorReported = true,
      isActive: () => true,
    );

    await Future<void>.delayed(Duration.zero);

    expect(result, 'cached-value');
    expect(updatedState, isNull);
    expect(errorReported, isFalse);
  });

  test('loadWithSwr propagates AuthError even when cache exists', () async {
    Object? reportedError;

    final result = await loadWithSwr<String>(
      readCache: () async => 'cached-value',
      fetchFresh: () async => throw const AppError.auth(),
      saveCache: (_) async {},
      onFresh: (_) {},
      onError: (e, _) => reportedError = e,
      isActive: () => true,
    );

    await Future<void>.delayed(Duration.zero);

    expect(result, 'cached-value');
    expect(reportedError, isA<AuthError>());
  });

  test('loadWithSwr ignores late fresh response when provider is inactive',
      () async {
    var active = true;
    final completer = Completer<String>();
    String? updatedState;

    final result = await loadWithSwr<String>(
      readCache: () async => 'cached-value',
      fetchFresh: () => completer.future,
      saveCache: (_) async {},
      onFresh: (v) => updatedState = v,
      onError: (_, __) {},
      isActive: () => active,
    );

    expect(result, 'cached-value');
    active = false;
    completer.complete('stale-fresh');
    await Future<void>.delayed(Duration.zero);

    expect(updatedState, isNull);
  });

  test('AppModeNotifier.preload restores saved student mode synchronously',
      () async {
    AppModeNotifier.clearPreloaded();
    SharedPreferences.setMockInitialValues({
      'samma3ly_active_app_mode_v1': 'online_student',
    });

    await AppModeNotifier.preload();
    expect(AppModeNotifier.preloadedMode, AppMode.onlineStudent);

    AppModeNotifier.clearPreloaded();
  });
}
