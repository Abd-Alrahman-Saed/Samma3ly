import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/app_update_service.dart';

class AppUpdateState {
  const AppUpdateState({
    this.availableUpdate,
    this.checking = false,
  });

  final AppUpdateInfo? availableUpdate;
  final bool checking;

  AppUpdateState copyWith({
    AppUpdateInfo? availableUpdate,
    bool clearUpdate = false,
    bool? checking,
  }) {
    return AppUpdateState(
      availableUpdate:
          clearUpdate ? null : (availableUpdate ?? this.availableUpdate),
      checking: checking ?? this.checking,
    );
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (ref) => AppUpdateService(),
);

class AppUpdateNotifier extends StateNotifier<AppUpdateState> {
  AppUpdateNotifier(this._service) : super(const AppUpdateState()) {
    // Run a single quiet cached check on startup.
    checkForUpdate(force: false);
  }

  final AppUpdateService _service;

  Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    if (!mounted) return null;
    state = state.copyWith(checking: true);
    final info = await _service.checkForUpdate(force: force);
    if (!mounted) return info;
    state = state.copyWith(
      availableUpdate: info,
      clearUpdate: info == null,
      checking: false,
    );
    return info;
  }

  Future<void> snoozeCurrent() async {
    final current = state.availableUpdate;
    if (current == null) return;
    await _service.snoozeVersion(current.latestVersion);
    if (!mounted) return;
    state = state.copyWith(clearUpdate: true);
  }
}

final appUpdateProvider =
    StateNotifierProvider<AppUpdateNotifier, AppUpdateState>(
  (ref) => AppUpdateNotifier(ref.watch(appUpdateServiceProvider)),
);
