import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/smart_notification_preferences.dart';
import '../../../../domain/repositories/online/online_notification_repository.dart';
import '../../../../online_providers.dart';

class SmartNotificationPreferencesState {
  const SmartNotificationPreferencesState({
    this.preferences = const SmartNotificationPreferences(),
    this.loading = false,
    this.saving = false,
    this.loaded = false,
    this.error,
  });

  final SmartNotificationPreferences preferences;
  final bool loading;
  final bool saving;
  final bool loaded;
  final Object? error;

  SmartNotificationPreferencesState copyWith({
    SmartNotificationPreferences? preferences,
    bool? loading,
    bool? saving,
    bool? loaded,
    Object? error,
    bool clearError = false,
  }) {
    return SmartNotificationPreferencesState(
      preferences: preferences ?? this.preferences,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      loaded: loaded ?? this.loaded,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SmartNotificationPreferencesNotifier
    extends StateNotifier<SmartNotificationPreferencesState> {
  SmartNotificationPreferencesNotifier(this._repo)
      : super(const SmartNotificationPreferencesState());

  final OnlineNotificationRepository _repo;

  Future<void> load() async {
    if (!mounted) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final prefs = await _repo.getNotificationPreferences();
      if (!mounted) return;
      state = state.copyWith(
        preferences: prefs,
        loading: false,
        loaded: true,
        clearError: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loading: false, error: e);
    }
  }

  /// Optimistically updates local state and persists via `rpc_update_notification_preferences`.
  /// Reverts on failure and returns `false`.
  Future<bool> save(SmartNotificationPreferences updated) async {
    if (!mounted) return false;
    final previous = state.preferences;
    state = state.copyWith(
      preferences: updated,
      saving: true,
      clearError: true,
    );
    try {
      final persisted = await _repo.updateNotificationPreferences(updated);
      if (!mounted) return true;
      state = state.copyWith(
        preferences: persisted,
        saving: false,
        loaded: true,
        clearError: true,
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        preferences: previous,
        saving: false,
        error: e,
      );
      return false;
    }
  }
}

final smartNotificationPreferencesProvider = StateNotifierProvider.autoDispose<
    SmartNotificationPreferencesNotifier,
    SmartNotificationPreferencesState>((ref) {
  ref.watch(onlineRoleSwitchEpochProvider);
  final repo = ref.watch(onlineNotificationRepositoryProvider);
  return SmartNotificationPreferencesNotifier(repo);
});
