// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quota_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuotaStatus {
  int get usedToday;
  int get maxPerDay;
  int get usedLast30Days;
  int get maxPer30Days;
  int get pendingCount;
  int? get maxPending;
  CircuitBreakerState get circuitBreaker;

  /// Create a copy of QuotaStatus
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $QuotaStatusCopyWith<QuotaStatus> get copyWith =>
      _$QuotaStatusCopyWithImpl<QuotaStatus>(this as QuotaStatus, _$identity);

  /// Serializes this QuotaStatus to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is QuotaStatus &&
            (identical(other.usedToday, usedToday) ||
                other.usedToday == usedToday) &&
            (identical(other.maxPerDay, maxPerDay) ||
                other.maxPerDay == maxPerDay) &&
            (identical(other.usedLast30Days, usedLast30Days) ||
                other.usedLast30Days == usedLast30Days) &&
            (identical(other.maxPer30Days, maxPer30Days) ||
                other.maxPer30Days == maxPer30Days) &&
            (identical(other.pendingCount, pendingCount) ||
                other.pendingCount == pendingCount) &&
            (identical(other.maxPending, maxPending) ||
                other.maxPending == maxPending) &&
            (identical(other.circuitBreaker, circuitBreaker) ||
                other.circuitBreaker == circuitBreaker));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, usedToday, maxPerDay,
      usedLast30Days, maxPer30Days, pendingCount, maxPending, circuitBreaker);

  @override
  String toString() {
    return 'QuotaStatus(usedToday: $usedToday, maxPerDay: $maxPerDay, usedLast30Days: $usedLast30Days, maxPer30Days: $maxPer30Days, pendingCount: $pendingCount, maxPending: $maxPending, circuitBreaker: $circuitBreaker)';
  }
}

/// @nodoc
abstract mixin class $QuotaStatusCopyWith<$Res> {
  factory $QuotaStatusCopyWith(
          QuotaStatus value, $Res Function(QuotaStatus) _then) =
      _$QuotaStatusCopyWithImpl;
  @useResult
  $Res call(
      {int usedToday,
      int maxPerDay,
      int usedLast30Days,
      int maxPer30Days,
      int pendingCount,
      int? maxPending,
      CircuitBreakerState circuitBreaker});
}

/// @nodoc
class _$QuotaStatusCopyWithImpl<$Res> implements $QuotaStatusCopyWith<$Res> {
  _$QuotaStatusCopyWithImpl(this._self, this._then);

  final QuotaStatus _self;
  final $Res Function(QuotaStatus) _then;

  /// Create a copy of QuotaStatus
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? usedToday = null,
    Object? maxPerDay = null,
    Object? usedLast30Days = null,
    Object? maxPer30Days = null,
    Object? pendingCount = null,
    Object? maxPending = freezed,
    Object? circuitBreaker = null,
  }) {
    return _then(_self.copyWith(
      usedToday: null == usedToday
          ? _self.usedToday
          : usedToday // ignore: cast_nullable_to_non_nullable
              as int,
      maxPerDay: null == maxPerDay
          ? _self.maxPerDay
          : maxPerDay // ignore: cast_nullable_to_non_nullable
              as int,
      usedLast30Days: null == usedLast30Days
          ? _self.usedLast30Days
          : usedLast30Days // ignore: cast_nullable_to_non_nullable
              as int,
      maxPer30Days: null == maxPer30Days
          ? _self.maxPer30Days
          : maxPer30Days // ignore: cast_nullable_to_non_nullable
              as int,
      pendingCount: null == pendingCount
          ? _self.pendingCount
          : pendingCount // ignore: cast_nullable_to_non_nullable
              as int,
      maxPending: freezed == maxPending
          ? _self.maxPending
          : maxPending // ignore: cast_nullable_to_non_nullable
              as int?,
      circuitBreaker: null == circuitBreaker
          ? _self.circuitBreaker
          : circuitBreaker // ignore: cast_nullable_to_non_nullable
              as CircuitBreakerState,
    ));
  }
}

/// Adds pattern-matching-related methods to [QuotaStatus].
extension QuotaStatusPatterns on QuotaStatus {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_QuotaStatus value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_QuotaStatus value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_QuotaStatus value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            int usedToday,
            int maxPerDay,
            int usedLast30Days,
            int maxPer30Days,
            int pendingCount,
            int? maxPending,
            CircuitBreakerState circuitBreaker)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus() when $default != null:
        return $default(
            _that.usedToday,
            _that.maxPerDay,
            _that.usedLast30Days,
            _that.maxPer30Days,
            _that.pendingCount,
            _that.maxPending,
            _that.circuitBreaker);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            int usedToday,
            int maxPerDay,
            int usedLast30Days,
            int maxPer30Days,
            int pendingCount,
            int? maxPending,
            CircuitBreakerState circuitBreaker)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus():
        return $default(
            _that.usedToday,
            _that.maxPerDay,
            _that.usedLast30Days,
            _that.maxPer30Days,
            _that.pendingCount,
            _that.maxPending,
            _that.circuitBreaker);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            int usedToday,
            int maxPerDay,
            int usedLast30Days,
            int maxPer30Days,
            int pendingCount,
            int? maxPending,
            CircuitBreakerState circuitBreaker)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuotaStatus() when $default != null:
        return $default(
            _that.usedToday,
            _that.maxPerDay,
            _that.usedLast30Days,
            _that.maxPer30Days,
            _that.pendingCount,
            _that.maxPending,
            _that.circuitBreaker);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _QuotaStatus extends QuotaStatus {
  const _QuotaStatus(
      {required this.usedToday,
      required this.maxPerDay,
      required this.usedLast30Days,
      required this.maxPer30Days,
      required this.pendingCount,
      this.maxPending,
      this.circuitBreaker = CircuitBreakerState.normal})
      : super._();
  factory _QuotaStatus.fromJson(Map<String, dynamic> json) =>
      _$QuotaStatusFromJson(json);

  @override
  final int usedToday;
  @override
  final int maxPerDay;
  @override
  final int usedLast30Days;
  @override
  final int maxPer30Days;
  @override
  final int pendingCount;
  @override
  final int? maxPending;
  @override
  @JsonKey()
  final CircuitBreakerState circuitBreaker;

  /// Create a copy of QuotaStatus
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$QuotaStatusCopyWith<_QuotaStatus> get copyWith =>
      __$QuotaStatusCopyWithImpl<_QuotaStatus>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$QuotaStatusToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _QuotaStatus &&
            (identical(other.usedToday, usedToday) ||
                other.usedToday == usedToday) &&
            (identical(other.maxPerDay, maxPerDay) ||
                other.maxPerDay == maxPerDay) &&
            (identical(other.usedLast30Days, usedLast30Days) ||
                other.usedLast30Days == usedLast30Days) &&
            (identical(other.maxPer30Days, maxPer30Days) ||
                other.maxPer30Days == maxPer30Days) &&
            (identical(other.pendingCount, pendingCount) ||
                other.pendingCount == pendingCount) &&
            (identical(other.maxPending, maxPending) ||
                other.maxPending == maxPending) &&
            (identical(other.circuitBreaker, circuitBreaker) ||
                other.circuitBreaker == circuitBreaker));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, usedToday, maxPerDay,
      usedLast30Days, maxPer30Days, pendingCount, maxPending, circuitBreaker);

  @override
  String toString() {
    return 'QuotaStatus(usedToday: $usedToday, maxPerDay: $maxPerDay, usedLast30Days: $usedLast30Days, maxPer30Days: $maxPer30Days, pendingCount: $pendingCount, maxPending: $maxPending, circuitBreaker: $circuitBreaker)';
  }
}

/// @nodoc
abstract mixin class _$QuotaStatusCopyWith<$Res>
    implements $QuotaStatusCopyWith<$Res> {
  factory _$QuotaStatusCopyWith(
          _QuotaStatus value, $Res Function(_QuotaStatus) _then) =
      __$QuotaStatusCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int usedToday,
      int maxPerDay,
      int usedLast30Days,
      int maxPer30Days,
      int pendingCount,
      int? maxPending,
      CircuitBreakerState circuitBreaker});
}

/// @nodoc
class __$QuotaStatusCopyWithImpl<$Res> implements _$QuotaStatusCopyWith<$Res> {
  __$QuotaStatusCopyWithImpl(this._self, this._then);

  final _QuotaStatus _self;
  final $Res Function(_QuotaStatus) _then;

  /// Create a copy of QuotaStatus
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? usedToday = null,
    Object? maxPerDay = null,
    Object? usedLast30Days = null,
    Object? maxPer30Days = null,
    Object? pendingCount = null,
    Object? maxPending = freezed,
    Object? circuitBreaker = null,
  }) {
    return _then(_QuotaStatus(
      usedToday: null == usedToday
          ? _self.usedToday
          : usedToday // ignore: cast_nullable_to_non_nullable
              as int,
      maxPerDay: null == maxPerDay
          ? _self.maxPerDay
          : maxPerDay // ignore: cast_nullable_to_non_nullable
              as int,
      usedLast30Days: null == usedLast30Days
          ? _self.usedLast30Days
          : usedLast30Days // ignore: cast_nullable_to_non_nullable
              as int,
      maxPer30Days: null == maxPer30Days
          ? _self.maxPer30Days
          : maxPer30Days // ignore: cast_nullable_to_non_nullable
              as int,
      pendingCount: null == pendingCount
          ? _self.pendingCount
          : pendingCount // ignore: cast_nullable_to_non_nullable
              as int,
      maxPending: freezed == maxPending
          ? _self.maxPending
          : maxPending // ignore: cast_nullable_to_non_nullable
              as int?,
      circuitBreaker: null == circuitBreaker
          ? _self.circuitBreaker
          : circuitBreaker // ignore: cast_nullable_to_non_nullable
              as CircuitBreakerState,
    ));
  }
}

/// @nodoc
mixin _$OperatorHealth {
  int get totalStorageBytes;
  double get storagePct;
  CircuitBreakerState get circuitBreakerState;
  int get pendingSubmissions;
  DateTime? get lastSweepAt;

  /// Create a copy of OperatorHealth
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OperatorHealthCopyWith<OperatorHealth> get copyWith =>
      _$OperatorHealthCopyWithImpl<OperatorHealth>(
          this as OperatorHealth, _$identity);

  /// Serializes this OperatorHealth to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OperatorHealth &&
            (identical(other.totalStorageBytes, totalStorageBytes) ||
                other.totalStorageBytes == totalStorageBytes) &&
            (identical(other.storagePct, storagePct) ||
                other.storagePct == storagePct) &&
            (identical(other.circuitBreakerState, circuitBreakerState) ||
                other.circuitBreakerState == circuitBreakerState) &&
            (identical(other.pendingSubmissions, pendingSubmissions) ||
                other.pendingSubmissions == pendingSubmissions) &&
            (identical(other.lastSweepAt, lastSweepAt) ||
                other.lastSweepAt == lastSweepAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, totalStorageBytes, storagePct,
      circuitBreakerState, pendingSubmissions, lastSweepAt);

  @override
  String toString() {
    return 'OperatorHealth(totalStorageBytes: $totalStorageBytes, storagePct: $storagePct, circuitBreakerState: $circuitBreakerState, pendingSubmissions: $pendingSubmissions, lastSweepAt: $lastSweepAt)';
  }
}

/// @nodoc
abstract mixin class $OperatorHealthCopyWith<$Res> {
  factory $OperatorHealthCopyWith(
          OperatorHealth value, $Res Function(OperatorHealth) _then) =
      _$OperatorHealthCopyWithImpl;
  @useResult
  $Res call(
      {int totalStorageBytes,
      double storagePct,
      CircuitBreakerState circuitBreakerState,
      int pendingSubmissions,
      DateTime? lastSweepAt});
}

/// @nodoc
class _$OperatorHealthCopyWithImpl<$Res>
    implements $OperatorHealthCopyWith<$Res> {
  _$OperatorHealthCopyWithImpl(this._self, this._then);

  final OperatorHealth _self;
  final $Res Function(OperatorHealth) _then;

  /// Create a copy of OperatorHealth
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalStorageBytes = null,
    Object? storagePct = null,
    Object? circuitBreakerState = null,
    Object? pendingSubmissions = null,
    Object? lastSweepAt = freezed,
  }) {
    return _then(_self.copyWith(
      totalStorageBytes: null == totalStorageBytes
          ? _self.totalStorageBytes
          : totalStorageBytes // ignore: cast_nullable_to_non_nullable
              as int,
      storagePct: null == storagePct
          ? _self.storagePct
          : storagePct // ignore: cast_nullable_to_non_nullable
              as double,
      circuitBreakerState: null == circuitBreakerState
          ? _self.circuitBreakerState
          : circuitBreakerState // ignore: cast_nullable_to_non_nullable
              as CircuitBreakerState,
      pendingSubmissions: null == pendingSubmissions
          ? _self.pendingSubmissions
          : pendingSubmissions // ignore: cast_nullable_to_non_nullable
              as int,
      lastSweepAt: freezed == lastSweepAt
          ? _self.lastSweepAt
          : lastSweepAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [OperatorHealth].
extension OperatorHealthPatterns on OperatorHealth {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_OperatorHealth value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_OperatorHealth value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_OperatorHealth value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            int totalStorageBytes,
            double storagePct,
            CircuitBreakerState circuitBreakerState,
            int pendingSubmissions,
            DateTime? lastSweepAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth() when $default != null:
        return $default(
            _that.totalStorageBytes,
            _that.storagePct,
            _that.circuitBreakerState,
            _that.pendingSubmissions,
            _that.lastSweepAt);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            int totalStorageBytes,
            double storagePct,
            CircuitBreakerState circuitBreakerState,
            int pendingSubmissions,
            DateTime? lastSweepAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth():
        return $default(
            _that.totalStorageBytes,
            _that.storagePct,
            _that.circuitBreakerState,
            _that.pendingSubmissions,
            _that.lastSweepAt);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            int totalStorageBytes,
            double storagePct,
            CircuitBreakerState circuitBreakerState,
            int pendingSubmissions,
            DateTime? lastSweepAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OperatorHealth() when $default != null:
        return $default(
            _that.totalStorageBytes,
            _that.storagePct,
            _that.circuitBreakerState,
            _that.pendingSubmissions,
            _that.lastSweepAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OperatorHealth implements OperatorHealth {
  const _OperatorHealth(
      {required this.totalStorageBytes,
      required this.storagePct,
      required this.circuitBreakerState,
      required this.pendingSubmissions,
      this.lastSweepAt});
  factory _OperatorHealth.fromJson(Map<String, dynamic> json) =>
      _$OperatorHealthFromJson(json);

  @override
  final int totalStorageBytes;
  @override
  final double storagePct;
  @override
  final CircuitBreakerState circuitBreakerState;
  @override
  final int pendingSubmissions;
  @override
  final DateTime? lastSweepAt;

  /// Create a copy of OperatorHealth
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OperatorHealthCopyWith<_OperatorHealth> get copyWith =>
      __$OperatorHealthCopyWithImpl<_OperatorHealth>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OperatorHealthToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OperatorHealth &&
            (identical(other.totalStorageBytes, totalStorageBytes) ||
                other.totalStorageBytes == totalStorageBytes) &&
            (identical(other.storagePct, storagePct) ||
                other.storagePct == storagePct) &&
            (identical(other.circuitBreakerState, circuitBreakerState) ||
                other.circuitBreakerState == circuitBreakerState) &&
            (identical(other.pendingSubmissions, pendingSubmissions) ||
                other.pendingSubmissions == pendingSubmissions) &&
            (identical(other.lastSweepAt, lastSweepAt) ||
                other.lastSweepAt == lastSweepAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, totalStorageBytes, storagePct,
      circuitBreakerState, pendingSubmissions, lastSweepAt);

  @override
  String toString() {
    return 'OperatorHealth(totalStorageBytes: $totalStorageBytes, storagePct: $storagePct, circuitBreakerState: $circuitBreakerState, pendingSubmissions: $pendingSubmissions, lastSweepAt: $lastSweepAt)';
  }
}

/// @nodoc
abstract mixin class _$OperatorHealthCopyWith<$Res>
    implements $OperatorHealthCopyWith<$Res> {
  factory _$OperatorHealthCopyWith(
          _OperatorHealth value, $Res Function(_OperatorHealth) _then) =
      __$OperatorHealthCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int totalStorageBytes,
      double storagePct,
      CircuitBreakerState circuitBreakerState,
      int pendingSubmissions,
      DateTime? lastSweepAt});
}

/// @nodoc
class __$OperatorHealthCopyWithImpl<$Res>
    implements _$OperatorHealthCopyWith<$Res> {
  __$OperatorHealthCopyWithImpl(this._self, this._then);

  final _OperatorHealth _self;
  final $Res Function(_OperatorHealth) _then;

  /// Create a copy of OperatorHealth
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? totalStorageBytes = null,
    Object? storagePct = null,
    Object? circuitBreakerState = null,
    Object? pendingSubmissions = null,
    Object? lastSweepAt = freezed,
  }) {
    return _then(_OperatorHealth(
      totalStorageBytes: null == totalStorageBytes
          ? _self.totalStorageBytes
          : totalStorageBytes // ignore: cast_nullable_to_non_nullable
              as int,
      storagePct: null == storagePct
          ? _self.storagePct
          : storagePct // ignore: cast_nullable_to_non_nullable
              as double,
      circuitBreakerState: null == circuitBreakerState
          ? _self.circuitBreakerState
          : circuitBreakerState // ignore: cast_nullable_to_non_nullable
              as CircuitBreakerState,
      pendingSubmissions: null == pendingSubmissions
          ? _self.pendingSubmissions
          : pendingSubmissions // ignore: cast_nullable_to_non_nullable
              as int,
      lastSweepAt: freezed == lastSweepAt
          ? _self.lastSweepAt
          : lastSweepAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

// dart format on
