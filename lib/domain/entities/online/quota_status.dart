import 'package:freezed_annotation/freezed_annotation.dart';

part 'quota_status.freezed.dart';
part 'quota_status.g.dart';

enum CircuitBreakerState {
  @JsonValue('normal')
  normal,
  @JsonValue('warning')
  warning,
  @JsonValue('paused')
  paused,
}

@freezed
abstract class QuotaStatus with _$QuotaStatus {
  const factory QuotaStatus({
    required int usedToday,
    required int maxPerDay,
    required int usedLast30Days,
    required int maxPer30Days,
    required int pendingCount,
    required int maxPending,
    @Default(CircuitBreakerState.normal) CircuitBreakerState circuitBreaker,
  }) = _QuotaStatus;

  const QuotaStatus._();

  bool get canSubmit =>
      circuitBreaker != CircuitBreakerState.paused &&
      usedToday < maxPerDay &&
      usedLast30Days < maxPer30Days &&
      pendingCount < maxPending;

  factory QuotaStatus.fromJson(Map<String, dynamic> json) =>
      _$QuotaStatusFromJson(json);
}

@freezed
abstract class OperatorHealth with _$OperatorHealth {
  const factory OperatorHealth({
    required int totalStorageBytes,
    required double storagePct,
    required CircuitBreakerState circuitBreakerState,
    required int pendingSubmissions,
    DateTime? lastSweepAt,
  }) = _OperatorHealth;

  factory OperatorHealth.fromJson(Map<String, dynamic> json) =>
      _$OperatorHealthFromJson(json);
}
