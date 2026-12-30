import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../domain/entities/online/online_profile.dart';
import '../../../../online_providers.dart';
import '../../../auth/providers/auth_provider.dart';
import '../data/cached_online_session_store.dart';

class OnlineAuthNotifier extends StateNotifier<AsyncValue<OnlineProfile?>> {
  OnlineAuthNotifier(this._ref) : super(_initialState(_ref)) {
    _hydrate();
  }

  final Ref _ref;

  static AsyncValue<OnlineProfile?> _initialState(Ref ref) {
    final repo = ref.read(cloudAuthRepositoryProvider);
    final preloaded = CachedOnlineSessionStore.preloadedProfile;
    if (repo.isConfigured &&
        repo.currentUserId != null &&
        preloaded != null &&
        preloaded.id == repo.currentUserId) {
      return AsyncValue.data(preloaded);
    }
    if (!repo.isConfigured || repo.currentUserId == null) {
      return const AsyncValue.data(null);
    }
    return const AsyncValue.loading();
  }

  Future<void> _hydrate() async {
    final repo = _ref.read(cloudAuthRepositoryProvider);
    final store = _ref.read(cachedOnlineSessionStoreProvider);

    if (!repo.isConfigured) {
      if (mounted) state = const AsyncValue.data(null);
      return;
    }

    final currentUid = repo.currentUserId;
    if (currentUid == null) {
      await store.clearAll();
      if (mounted) state = const AsyncValue.data(null);
      return;
    }

    final cached = await store.loadProfile();
    final hasMatchingCache = cached != null && cached.id == currentUid;

    if (hasMatchingCache) {
      if (mounted) state = AsyncValue.data(cached);
    } else if (mounted) {
      state = const AsyncValue.loading();
    }

    try {
      final fresh = await repo.fetchCurrentProfile();
      if (!mounted) return;
      if (fresh == null) {
        await store.clearAll();
        if (mounted) state = const AsyncValue.data(null);
        return;
      }
      await store.saveProfile(fresh);
      if (mounted) state = AsyncValue.data(fresh);
    } catch (e, st) {
      if (!mounted) return;
      if (e is AuthError) {
        await store.clearAll();
        if (mounted) state = const AsyncValue.data(null);
        return;
      }
      // Offline / transient network failure: retain the verified local cached
      // profile so signed-in users are never kicked out when offline.
      if (hasMatchingCache) {
        if (mounted) state = AsyncValue.data(cached);
        return;
      }
      state = AsyncValue.error(e, st);
    }
  }

  Future<OnlineProfile> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _ref.read(cloudAuthRepositoryProvider).signInWithGoogle();
      await _ref.read(cachedOnlineSessionStoreProvider).saveProfile(profile);
      if (mounted) {
        state = AsyncValue.data(profile);
        if (profile.isTeacher) {
          _ref.invalidate(authStateProvider);
        }
        if (profile.hasAnyRole) {
          final targetMode = profile.isStudent && !profile.isTeacher
              ? AppMode.onlineStudent
              : AppMode.onlineTeacher;
          await _ref
              .read(appModeProvider.notifier)
              .switchMode(targetMode, profile: profile);
        }
      }
      return profile;
    } catch (e, st) {
      if (mounted) {
        state = AsyncValue.error(e, st);
      }
      rethrow;
    }
  }

  Future<OnlineProfile> completeOnboarding({
    required String displayName,
    required bool isTeacher,
    required bool isStudent,
    required bool isMinorSelfDeclared,
    required bool guardianConsentConfirmed,
  }) async {
    final profile = await _ref.read(cloudAuthRepositoryProvider).completeOnboarding(
          displayName: displayName,
          isTeacher: isTeacher,
          isStudent: isStudent,
          isMinorSelfDeclared: isMinorSelfDeclared,
          guardianConsentConfirmed: guardianConsentConfirmed,
        );
    await _ref.read(cachedOnlineSessionStoreProvider).saveProfile(profile);
    if (mounted) {
      state = AsyncValue.data(profile);
      if (isTeacher) {
        _ref.invalidate(authStateProvider);
      }
      final targetMode = isStudent && !isTeacher
          ? AppMode.onlineStudent
          : AppMode.onlineTeacher;
      await _ref.read(appModeProvider.notifier).switchMode(targetMode, profile: profile);
    }
    return profile;
  }

  Future<OnlineProfile> updateProfileDetails({
    required String displayName,
    String? phone,
  }) async {
    final profile = await _ref.read(cloudAuthRepositoryProvider).updateProfile(
          displayName: displayName,
          phone: phone,
        );
    await _ref.read(cachedOnlineSessionStoreProvider).saveProfile(profile);
    if (mounted) {
      state = AsyncValue.data(profile);
    }
    return profile;
  }

  Future<OnlineProfile> activateSecondRole({
    bool? isTeacher,
    bool? isStudent,
  }) async {
    final profile = await _ref.read(cloudAuthRepositoryProvider).updateProfile(
          isTeacher: isTeacher,
          isStudent: isStudent,
        );
    await _ref.read(cachedOnlineSessionStoreProvider).saveProfile(profile);
    if (mounted) {
      state = AsyncValue.data(profile);
      if (isTeacher == true) {
        _ref.invalidate(authStateProvider);
      }
    }
    return profile;
  }

  Future<void> signOut() async {
    await _ref.read(cloudAuthRepositoryProvider).signOut();
    await _ref.read(cachedOnlineSessionStoreProvider).clearAll();
    await _ref.read(homeSnapshotCacheProvider).clearAll();
    if (mounted) {
      state = const AsyncValue.data(null);
      await _ref.read(appModeProvider.notifier).reset();
    }
  }

  Future<void> deleteCloudAccount() async {
    await _ref.read(cloudAuthRepositoryProvider).deleteCloudAccount();
    await _ref.read(cachedOnlineSessionStoreProvider).clearAll();
    await _ref.read(homeSnapshotCacheProvider).clearAll();
    if (mounted) {
      state = const AsyncValue.data(null);
      await _ref.read(appModeProvider.notifier).reset();
    }
  }
}

final onlineAuthProvider =
    StateNotifierProvider<OnlineAuthNotifier, AsyncValue<OnlineProfile?>>(
  (ref) => OnlineAuthNotifier(ref),
);

final onlineProfileProvider = Provider<OnlineProfile?>(
  (ref) => ref.watch(onlineAuthProvider).valueOrNull,
);
