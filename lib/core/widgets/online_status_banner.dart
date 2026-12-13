import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/online/quota_status.dart';
import '../../domain/services/online/audio_retention_formatter.dart';
import '../theme/app_colors.dart';

/// Concise Arabic status banner for online screens (`T-031`, `FR-059`, `FR-063`).
///
/// Displays:
/// - Offline connectivity notice when the device has no network interface.
/// - Cloud circuit-breaker warning/paused notice when [circuitBreakerState]
///   is elevated (`warning` or `paused`).
/// - Custom outage message when [outageMessage] is supplied.
///
/// Always degrades safely when platform connectivity channels are unavailable
/// (e.g. in widget tests).
class OnlineStatusBanner extends StatefulWidget {
  const OnlineStatusBanner({
    super.key,
    this.circuitBreakerState,
    this.outageMessage,
    this.isOfflineOverride,
  });

  final CircuitBreakerState? circuitBreakerState;
  final String? outageMessage;
  final bool? isOfflineOverride;

  @override
  State<OnlineStatusBanner> createState() => _OnlineStatusBannerState();
}

class _OnlineStatusBannerState extends State<OnlineStatusBanner> {
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    if (widget.isOfflineOverride == null) {
      _initConnectivity();
    }
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivity = Connectivity();
      final initial = await connectivity.checkConnectivity();
      if (mounted) {
        setState(() => _isOffline = _allNone(initial));
      }
      _sub = connectivity.onConnectivityChanged.listen((results) {
        if (mounted) {
          setState(() => _isOffline = _allNone(results));
        }
      });
    } catch (_) {
      // Safe fallback when platform channel is absent in tests.
    }
  }

  static bool _allNone(List<ConnectivityResult> results) {
    return results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final offline = widget.isOfflineOverride ?? _isOffline;
    final cb = widget.circuitBreakerState;

    String? message;
    Color bg = const Color(0xFFFFF8E1);
    Color border = const Color(0xFFFFE082);
    IconData icon = Icons.info_outline;

    if (offline) {
      message =
          'لا يوجد اتصال بالإنترنت حالياً. يعمل الوضع الأوفلاين ومسوداتك المحلية بالكامل.';
      bg = const Color(0xFFFFF3E0);
      border = const Color(0xFFFFCC80);
      icon = Icons.wifi_off_rounded;
    } else if (widget.outageMessage != null &&
        widget.outageMessage!.trim().isNotEmpty) {
      message = widget.outageMessage!.trim();
      bg = const Color(0xFFFFEBEE);
      border = const Color(0xFFEF9A9A);
      icon = Icons.cloud_off_rounded;
    } else if (cb != null && cb != CircuitBreakerState.normal) {
      message = AudioRetentionFormatter.formatCircuitBreakerBanner(cb);
      if (cb == CircuitBreakerState.paused) {
        bg = const Color(0xFFFFEBEE);
        border = const Color(0xFFEF9A9A);
        icon = Icons.pause_circle_outline_rounded;
      } else {
        icon = Icons.warning_amber_rounded;
      }
    }

    if (message == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
