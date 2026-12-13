// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'online_notification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OnlineNotification {
  String get id;
  String get recipientId;
  NotificationEventType get type;
  String get titleAr;
  String get bodyAr;
  String? get entityType;
  String? get entityId;
  DateTime? get readAt;
  DateTime get createdAt;

  /// Create a copy of OnlineNotification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OnlineNotificationCopyWith<OnlineNotification> get copyWith =>
      _$OnlineNotificationCopyWithImpl<OnlineNotification>(
          this as OnlineNotification, _$identity);

  /// Serializes this OnlineNotification to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OnlineNotification &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.recipientId, recipientId) ||
                other.recipientId == recipientId) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.bodyAr, bodyAr) || other.bodyAr == bodyAr) &&
            (identical(other.entityType, entityType) ||
                other.entityType == entityType) &&
            (identical(other.entityId, entityId) ||
                other.entityId == entityId) &&
            (identical(other.readAt, readAt) || other.readAt == readAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, recipientId, type, titleAr,
      bodyAr, entityType, entityId, readAt, createdAt);

  @override
  String toString() {
    return 'OnlineNotification(id: $id, recipientId: $recipientId, type: $type, titleAr: $titleAr, bodyAr: $bodyAr, entityType: $entityType, entityId: $entityId, readAt: $readAt, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class $OnlineNotificationCopyWith<$Res> {
  factory $OnlineNotificationCopyWith(
          OnlineNotification value, $Res Function(OnlineNotification) _then) =
      _$OnlineNotificationCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String recipientId,
      NotificationEventType type,
      String titleAr,
      String bodyAr,
      String? entityType,
      String? entityId,
      DateTime? readAt,
      DateTime createdAt});
}

/// @nodoc
class _$OnlineNotificationCopyWithImpl<$Res>
    implements $OnlineNotificationCopyWith<$Res> {
  _$OnlineNotificationCopyWithImpl(this._self, this._then);

  final OnlineNotification _self;
  final $Res Function(OnlineNotification) _then;

  /// Create a copy of OnlineNotification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? recipientId = null,
    Object? type = null,
    Object? titleAr = null,
    Object? bodyAr = null,
    Object? entityType = freezed,
    Object? entityId = freezed,
    Object? readAt = freezed,
    Object? createdAt = null,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      recipientId: null == recipientId
          ? _self.recipientId
          : recipientId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as NotificationEventType,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      bodyAr: null == bodyAr
          ? _self.bodyAr
          : bodyAr // ignore: cast_nullable_to_non_nullable
              as String,
      entityType: freezed == entityType
          ? _self.entityType
          : entityType // ignore: cast_nullable_to_non_nullable
              as String?,
      entityId: freezed == entityId
          ? _self.entityId
          : entityId // ignore: cast_nullable_to_non_nullable
              as String?,
      readAt: freezed == readAt
          ? _self.readAt
          : readAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// Adds pattern-matching-related methods to [OnlineNotification].
extension OnlineNotificationPatterns on OnlineNotification {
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
    TResult Function(_OnlineNotification value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification() when $default != null:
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
    TResult Function(_OnlineNotification value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification():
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
    TResult? Function(_OnlineNotification value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification() when $default != null:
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
            String recipientId,
            NotificationEventType type,
            String titleAr,
            String bodyAr,
            String? entityType,
            String? entityId,
            DateTime? readAt,
            DateTime createdAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification() when $default != null:
        return $default(
            _that.id,
            _that.recipientId,
            _that.type,
            _that.titleAr,
            _that.bodyAr,
            _that.entityType,
            _that.entityId,
            _that.readAt,
            _that.createdAt);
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
            String recipientId,
            NotificationEventType type,
            String titleAr,
            String bodyAr,
            String? entityType,
            String? entityId,
            DateTime? readAt,
            DateTime createdAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification():
        return $default(
            _that.id,
            _that.recipientId,
            _that.type,
            _that.titleAr,
            _that.bodyAr,
            _that.entityType,
            _that.entityId,
            _that.readAt,
            _that.createdAt);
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
            String recipientId,
            NotificationEventType type,
            String titleAr,
            String bodyAr,
            String? entityType,
            String? entityId,
            DateTime? readAt,
            DateTime createdAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OnlineNotification() when $default != null:
        return $default(
            _that.id,
            _that.recipientId,
            _that.type,
            _that.titleAr,
            _that.bodyAr,
            _that.entityType,
            _that.entityId,
            _that.readAt,
            _that.createdAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OnlineNotification extends OnlineNotification {
  const _OnlineNotification(
      {required this.id,
      required this.recipientId,
      required this.type,
      required this.titleAr,
      required this.bodyAr,
      this.entityType,
      this.entityId,
      this.readAt,
      required this.createdAt})
      : super._();
  factory _OnlineNotification.fromJson(Map<String, dynamic> json) =>
      _$OnlineNotificationFromJson(json);

  @override
  final String id;
  @override
  final String recipientId;
  @override
  final NotificationEventType type;
  @override
  final String titleAr;
  @override
  final String bodyAr;
  @override
  final String? entityType;
  @override
  final String? entityId;
  @override
  final DateTime? readAt;
  @override
  final DateTime createdAt;

  /// Create a copy of OnlineNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OnlineNotificationCopyWith<_OnlineNotification> get copyWith =>
      __$OnlineNotificationCopyWithImpl<_OnlineNotification>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OnlineNotificationToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OnlineNotification &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.recipientId, recipientId) ||
                other.recipientId == recipientId) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.titleAr, titleAr) || other.titleAr == titleAr) &&
            (identical(other.bodyAr, bodyAr) || other.bodyAr == bodyAr) &&
            (identical(other.entityType, entityType) ||
                other.entityType == entityType) &&
            (identical(other.entityId, entityId) ||
                other.entityId == entityId) &&
            (identical(other.readAt, readAt) || other.readAt == readAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, recipientId, type, titleAr,
      bodyAr, entityType, entityId, readAt, createdAt);

  @override
  String toString() {
    return 'OnlineNotification(id: $id, recipientId: $recipientId, type: $type, titleAr: $titleAr, bodyAr: $bodyAr, entityType: $entityType, entityId: $entityId, readAt: $readAt, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$OnlineNotificationCopyWith<$Res>
    implements $OnlineNotificationCopyWith<$Res> {
  factory _$OnlineNotificationCopyWith(
          _OnlineNotification value, $Res Function(_OnlineNotification) _then) =
      __$OnlineNotificationCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String recipientId,
      NotificationEventType type,
      String titleAr,
      String bodyAr,
      String? entityType,
      String? entityId,
      DateTime? readAt,
      DateTime createdAt});
}

/// @nodoc
class __$OnlineNotificationCopyWithImpl<$Res>
    implements _$OnlineNotificationCopyWith<$Res> {
  __$OnlineNotificationCopyWithImpl(this._self, this._then);

  final _OnlineNotification _self;
  final $Res Function(_OnlineNotification) _then;

  /// Create a copy of OnlineNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? recipientId = null,
    Object? type = null,
    Object? titleAr = null,
    Object? bodyAr = null,
    Object? entityType = freezed,
    Object? entityId = freezed,
    Object? readAt = freezed,
    Object? createdAt = null,
  }) {
    return _then(_OnlineNotification(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      recipientId: null == recipientId
          ? _self.recipientId
          : recipientId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as NotificationEventType,
      titleAr: null == titleAr
          ? _self.titleAr
          : titleAr // ignore: cast_nullable_to_non_nullable
              as String,
      bodyAr: null == bodyAr
          ? _self.bodyAr
          : bodyAr // ignore: cast_nullable_to_non_nullable
              as String,
      entityType: freezed == entityType
          ? _self.entityType
          : entityType // ignore: cast_nullable_to_non_nullable
              as String?,
      entityId: freezed == entityId
          ? _self.entityId
          : entityId // ignore: cast_nullable_to_non_nullable
              as String?,
      readAt: freezed == readAt
          ? _self.readAt
          : readAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

// dart format on
