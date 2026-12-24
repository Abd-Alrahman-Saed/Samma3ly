// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'student_badge.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BadgeDefinition {
  String get code;
  BadgeKind get kind;
  String get titleAr;
  String get descriptionAr;
  String get iconKey;
  int? get streakThreshold;
  int get sortOrder;

  /// Create a copy of BadgeDefinition
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BadgeDefinitionCopyWith<BadgeDefinition> get copyWith =>
      _$BadgeDefinitionCopyWithImpl<BadgeDefinition>(
          this as BadgeDefinition, _$identity);

  /// Serializes this BadgeDefinition to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BadgeDefinition &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.sortOrder, sortOrder) ||
                other.sortOrder == sortOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, kind, titleAr,
      descriptionAr, iconKey, streakThreshold, sortOrder);

  @override
  String toString() {
    return 'BadgeDefinition(code: $code, kind: $kind, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, sortOrder: $sortOrder)';
  }
}

/// @nodoc
abstract mixin class $BadgeDefinitionCopyWith<$Res> {
  factory $BadgeDefinitionCopyWith(
          BadgeDefinition value, $Res Function(BadgeDefinition) _then) =
      _$BadgeDefinitionCopyWithImpl;
  @useResult
  $Res call(
      {String code,
      BadgeKind kind,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int? streakThreshold,
      int sortOrder});
}

/// @nodoc
class _$BadgeDefinitionCopyWithImpl<$Res>
    implements $BadgeDefinitionCopyWith<$Res> {
  _$BadgeDefinitionCopyWithImpl(this._self, this._then);

  final BadgeDefinition _self;
  final $Res Function(BadgeDefinition) _then;

  /// Create a copy of BadgeDefinition
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? kind = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = freezed,
    Object? sortOrder = null,
  }) {
    return _then(_self.copyWith(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      kind: null == kind
          ? _self.kind
          : kind // ignore: cast_nullable_to_non_nullable
              as BadgeKind,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: freezed == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int?,
      sortOrder: null == sortOrder
          ? _self.sortOrder
          : sortOrder // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [BadgeDefinition].
extension BadgeDefinitionPatterns on BadgeDefinition {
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
    TResult Function(_BadgeDefinition value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition() when $default != null:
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
    TResult Function(_BadgeDefinition value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition():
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
    TResult? Function(_BadgeDefinition value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition() when $default != null:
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
            String code,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            int sortOrder)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition() when $default != null:
        return $default(
            _that.code,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.sortOrder);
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
            String code,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            int sortOrder)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition():
        return $default(
            _that.code,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.sortOrder);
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
            String code,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            int sortOrder)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BadgeDefinition() when $default != null:
        return $default(
            _that.code,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.sortOrder);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _BadgeDefinition implements BadgeDefinition {
  const _BadgeDefinition(
      {required this.code,
      required this.kind,
      required this.titleAr,
      required this.descriptionAr,
      required this.iconKey,
      this.streakThreshold,
      this.sortOrder = 0});
  factory _BadgeDefinition.fromJson(Map<String, dynamic> json) =>
      _$BadgeDefinitionFromJson(json);

  @override
  final String code;
  @override
  final BadgeKind kind;
  @override
  final String titleAr;
  @override
  final String descriptionAr;
  @override
  final String iconKey;
  @override
  final int? streakThreshold;
  @override
  @JsonKey()
  final int sortOrder;

  /// Create a copy of BadgeDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BadgeDefinitionCopyWith<_BadgeDefinition> get copyWith =>
      __$BadgeDefinitionCopyWithImpl<_BadgeDefinition>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$BadgeDefinitionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BadgeDefinition &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.sortOrder, sortOrder) ||
                other.sortOrder == sortOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, kind, titleAr,
      descriptionAr, iconKey, streakThreshold, sortOrder);

  @override
  String toString() {
    return 'BadgeDefinition(code: $code, kind: $kind, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, sortOrder: $sortOrder)';
  }
}

/// @nodoc
abstract mixin class _$BadgeDefinitionCopyWith<$Res>
    implements $BadgeDefinitionCopyWith<$Res> {
  factory _$BadgeDefinitionCopyWith(
          _BadgeDefinition value, $Res Function(_BadgeDefinition) _then) =
      __$BadgeDefinitionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String code,
      BadgeKind kind,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int? streakThreshold,
      int sortOrder});
}

/// @nodoc
class __$BadgeDefinitionCopyWithImpl<$Res>
    implements _$BadgeDefinitionCopyWith<$Res> {
  __$BadgeDefinitionCopyWithImpl(this._self, this._then);

  final _BadgeDefinition _self;
  final $Res Function(_BadgeDefinition) _then;

  /// Create a copy of BadgeDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? code = null,
    Object? kind = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = freezed,
    Object? sortOrder = null,
  }) {
    return _then(_BadgeDefinition(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      kind: null == kind
          ? _self.kind
          : kind // ignore: cast_nullable_to_non_nullable
              as BadgeKind,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: freezed == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int?,
      sortOrder: null == sortOrder
          ? _self.sortOrder
          : sortOrder // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
mixin _$EarnedBadge {
  String get id;
  String get badgeCode;
  BadgeKind get kind;
  String get titleAr;
  String get descriptionAr;
  String get iconKey;
  int? get streakThreshold;
  String? get awardedByName;
  String? get noteAr;
  DateTime get earnedAt;

  /// Create a copy of EarnedBadge
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EarnedBadgeCopyWith<EarnedBadge> get copyWith =>
      _$EarnedBadgeCopyWithImpl<EarnedBadge>(this as EarnedBadge, _$identity);

  /// Serializes this EarnedBadge to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is EarnedBadge &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.badgeCode, badgeCode) ||
                other.badgeCode == badgeCode) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.awardedByName, awardedByName) ||
                other.awardedByName == awardedByName) &&
            (identical(other.noteAr, noteAr) || other.noteAr == noteAr) &&
            (identical(other.earnedAt, earnedAt) ||
                other.earnedAt == earnedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, badgeCode, kind, titleAr,
      descriptionAr, iconKey, streakThreshold, awardedByName, noteAr, earnedAt);

  @override
  String toString() {
    return 'EarnedBadge(id: $id, badgeCode: $badgeCode, kind: $kind, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, awardedByName: $awardedByName, noteAr: $noteAr, earnedAt: $earnedAt)';
  }
}

/// @nodoc
abstract mixin class $EarnedBadgeCopyWith<$Res> {
  factory $EarnedBadgeCopyWith(
          EarnedBadge value, $Res Function(EarnedBadge) _then) =
      _$EarnedBadgeCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String badgeCode,
      BadgeKind kind,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int? streakThreshold,
      String? awardedByName,
      String? noteAr,
      DateTime earnedAt});
}

/// @nodoc
class _$EarnedBadgeCopyWithImpl<$Res> implements $EarnedBadgeCopyWith<$Res> {
  _$EarnedBadgeCopyWithImpl(this._self, this._then);

  final EarnedBadge _self;
  final $Res Function(EarnedBadge) _then;

  /// Create a copy of EarnedBadge
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? badgeCode = null,
    Object? kind = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = freezed,
    Object? awardedByName = freezed,
    Object? noteAr = freezed,
    Object? earnedAt = null,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      badgeCode: null == badgeCode
          ? _self.badgeCode
          : badgeCode // ignore: cast_nullable_to_non_nullable
              as String,
      kind: null == kind
          ? _self.kind
          : kind // ignore: cast_nullable_to_non_nullable
              as BadgeKind,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: freezed == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int?,
      awardedByName: freezed == awardedByName
          ? _self.awardedByName
          : awardedByName // ignore: cast_nullable_to_non_nullable
              as String?,
      noteAr: freezed == noteAr
          ? _self.noteAr
          : noteAr // ignore: cast_nullable_to_non_nullable
              as String?,
      earnedAt: null == earnedAt
          ? _self.earnedAt
          : earnedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// Adds pattern-matching-related methods to [EarnedBadge].
extension EarnedBadgePatterns on EarnedBadge {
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
    TResult Function(_EarnedBadge value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge() when $default != null:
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
    TResult Function(_EarnedBadge value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge():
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
    TResult? Function(_EarnedBadge value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge() when $default != null:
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
            String id,
            String badgeCode,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            String? awardedByName,
            String? noteAr,
            DateTime earnedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge() when $default != null:
        return $default(
            _that.id,
            _that.badgeCode,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.awardedByName,
            _that.noteAr,
            _that.earnedAt);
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
            String id,
            String badgeCode,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            String? awardedByName,
            String? noteAr,
            DateTime earnedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge():
        return $default(
            _that.id,
            _that.badgeCode,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.awardedByName,
            _that.noteAr,
            _that.earnedAt);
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
            String id,
            String badgeCode,
            BadgeKind kind,
            String titleAr,
            String descriptionAr,
            String iconKey,
            int? streakThreshold,
            String? awardedByName,
            String? noteAr,
            DateTime earnedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _EarnedBadge() when $default != null:
        return $default(
            _that.id,
            _that.badgeCode,
            _that.kind,
            _that.titleAr,
            _that.descriptionAr,
            _that.iconKey,
            _that.streakThreshold,
            _that.awardedByName,
            _that.noteAr,
            _that.earnedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _EarnedBadge extends EarnedBadge {
  const _EarnedBadge(
      {required this.id,
      required this.badgeCode,
      required this.kind,
      required this.titleAr,
      required this.descriptionAr,
      required this.iconKey,
      this.streakThreshold,
      this.awardedByName,
      this.noteAr,
      required this.earnedAt})
      : super._();
  factory _EarnedBadge.fromJson(Map<String, dynamic> json) =>
      _$EarnedBadgeFromJson(json);

  @override
  final String id;
  @override
  final String badgeCode;
  @override
  final BadgeKind kind;
  @override
  final String titleAr;
  @override
  final String descriptionAr;
  @override
  final String iconKey;
  @override
  final int? streakThreshold;
  @override
  final String? awardedByName;
  @override
  final String? noteAr;
  @override
  final DateTime earnedAt;

  /// Create a copy of EarnedBadge
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EarnedBadgeCopyWith<_EarnedBadge> get copyWith =>
      __$EarnedBadgeCopyWithImpl<_EarnedBadge>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$EarnedBadgeToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _EarnedBadge &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.badgeCode, badgeCode) ||
                other.badgeCode == badgeCode) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.awardedByName, awardedByName) ||
                other.awardedByName == awardedByName) &&
            (identical(other.noteAr, noteAr) || other.noteAr == noteAr) &&
            (identical(other.earnedAt, earnedAt) ||
                other.earnedAt == earnedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, badgeCode, kind, titleAr,
      descriptionAr, iconKey, streakThreshold, awardedByName, noteAr, earnedAt);

  @override
  String toString() {
    return 'EarnedBadge(id: $id, badgeCode: $badgeCode, kind: $kind, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, awardedByName: $awardedByName, noteAr: $noteAr, earnedAt: $earnedAt)';
  }
}

/// @nodoc
abstract mixin class _$EarnedBadgeCopyWith<$Res>
    implements $EarnedBadgeCopyWith<$Res> {
  factory _$EarnedBadgeCopyWith(
          _EarnedBadge value, $Res Function(_EarnedBadge) _then) =
      __$EarnedBadgeCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String badgeCode,
      BadgeKind kind,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int? streakThreshold,
      String? awardedByName,
      String? noteAr,
      DateTime earnedAt});
}

/// @nodoc
class __$EarnedBadgeCopyWithImpl<$Res> implements _$EarnedBadgeCopyWith<$Res> {
  __$EarnedBadgeCopyWithImpl(this._self, this._then);

  final _EarnedBadge _self;
  final $Res Function(_EarnedBadge) _then;

  /// Create a copy of EarnedBadge
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? badgeCode = null,
    Object? kind = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = freezed,
    Object? awardedByName = freezed,
    Object? noteAr = freezed,
    Object? earnedAt = null,
  }) {
    return _then(_EarnedBadge(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      badgeCode: null == badgeCode
          ? _self.badgeCode
          : badgeCode // ignore: cast_nullable_to_non_nullable
              as String,
      kind: null == kind
          ? _self.kind
          : kind // ignore: cast_nullable_to_non_nullable
              as BadgeKind,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: freezed == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int?,
      awardedByName: freezed == awardedByName
          ? _self.awardedByName
          : awardedByName // ignore: cast_nullable_to_non_nullable
              as String?,
      noteAr: freezed == noteAr
          ? _self.noteAr
          : noteAr // ignore: cast_nullable_to_non_nullable
              as String?,
      earnedAt: null == earnedAt
          ? _self.earnedAt
          : earnedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// @nodoc
mixin _$NextStreakMilestone {
  String get code;
  String get titleAr;
  String get descriptionAr;
  String get iconKey;
  int get streakThreshold;
  int get daysRemaining;

  /// Create a copy of NextStreakMilestone
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NextStreakMilestoneCopyWith<NextStreakMilestone> get copyWith =>
      _$NextStreakMilestoneCopyWithImpl<NextStreakMilestone>(
          this as NextStreakMilestone, _$identity);

  /// Serializes this NextStreakMilestone to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NextStreakMilestone &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.daysRemaining, daysRemaining) ||
                other.daysRemaining == daysRemaining));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, titleAr, descriptionAr,
      iconKey, streakThreshold, daysRemaining);

  @override
  String toString() {
    return 'NextStreakMilestone(code: $code, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, daysRemaining: $daysRemaining)';
  }
}

/// @nodoc
abstract mixin class $NextStreakMilestoneCopyWith<$Res> {
  factory $NextStreakMilestoneCopyWith(
          NextStreakMilestone value, $Res Function(NextStreakMilestone) _then) =
      _$NextStreakMilestoneCopyWithImpl;
  @useResult
  $Res call(
      {String code,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int streakThreshold,
      int daysRemaining});
}

/// @nodoc
class _$NextStreakMilestoneCopyWithImpl<$Res>
    implements $NextStreakMilestoneCopyWith<$Res> {
  _$NextStreakMilestoneCopyWithImpl(this._self, this._then);

  final NextStreakMilestone _self;
  final $Res Function(NextStreakMilestone) _then;

  /// Create a copy of NextStreakMilestone
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = null,
    Object? daysRemaining = null,
  }) {
    return _then(_self.copyWith(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: null == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int,
      daysRemaining: null == daysRemaining
          ? _self.daysRemaining
          : daysRemaining // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [NextStreakMilestone].
extension NextStreakMilestonePatterns on NextStreakMilestone {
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
    TResult Function(_NextStreakMilestone value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone() when $default != null:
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
    TResult Function(_NextStreakMilestone value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone():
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
    TResult? Function(_NextStreakMilestone value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone() when $default != null:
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
    TResult Function(String code, String titleAr, String descriptionAr,
            String iconKey, int streakThreshold, int daysRemaining)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone() when $default != null:
        return $default(_that.code, _that.titleAr, _that.descriptionAr,
            _that.iconKey, _that.streakThreshold, _that.daysRemaining);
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
    TResult Function(String code, String titleAr, String descriptionAr,
            String iconKey, int streakThreshold, int daysRemaining)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone():
        return $default(_that.code, _that.titleAr, _that.descriptionAr,
            _that.iconKey, _that.streakThreshold, _that.daysRemaining);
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
    TResult? Function(String code, String titleAr, String descriptionAr,
            String iconKey, int streakThreshold, int daysRemaining)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NextStreakMilestone() when $default != null:
        return $default(_that.code, _that.titleAr, _that.descriptionAr,
            _that.iconKey, _that.streakThreshold, _that.daysRemaining);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _NextStreakMilestone implements NextStreakMilestone {
  const _NextStreakMilestone(
      {required this.code,
      required this.titleAr,
      required this.descriptionAr,
      required this.iconKey,
      required this.streakThreshold,
      required this.daysRemaining});
  factory _NextStreakMilestone.fromJson(Map<String, dynamic> json) =>
      _$NextStreakMilestoneFromJson(json);

  @override
  final String code;
  @override
  final String titleAr;
  @override
  final String descriptionAr;
  @override
  final String iconKey;
  @override
  final int streakThreshold;
  @override
  final int daysRemaining;

  /// Create a copy of NextStreakMilestone
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$NextStreakMilestoneCopyWith<_NextStreakMilestone> get copyWith =>
      __$NextStreakMilestoneCopyWithImpl<_NextStreakMilestone>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$NextStreakMilestoneToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _NextStreakMilestone &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.descriptionAr, descriptionAr) ||
                other.descriptionAr == descriptionAr) &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.streakThreshold, streakThreshold) ||
                other.streakThreshold == streakThreshold) &&
            (identical(other.daysRemaining, daysRemaining) ||
                other.daysRemaining == daysRemaining));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, titleAr, descriptionAr,
      iconKey, streakThreshold, daysRemaining);

  @override
  String toString() {
    return 'NextStreakMilestone(code: $code, titleAr: $titleAr, descriptionAr: $descriptionAr, iconKey: $iconKey, streakThreshold: $streakThreshold, daysRemaining: $daysRemaining)';
  }
}

/// @nodoc
abstract mixin class _$NextStreakMilestoneCopyWith<$Res>
    implements $NextStreakMilestoneCopyWith<$Res> {
  factory _$NextStreakMilestoneCopyWith(_NextStreakMilestone value,
          $Res Function(_NextStreakMilestone) _then) =
      __$NextStreakMilestoneCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String code,
      String titleAr,
      String descriptionAr,
      String iconKey,
      int streakThreshold,
      int daysRemaining});
}

/// @nodoc
class __$NextStreakMilestoneCopyWithImpl<$Res>
    implements _$NextStreakMilestoneCopyWith<$Res> {
  __$NextStreakMilestoneCopyWithImpl(this._self, this._then);

  final _NextStreakMilestone _self;
  final $Res Function(_NextStreakMilestone) _then;

  /// Create a copy of NextStreakMilestone
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? code = null,
    Object? titleAr = null,
    Object? descriptionAr = null,
    Object? iconKey = null,
    Object? streakThreshold = null,
    Object? daysRemaining = null,
  }) {
    return _then(_NextStreakMilestone(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      descriptionAr: null == descriptionAr
          ? _self.descriptionAr
          : descriptionAr // ignore: cast_nullable_to_non_nullable
              as String,
      iconKey: null == iconKey
          ? _self.iconKey
          : iconKey // ignore: cast_nullable_to_non_nullable
              as String,
      streakThreshold: null == streakThreshold
          ? _self.streakThreshold
          : streakThreshold // ignore: cast_nullable_to_non_nullable
              as int,
      daysRemaining: null == daysRemaining
          ? _self.daysRemaining
          : daysRemaining // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
mixin _$StudentProfileSummary {
  String get studentId;
  String get displayName;
  bool get isFounder;
  String get teacherId;
  String get teacherDisplayName;
  String get linkId;
  int get rank;
  int get totalPeers;
  int get streakDays;
  int get longestStreakDays;
  double? get overallScore;
  int get memorizedJuzCount;
  int get totalEvaluatedCount;
  int get badgeCount;
  NextStreakMilestone? get nextStreakMilestone;
  List<EarnedBadge> get earnedBadges;
  List<BadgeDefinition> get lockedStreakBadges;

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $StudentProfileSummaryCopyWith<StudentProfileSummary> get copyWith =>
      _$StudentProfileSummaryCopyWithImpl<StudentProfileSummary>(
          this as StudentProfileSummary, _$identity);

  /// Serializes this StudentProfileSummary to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is StudentProfileSummary &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.rank, rank) || other.rank == rank) &&
            (identical(other.totalPeers, totalPeers) ||
                other.totalPeers == totalPeers) &&
            (identical(other.streakDays, streakDays) ||
                other.streakDays == streakDays) &&
            (identical(other.longestStreakDays, longestStreakDays) ||
                other.longestStreakDays == longestStreakDays) &&
            (identical(other.overallScore, overallScore) ||
                other.overallScore == overallScore) &&
            (identical(other.memorizedJuzCount, memorizedJuzCount) ||
                other.memorizedJuzCount == memorizedJuzCount) &&
            (identical(other.totalEvaluatedCount, totalEvaluatedCount) ||
                other.totalEvaluatedCount == totalEvaluatedCount) &&
            (identical(other.badgeCount, badgeCount) ||
                other.badgeCount == badgeCount) &&
            (identical(other.nextStreakMilestone, nextStreakMilestone) ||
                other.nextStreakMilestone == nextStreakMilestone) &&
            const DeepCollectionEquality()
                .equals(other.earnedBadges, earnedBadges) &&
            const DeepCollectionEquality()
                .equals(other.lockedStreakBadges, lockedStreakBadges));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      studentId,
      displayName,
      isFounder,
      teacherId,
      teacherDisplayName,
      linkId,
      rank,
      totalPeers,
      streakDays,
      longestStreakDays,
      overallScore,
      memorizedJuzCount,
      totalEvaluatedCount,
      badgeCount,
      nextStreakMilestone,
      const DeepCollectionEquality().hash(earnedBadges),
      const DeepCollectionEquality().hash(lockedStreakBadges));

  @override
  String toString() {
    return 'StudentProfileSummary(studentId: $studentId, displayName: $displayName, isFounder: $isFounder, teacherId: $teacherId, teacherDisplayName: $teacherDisplayName, linkId: $linkId, rank: $rank, totalPeers: $totalPeers, streakDays: $streakDays, longestStreakDays: $longestStreakDays, overallScore: $overallScore, memorizedJuzCount: $memorizedJuzCount, totalEvaluatedCount: $totalEvaluatedCount, badgeCount: $badgeCount, nextStreakMilestone: $nextStreakMilestone, earnedBadges: $earnedBadges, lockedStreakBadges: $lockedStreakBadges)';
  }
}

/// @nodoc
abstract mixin class $StudentProfileSummaryCopyWith<$Res> {
  factory $StudentProfileSummaryCopyWith(StudentProfileSummary value,
          $Res Function(StudentProfileSummary) _then) =
      _$StudentProfileSummaryCopyWithImpl;
  @useResult
  $Res call(
      {String studentId,
      String displayName,
      bool isFounder,
      String teacherId,
      String teacherDisplayName,
      String linkId,
      int rank,
      int totalPeers,
      int streakDays,
      int longestStreakDays,
      double? overallScore,
      int memorizedJuzCount,
      int totalEvaluatedCount,
      int badgeCount,
      NextStreakMilestone? nextStreakMilestone,
      List<EarnedBadge> earnedBadges,
      List<BadgeDefinition> lockedStreakBadges});

  $NextStreakMilestoneCopyWith<$Res>? get nextStreakMilestone;
}

/// @nodoc
class _$StudentProfileSummaryCopyWithImpl<$Res>
    implements $StudentProfileSummaryCopyWith<$Res> {
  _$StudentProfileSummaryCopyWithImpl(this._self, this._then);

  final StudentProfileSummary _self;
  final $Res Function(StudentProfileSummary) _then;

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentId = null,
    Object? displayName = null,
    Object? isFounder = null,
    Object? teacherId = null,
    Object? teacherDisplayName = null,
    Object? linkId = null,
    Object? rank = null,
    Object? totalPeers = null,
    Object? streakDays = null,
    Object? longestStreakDays = null,
    Object? overallScore = freezed,
    Object? memorizedJuzCount = null,
    Object? totalEvaluatedCount = null,
    Object? badgeCount = null,
    Object? nextStreakMilestone = freezed,
    Object? earnedBadges = null,
    Object? lockedStreakBadges = null,
  }) {
    return _then(_self.copyWith(
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherDisplayName: null == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: null == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String,
      rank: null == rank
          ? _self.rank
          : rank // ignore: cast_nullable_to_non_nullable
              as int,
      totalPeers: null == totalPeers
          ? _self.totalPeers
          : totalPeers // ignore: cast_nullable_to_non_nullable
              as int,
      streakDays: null == streakDays
          ? _self.streakDays
          : streakDays // ignore: cast_nullable_to_non_nullable
              as int,
      longestStreakDays: null == longestStreakDays
          ? _self.longestStreakDays
          : longestStreakDays // ignore: cast_nullable_to_non_nullable
              as int,
      overallScore: freezed == overallScore
          ? _self.overallScore
          : overallScore // ignore: cast_nullable_to_non_nullable
              as double?,
      memorizedJuzCount: null == memorizedJuzCount
          ? _self.memorizedJuzCount
          : memorizedJuzCount // ignore: cast_nullable_to_non_nullable
              as int,
      totalEvaluatedCount: null == totalEvaluatedCount
          ? _self.totalEvaluatedCount
          : totalEvaluatedCount // ignore: cast_nullable_to_non_nullable
              as int,
      badgeCount: null == badgeCount
          ? _self.badgeCount
          : badgeCount // ignore: cast_nullable_to_non_nullable
              as int,
      nextStreakMilestone: freezed == nextStreakMilestone
          ? _self.nextStreakMilestone
          : nextStreakMilestone // ignore: cast_nullable_to_non_nullable
              as NextStreakMilestone?,
      earnedBadges: null == earnedBadges
          ? _self.earnedBadges
          : earnedBadges // ignore: cast_nullable_to_non_nullable
              as List<EarnedBadge>,
      lockedStreakBadges: null == lockedStreakBadges
          ? _self.lockedStreakBadges
          : lockedStreakBadges // ignore: cast_nullable_to_non_nullable
              as List<BadgeDefinition>,
    ));
  }

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $NextStreakMilestoneCopyWith<$Res>? get nextStreakMilestone {
    if (_self.nextStreakMilestone == null) {
      return null;
    }

    return $NextStreakMilestoneCopyWith<$Res>(_self.nextStreakMilestone!,
        (value) {
      return _then(_self.copyWith(nextStreakMilestone: value));
    });
  }
}

/// Adds pattern-matching-related methods to [StudentProfileSummary].
extension StudentProfileSummaryPatterns on StudentProfileSummary {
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
    TResult Function(_StudentProfileSummary value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary() when $default != null:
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
    TResult Function(_StudentProfileSummary value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary():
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
    TResult? Function(_StudentProfileSummary value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary() when $default != null:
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
            String studentId,
            String displayName,
            bool isFounder,
            String teacherId,
            String teacherDisplayName,
            String linkId,
            int rank,
            int totalPeers,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount,
            NextStreakMilestone? nextStreakMilestone,
            List<EarnedBadge> earnedBadges,
            List<BadgeDefinition> lockedStreakBadges)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary() when $default != null:
        return $default(
            _that.studentId,
            _that.displayName,
            _that.isFounder,
            _that.teacherId,
            _that.teacherDisplayName,
            _that.linkId,
            _that.rank,
            _that.totalPeers,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount,
            _that.nextStreakMilestone,
            _that.earnedBadges,
            _that.lockedStreakBadges);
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
            String studentId,
            String displayName,
            bool isFounder,
            String teacherId,
            String teacherDisplayName,
            String linkId,
            int rank,
            int totalPeers,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount,
            NextStreakMilestone? nextStreakMilestone,
            List<EarnedBadge> earnedBadges,
            List<BadgeDefinition> lockedStreakBadges)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary():
        return $default(
            _that.studentId,
            _that.displayName,
            _that.isFounder,
            _that.teacherId,
            _that.teacherDisplayName,
            _that.linkId,
            _that.rank,
            _that.totalPeers,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount,
            _that.nextStreakMilestone,
            _that.earnedBadges,
            _that.lockedStreakBadges);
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
            String studentId,
            String displayName,
            bool isFounder,
            String teacherId,
            String teacherDisplayName,
            String linkId,
            int rank,
            int totalPeers,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount,
            NextStreakMilestone? nextStreakMilestone,
            List<EarnedBadge> earnedBadges,
            List<BadgeDefinition> lockedStreakBadges)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StudentProfileSummary() when $default != null:
        return $default(
            _that.studentId,
            _that.displayName,
            _that.isFounder,
            _that.teacherId,
            _that.teacherDisplayName,
            _that.linkId,
            _that.rank,
            _that.totalPeers,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount,
            _that.nextStreakMilestone,
            _that.earnedBadges,
            _that.lockedStreakBadges);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _StudentProfileSummary implements StudentProfileSummary {
  const _StudentProfileSummary(
      {required this.studentId,
      required this.displayName,
      this.isFounder = false,
      required this.teacherId,
      required this.teacherDisplayName,
      required this.linkId,
      this.rank = 0,
      this.totalPeers = 0,
      this.streakDays = 0,
      this.longestStreakDays = 0,
      this.overallScore,
      this.memorizedJuzCount = 0,
      this.totalEvaluatedCount = 0,
      this.badgeCount = 0,
      this.nextStreakMilestone,
      final List<EarnedBadge> earnedBadges = const [],
      final List<BadgeDefinition> lockedStreakBadges = const []})
      : _earnedBadges = earnedBadges,
        _lockedStreakBadges = lockedStreakBadges;
  factory _StudentProfileSummary.fromJson(Map<String, dynamic> json) =>
      _$StudentProfileSummaryFromJson(json);

  @override
  final String studentId;
  @override
  final String displayName;
  @override
  @JsonKey()
  final bool isFounder;
  @override
  final String teacherId;
  @override
  final String teacherDisplayName;
  @override
  final String linkId;
  @override
  @JsonKey()
  final int rank;
  @override
  @JsonKey()
  final int totalPeers;
  @override
  @JsonKey()
  final int streakDays;
  @override
  @JsonKey()
  final int longestStreakDays;
  @override
  final double? overallScore;
  @override
  @JsonKey()
  final int memorizedJuzCount;
  @override
  @JsonKey()
  final int totalEvaluatedCount;
  @override
  @JsonKey()
  final int badgeCount;
  @override
  final NextStreakMilestone? nextStreakMilestone;
  final List<EarnedBadge> _earnedBadges;
  @override
  @JsonKey()
  List<EarnedBadge> get earnedBadges {
    if (_earnedBadges is EqualUnmodifiableListView) return _earnedBadges;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_earnedBadges);
  }

  final List<BadgeDefinition> _lockedStreakBadges;
  @override
  @JsonKey()
  List<BadgeDefinition> get lockedStreakBadges {
    if (_lockedStreakBadges is EqualUnmodifiableListView)
      return _lockedStreakBadges;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_lockedStreakBadges);
  }

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$StudentProfileSummaryCopyWith<_StudentProfileSummary> get copyWith =>
      __$StudentProfileSummaryCopyWithImpl<_StudentProfileSummary>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$StudentProfileSummaryToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _StudentProfileSummary &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.rank, rank) || other.rank == rank) &&
            (identical(other.totalPeers, totalPeers) ||
                other.totalPeers == totalPeers) &&
            (identical(other.streakDays, streakDays) ||
                other.streakDays == streakDays) &&
            (identical(other.longestStreakDays, longestStreakDays) ||
                other.longestStreakDays == longestStreakDays) &&
            (identical(other.overallScore, overallScore) ||
                other.overallScore == overallScore) &&
            (identical(other.memorizedJuzCount, memorizedJuzCount) ||
                other.memorizedJuzCount == memorizedJuzCount) &&
            (identical(other.totalEvaluatedCount, totalEvaluatedCount) ||
                other.totalEvaluatedCount == totalEvaluatedCount) &&
            (identical(other.badgeCount, badgeCount) ||
                other.badgeCount == badgeCount) &&
            (identical(other.nextStreakMilestone, nextStreakMilestone) ||
                other.nextStreakMilestone == nextStreakMilestone) &&
            const DeepCollectionEquality()
                .equals(other._earnedBadges, _earnedBadges) &&
            const DeepCollectionEquality()
                .equals(other._lockedStreakBadges, _lockedStreakBadges));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      studentId,
      displayName,
      isFounder,
      teacherId,
      teacherDisplayName,
      linkId,
      rank,
      totalPeers,
      streakDays,
      longestStreakDays,
      overallScore,
      memorizedJuzCount,
      totalEvaluatedCount,
      badgeCount,
      nextStreakMilestone,
      const DeepCollectionEquality().hash(_earnedBadges),
      const DeepCollectionEquality().hash(_lockedStreakBadges));

  @override
  String toString() {
    return 'StudentProfileSummary(studentId: $studentId, displayName: $displayName, isFounder: $isFounder, teacherId: $teacherId, teacherDisplayName: $teacherDisplayName, linkId: $linkId, rank: $rank, totalPeers: $totalPeers, streakDays: $streakDays, longestStreakDays: $longestStreakDays, overallScore: $overallScore, memorizedJuzCount: $memorizedJuzCount, totalEvaluatedCount: $totalEvaluatedCount, badgeCount: $badgeCount, nextStreakMilestone: $nextStreakMilestone, earnedBadges: $earnedBadges, lockedStreakBadges: $lockedStreakBadges)';
  }
}

/// @nodoc
abstract mixin class _$StudentProfileSummaryCopyWith<$Res>
    implements $StudentProfileSummaryCopyWith<$Res> {
  factory _$StudentProfileSummaryCopyWith(_StudentProfileSummary value,
          $Res Function(_StudentProfileSummary) _then) =
      __$StudentProfileSummaryCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String studentId,
      String displayName,
      bool isFounder,
      String teacherId,
      String teacherDisplayName,
      String linkId,
      int rank,
      int totalPeers,
      int streakDays,
      int longestStreakDays,
      double? overallScore,
      int memorizedJuzCount,
      int totalEvaluatedCount,
      int badgeCount,
      NextStreakMilestone? nextStreakMilestone,
      List<EarnedBadge> earnedBadges,
      List<BadgeDefinition> lockedStreakBadges});

  @override
  $NextStreakMilestoneCopyWith<$Res>? get nextStreakMilestone;
}

/// @nodoc
class __$StudentProfileSummaryCopyWithImpl<$Res>
    implements _$StudentProfileSummaryCopyWith<$Res> {
  __$StudentProfileSummaryCopyWithImpl(this._self, this._then);

  final _StudentProfileSummary _self;
  final $Res Function(_StudentProfileSummary) _then;

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? studentId = null,
    Object? displayName = null,
    Object? isFounder = null,
    Object? teacherId = null,
    Object? teacherDisplayName = null,
    Object? linkId = null,
    Object? rank = null,
    Object? totalPeers = null,
    Object? streakDays = null,
    Object? longestStreakDays = null,
    Object? overallScore = freezed,
    Object? memorizedJuzCount = null,
    Object? totalEvaluatedCount = null,
    Object? badgeCount = null,
    Object? nextStreakMilestone = freezed,
    Object? earnedBadges = null,
    Object? lockedStreakBadges = null,
  }) {
    return _then(_StudentProfileSummary(
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherDisplayName: null == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: null == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String,
      rank: null == rank
          ? _self.rank
          : rank // ignore: cast_nullable_to_non_nullable
              as int,
      totalPeers: null == totalPeers
          ? _self.totalPeers
          : totalPeers // ignore: cast_nullable_to_non_nullable
              as int,
      streakDays: null == streakDays
          ? _self.streakDays
          : streakDays // ignore: cast_nullable_to_non_nullable
              as int,
      longestStreakDays: null == longestStreakDays
          ? _self.longestStreakDays
          : longestStreakDays // ignore: cast_nullable_to_non_nullable
              as int,
      overallScore: freezed == overallScore
          ? _self.overallScore
          : overallScore // ignore: cast_nullable_to_non_nullable
              as double?,
      memorizedJuzCount: null == memorizedJuzCount
          ? _self.memorizedJuzCount
          : memorizedJuzCount // ignore: cast_nullable_to_non_nullable
              as int,
      totalEvaluatedCount: null == totalEvaluatedCount
          ? _self.totalEvaluatedCount
          : totalEvaluatedCount // ignore: cast_nullable_to_non_nullable
              as int,
      badgeCount: null == badgeCount
          ? _self.badgeCount
          : badgeCount // ignore: cast_nullable_to_non_nullable
              as int,
      nextStreakMilestone: freezed == nextStreakMilestone
          ? _self.nextStreakMilestone
          : nextStreakMilestone // ignore: cast_nullable_to_non_nullable
              as NextStreakMilestone?,
      earnedBadges: null == earnedBadges
          ? _self._earnedBadges
          : earnedBadges // ignore: cast_nullable_to_non_nullable
              as List<EarnedBadge>,
      lockedStreakBadges: null == lockedStreakBadges
          ? _self._lockedStreakBadges
          : lockedStreakBadges // ignore: cast_nullable_to_non_nullable
              as List<BadgeDefinition>,
    ));
  }

  /// Create a copy of StudentProfileSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $NextStreakMilestoneCopyWith<$Res>? get nextStreakMilestone {
    if (_self.nextStreakMilestone == null) {
      return null;
    }

    return $NextStreakMilestoneCopyWith<$Res>(_self.nextStreakMilestone!,
        (value) {
      return _then(_self.copyWith(nextStreakMilestone: value));
    });
  }
}

// dart format on
