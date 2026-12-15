import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/online_profile.dart';
import '../../../../online_providers.dart';
import '../../../auth/providers/auth_provider.dart';

class OnlineAuthNotifier extends StateNotifier<AsyncValue<OnlineProfile?>> {
  OnlineAuthNotifier(this._ref) : super(const AsyncValue.data(null)) {
    _hydrate();
  }

  final Ref _ref;

  Future<void> _hydrate() async {
    final repo = _ref.read(cloudAuthRepositoryProvider);
    if (!repo.isConfigured || repo.currentUserId == null) {
      state = const AsyncValue.data(null);
      return;
    }
    state = const AsyncValue.loading();
    try {
      final profile = await repo.fetchCurrentProfile();
      if (!mounted) return;
      state = AsyncValue.data(profile);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<OnlineProfile> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _ref.read(cloudAuthRepositoryProvider).signInWithGoogle();
      if (mounted) {
        state = AsyncValue.data(profile);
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
    if (mounted) {
      state = const AsyncValue.data(null);
      await _ref.read(appModeProvider.notifier).resetToOffline();
    }
  }

  Future<void> deleteCloudAccount() async {
    await _ref.read(cloudAuthRepositoryProvider).deleteCloudAccount();
    if (mounted) {
      state = const AsyncValue.data(null);
      await _ref.read(appModeProvider.notifier).resetToOffline();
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
