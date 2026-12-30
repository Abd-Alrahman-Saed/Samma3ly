import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';

/// Executes a Cache-First / Stale-While-Revalidate load inside an [AsyncNotifier]
/// or [AutoDisposeAsyncNotifier].
///
/// - If cached data exists, it is returned immediately so the UI renders with
///   zero spinner, while [fetchFresh] runs in the background.
/// - When [fetchFresh] succeeds, [saveCache] persists the fresh snapshot and
///   [onFresh] updates notifier state (only if the current build is still live).
/// - If [fetchFresh] fails with an [AuthError], [onError] propagates it.
///   Any other transient/network error while cached data is displayed is
///   suppressed so the user keeps seeing the last valid snapshot.
/// - If no cache exists, [fetchFresh] is awaited directly.
Future<T> loadWithSwr<T>({
  required Future<T?> Function() readCache,
  required Future<T> Function() fetchFresh,
  required Future<void> Function(T value) saveCache,
  required void Function(T value) onFresh,
  required void Function(Object error, StackTrace stackTrace) onError,
  required bool Function() isActive,
  T? preloaded,
}) async {
  final cached = preloaded ?? await readCache();
  if (cached != null) {
    unawaited(() async {
      try {
        final fresh = await fetchFresh();
        await saveCache(fresh);
        if (isActive()) {
          onFresh(fresh);
        }
      } catch (e, st) {
        if (!isActive()) return;
        if (e is AuthError) {
          onError(e, st);
        }
        // Transient/network error: retain cached snapshot silently.
      }
    }());
    return cached;
  }

  final fresh = await fetchFresh();
  await saveCache(fresh);
  return fresh;
}
