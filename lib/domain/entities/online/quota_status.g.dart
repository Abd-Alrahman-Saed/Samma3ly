// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quota_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuotaStatus _$QuotaStatusFromJson(Map<String, dynamic> json) => _QuotaStatus(
      usedToday: (json['usedToday'] as num).toInt(),
      maxPerDay: (json['maxPerDay'] as num).toInt(),
      usedLast30Days: (json['usedLast30Days'] as num).toInt(),
      maxPer30Days: (json['maxPer30Days'] as num).toInt(),
      pendingCount: (json['pendingCount'] as num).toInt(),
      maxPending: (json['maxPending'] as num?)?.toInt(),
      circuitBreaker: $enumDecodeNullable(
              _$CircuitBreakerStateEnumMap, json['circuitBreaker']) ??
          CircuitBreakerState.normal,
    );

Map<String, dynamic> _$QuotaStatusToJson(_QuotaStatus instance) =>
    <String, dynamic>{
      'usedToday': instance.usedToday,
      'maxPerDay': instance.maxPerDay,
      'usedLast30Days': instance.usedLast30Days,
      'maxPer30Days': instance.maxPer30Days,
      'pendingCount': instance.pendingCount,
      'maxPending': instance.maxPending,
      'circuitBreaker': _$CircuitBreakerStateEnumMap[instance.circuitBreaker]!,
    };

const _$CircuitBreakerStateEnumMap = {
  CircuitBreakerState.normal: 'normal',
  CircuitBreakerState.warning: 'warning',
  CircuitBreakerState.paused: 'paused',
};

_OperatorHealth _$OperatorHealthFromJson(Map<String, dynamic> json) =>
    _OperatorHealth(
      totalStorageBytes: (json['totalStorageBytes'] as num).toInt(),
      storagePct: (json['storagePct'] as num).toDouble(),
      circuitBreakerState: $enumDecode(
          _$CircuitBreakerStateEnumMap, json['circuitBreakerState']),
      pendingSubmissions: (json['pendingSubmissions'] as num).toInt(),
      lastSweepAt: json['lastSweepAt'] == null
          ? null
          : DateTime.parse(json['lastSweepAt'] as String),
    );

Map<String, dynamic> _$OperatorHealthToJson(_OperatorHealth instance) =>
    <String, dynamic>{
      'totalStorageBytes': instance.totalStorageBytes,
      'storagePct': instance.storagePct,
      'circuitBreakerState':
          _$CircuitBreakerStateEnumMap[instance.circuitBreakerState]!,
      'pendingSubmissions': instance.pendingSubmissions,
      'lastSweepAt': instance.lastSweepAt?.toIso8601String(),
    };
