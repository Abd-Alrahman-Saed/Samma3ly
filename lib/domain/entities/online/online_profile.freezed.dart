// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'online_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OnlineProfile {
  String get id;
  String get displayName;
  String? get phone;
  bool get isTeacher;
  bool get isStudent;
  bool get isOperator;
  bool get isFounder;
  bool get isMinorSelfDeclared;
  DateTime? get guardianConsentConfirmedAt;
  DateTime? get createdAt;
  DateTime? get updatedAt;

  /// Create a copy of OnlineProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OnlineProfileCopyWith<OnlineProfile> get copyWith =>
      _$OnlineProfileCopyWithImpl<OnlineProfile>(
          this as OnlineProfile, _$identity);

  /// Serializes this OnlineProfile to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OnlineProfile &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.isTeacher, isTeacher) ||
                other.isTeacher == isTeacher) &&
            (identical(other.isStudent, isStudent) ||
                other.isStudent == isStudent) &&
            (identical(other.isOperator, isOperator) ||
                other.isOperator == isOperator) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
            (identical(other.isMinorSelfDeclared, isMinorSelfDeclared) ||
                other.isMinorSelfDeclared == isMinorSelfDeclared) &&
            (identical(other.guardianConsentConfirmedAt,
                    guardianConsentConfirmedAt) ||
                other.guardianConsentConfirmedAt ==
                    guardianConsentConfirmedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      displayName,
      phone,
      isTeacher,
      isStudent,
      isOperator,
      isFounder,
      isMinorSelfDeclared,
      guardianConsentConfirmedAt,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'OnlineProfile(id: $id, displayName: $displayName, phone: $phone, isTeacher: $isTeacher, isStudent: $isStudent, isOperator: $isOperator, isFounder: $isFounder, isMinorSelfDeclared: $isMinorSelfDeclared, guardianConsentConfirmedAt: $guardianConsentConfirmedAt, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class $OnlineProfileCopyWith<$Res> {
  factory $OnlineProfileCopyWith(
          OnlineProfile value, $Res Function(OnlineProfile) _then) =
      _$OnlineProfileCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String displayName,
      String? phone,
      bool isTeacher,
      bool isStudent,
      bool isOperator,
      bool isFounder,
      bool isMinorSelfDeclared,
      DateTime? guardianConsentConfirmedAt,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class _$OnlineProfileCopyWithImpl<$Res>
    implements $OnlineProfileCopyWith<$Res> {
  _$OnlineProfileCopyWithImpl(this._self, this._then);

  final OnlineProfile _self;
  final $Res Function(OnlineProfile) _then;

  /// Create a copy of OnlineProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? phone = freezed,
    Object? isTeacher = null,
    Object? isStudent = null,
    Object? isOperator = null,
    Object? isFounder = null,
    Object? isMinorSelfDeclared = null,
    Object? guardianConsentConfirmedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      isTeacher: null == isTeacher
          ? _self.isTeacher
          : isTeacher // ignore: cast_nullable_to_non_nullable
              as bool,
      isStudent: null == isStudent
          ? _self.isStudent
          : isStudent // ignore: cast_nullable_to_non_nullable
              as bool,
      isOperator: null == isOperator
          ? _self.isOperator
          : isOperator // ignore: cast_nullable_to_non_nullable
              as bool,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
      isMinorSelfDeclared: null == isMinorSelfDeclared
          ? _self.isMinorSelfDeclared
          : isMinorSelfDeclared // ignore: cast_nullable_to_non_nullable
              as bool,
      guardianConsentConfirmedAt: freezed == guardianConsentConfirmedAt
          ? _self.guardianConsentConfirmedAt
          : guardianConsentConfirmedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [OnlineProfile].
extension OnlineProfilePatterns on OnlineProfile {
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
    TResult Function(_OnlineProfile value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile() when $default != null:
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
    TResult Function(_OnlineProfile value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile():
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
    TResult? Function(_OnlineProfile value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile() when $default != null:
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
            String displayName,
            String? phone,
            bool isTeacher,
            bool isStudent,
            bool isOperator,
            bool isFounder,
            bool isMinorSelfDeclared,
            DateTime? guardianConsentConfirmedAt,
            DateTime? createdAt,
            DateTime? updatedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile() when $default != null:
        return $default(
            _that.id,
            _that.displayName,
            _that.phone,
            _that.isTeacher,
            _that.isStudent,
            _that.isOperator,
            _that.isFounder,
            _that.isMinorSelfDeclared,
            _that.guardianConsentConfirmedAt,
            _that.createdAt,
            _that.updatedAt);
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
            String displayName,
            String? phone,
            bool isTeacher,
            bool isStudent,
            bool isOperator,
            bool isFounder,
            bool isMinorSelfDeclared,
            DateTime? guardianConsentConfirmedAt,
            DateTime? createdAt,
            DateTime? updatedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile():
        return $default(
            _that.id,
            _that.displayName,
            _that.phone,
            _that.isTeacher,
            _that.isStudent,
            _that.isOperator,
            _that.isFounder,
            _that.isMinorSelfDeclared,
            _that.guardianConsentConfirmedAt,
            _that.createdAt,
            _that.updatedAt);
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
            String displayName,
            String? phone,
            bool isTeacher,
            bool isStudent,
            bool isOperator,
            bool isFounder,
            bool isMinorSelfDeclared,
            DateTime? guardianConsentConfirmedAt,
            DateTime? createdAt,
            DateTime? updatedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineProfile() when $default != null:
        return $default(
            _that.id,
            _that.displayName,
            _that.phone,
            _that.isTeacher,
            _that.isStudent,
            _that.isOperator,
            _that.isFounder,
            _that.isMinorSelfDeclared,
            _that.guardianConsentConfirmedAt,
            _that.createdAt,
            _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OnlineProfile extends OnlineProfile {
  const _OnlineProfile(
      {required this.id,
      required this.displayName,
      this.phone,
      this.isTeacher = false,
      this.isStudent = false,
      this.isOperator = false,
      this.isFounder = false,
      this.isMinorSelfDeclared = false,
      this.guardianConsentConfirmedAt,
      this.createdAt,
      this.updatedAt})
      : super._();
  factory _OnlineProfile.fromJson(Map<String, dynamic> json) =>
      _$OnlineProfileFromJson(json);

  @override
  final String id;
  @override
  final String displayName;
  @override
  final String? phone;
  @override
  @JsonKey()
  final bool isTeacher;
  @override
  @JsonKey()
  final bool isStudent;
  @override
  @JsonKey()
  final bool isOperator;
  @override
  @JsonKey()
  final bool isFounder;
  @override
  @JsonKey()
  final bool isMinorSelfDeclared;
  @override
  final DateTime? guardianConsentConfirmedAt;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  /// Create a copy of OnlineProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OnlineProfileCopyWith<_OnlineProfile> get copyWith =>
      __$OnlineProfileCopyWithImpl<_OnlineProfile>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OnlineProfileToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OnlineProfile &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.isTeacher, isTeacher) ||
                other.isTeacher == isTeacher) &&
            (identical(other.isStudent, isStudent) ||
                other.isStudent == isStudent) &&
            (identical(other.isOperator, isOperator) ||
                other.isOperator == isOperator) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
            (identical(other.isMinorSelfDeclared, isMinorSelfDeclared) ||
                other.isMinorSelfDeclared == isMinorSelfDeclared) &&
            (identical(other.guardianConsentConfirmedAt,
                    guardianConsentConfirmedAt) ||
                other.guardianConsentConfirmedAt ==
                    guardianConsentConfirmedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      displayName,
      phone,
      isTeacher,
      isStudent,
      isOperator,
      isFounder,
      isMinorSelfDeclared,
      guardianConsentConfirmedAt,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'OnlineProfile(id: $id, displayName: $displayName, phone: $phone, isTeacher: $isTeacher, isStudent: $isStudent, isOperator: $isOperator, isFounder: $isFounder, isMinorSelfDeclared: $isMinorSelfDeclared, guardianConsentConfirmedAt: $guardianConsentConfirmedAt, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$OnlineProfileCopyWith<$Res>
    implements $OnlineProfileCopyWith<$Res> {
  factory _$OnlineProfileCopyWith(
          _OnlineProfile value, $Res Function(_OnlineProfile) _then) =
      __$OnlineProfileCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String displayName,
      String? phone,
      bool isTeacher,
      bool isStudent,
      bool isOperator,
      bool isFounder,
      bool isMinorSelfDeclared,
      DateTime? guardianConsentConfirmedAt,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class __$OnlineProfileCopyWithImpl<$Res>
    implements _$OnlineProfileCopyWith<$Res> {
  __$OnlineProfileCopyWithImpl(this._self, this._then);

  final _OnlineProfile _self;
  final $Res Function(_OnlineProfile) _then;

  /// Create a copy of OnlineProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? phone = freezed,
    Object? isTeacher = null,
    Object? isStudent = null,
    Object? isOperator = null,
    Object? isFounder = null,
    Object? isMinorSelfDeclared = null,
    Object? guardianConsentConfirmedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_OnlineProfile(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      isTeacher: null == isTeacher
          ? _self.isTeacher
          : isTeacher // ignore: cast_nullable_to_non_nullable
              as bool,
      isStudent: null == isStudent
          ? _self.isStudent
          : isStudent // ignore: cast_nullable_to_non_nullable
              as bool,
      isOperator: null == isOperator
          ? _self.isOperator
          : isOperator // ignore: cast_nullable_to_non_nullable
              as bool,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
      isMinorSelfDeclared: null == isMinorSelfDeclared
          ? _self.isMinorSelfDeclared
          : isMinorSelfDeclared // ignore: cast_nullable_to_non_nullable
              as bool,
      guardianConsentConfirmedAt: freezed == guardianConsentConfirmedAt
          ? _self.guardianConsentConfirmedAt
          : guardianConsentConfirmedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

// dart format on
