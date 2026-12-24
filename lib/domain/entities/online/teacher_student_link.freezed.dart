// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_student_link.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InviteCode {
  String get code;
  DateTime get createdAt;
  DateTime? get revokedAt;

  /// Create a copy of InviteCode
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $InviteCodeCopyWith<InviteCode> get copyWith =>
      _$InviteCodeCopyWithImpl<InviteCode>(this as InviteCode, _$identity);

  /// Serializes this InviteCode to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is InviteCode &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.revokedAt, revokedAt) ||
                other.revokedAt == revokedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, createdAt, revokedAt);

  @override
  String toString() {
    return 'InviteCode(code: $code, createdAt: $createdAt, revokedAt: $revokedAt)';
  }
}

/// @nodoc
abstract mixin class $InviteCodeCopyWith<$Res> {
  factory $InviteCodeCopyWith(
          InviteCode value, $Res Function(InviteCode) _then) =
      _$InviteCodeCopyWithImpl;
  @useResult
  $Res call({String code, DateTime createdAt, DateTime? revokedAt});
}

/// @nodoc
class _$InviteCodeCopyWithImpl<$Res> implements $InviteCodeCopyWith<$Res> {
  _$InviteCodeCopyWithImpl(this._self, this._then);

  final InviteCode _self;
  final $Res Function(InviteCode) _then;

  /// Create a copy of InviteCode
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? createdAt = null,
    Object? revokedAt = freezed,
  }) {
    return _then(_self.copyWith(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      revokedAt: freezed == revokedAt
          ? _self.revokedAt
          : revokedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [InviteCode].
extension InviteCodePatterns on InviteCode {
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
    TResult Function(_InviteCode value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _InviteCode() when $default != null:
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
    TResult Function(_InviteCode value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _InviteCode():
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
    TResult? Function(_InviteCode value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _InviteCode() when $default != null:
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
    TResult Function(String code, DateTime createdAt, DateTime? revokedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _InviteCode() when $default != null:
        return $default(_that.code, _that.createdAt, _that.revokedAt);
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
    TResult Function(String code, DateTime createdAt, DateTime? revokedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _InviteCode():
        return $default(_that.code, _that.createdAt, _that.revokedAt);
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
    TResult? Function(String code, DateTime createdAt, DateTime? revokedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _InviteCode() when $default != null:
        return $default(_that.code, _that.createdAt, _that.revokedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _InviteCode implements InviteCode {
  const _InviteCode(
      {required this.code, required this.createdAt, this.revokedAt});
  factory _InviteCode.fromJson(Map<String, dynamic> json) =>
      _$InviteCodeFromJson(json);

  @override
  final String code;
  @override
  final DateTime createdAt;
  @override
  final DateTime? revokedAt;

  /// Create a copy of InviteCode
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$InviteCodeCopyWith<_InviteCode> get copyWith =>
      __$InviteCodeCopyWithImpl<_InviteCode>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$InviteCodeToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _InviteCode &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.revokedAt, revokedAt) ||
                other.revokedAt == revokedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, createdAt, revokedAt);

  @override
  String toString() {
    return 'InviteCode(code: $code, createdAt: $createdAt, revokedAt: $revokedAt)';
  }
}

/// @nodoc
abstract mixin class _$InviteCodeCopyWith<$Res>
    implements $InviteCodeCopyWith<$Res> {
  factory _$InviteCodeCopyWith(
          _InviteCode value, $Res Function(_InviteCode) _then) =
      __$InviteCodeCopyWithImpl;
  @override
  @useResult
  $Res call({String code, DateTime createdAt, DateTime? revokedAt});
}

/// @nodoc
class __$InviteCodeCopyWithImpl<$Res> implements _$InviteCodeCopyWith<$Res> {
  __$InviteCodeCopyWithImpl(this._self, this._then);

  final _InviteCode _self;
  final $Res Function(_InviteCode) _then;

  /// Create a copy of InviteCode
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? code = null,
    Object? createdAt = null,
    Object? revokedAt = freezed,
  }) {
    return _then(_InviteCode(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      revokedAt: freezed == revokedAt
          ? _self.revokedAt
          : revokedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
mixin _$TeacherStudentLink {
  String get id;
  String get teacherId;
  String get studentId;
  LinkStatus get status;
  String? get teacherDisplayName;
  String? get studentDisplayName;
  String? get rejectionReason;
  String? get endedBy;
  int get memorizedJuzCount;
  DateTime? get createdAt;
  DateTime? get approvedAt;
  DateTime? get endedAt;

  /// Create a copy of TeacherStudentLink
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TeacherStudentLinkCopyWith<TeacherStudentLink> get copyWith =>
      _$TeacherStudentLinkCopyWithImpl<TeacherStudentLink>(
          this as TeacherStudentLink, _$identity);

  /// Serializes this TeacherStudentLink to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TeacherStudentLink &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason) &&
            (identical(other.endedBy, endedBy) || other.endedBy == endedBy) &&
            (identical(other.memorizedJuzCount, memorizedJuzCount) ||
                other.memorizedJuzCount == memorizedJuzCount) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.approvedAt, approvedAt) ||
                other.approvedAt == approvedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      teacherId,
      studentId,
      status,
      teacherDisplayName,
      studentDisplayName,
      rejectionReason,
      endedBy,
      memorizedJuzCount,
      createdAt,
      approvedAt,
      endedAt);

  @override
  String toString() {
    return 'TeacherStudentLink(id: $id, teacherId: $teacherId, studentId: $studentId, status: $status, teacherDisplayName: $teacherDisplayName, studentDisplayName: $studentDisplayName, rejectionReason: $rejectionReason, endedBy: $endedBy, memorizedJuzCount: $memorizedJuzCount, createdAt: $createdAt, approvedAt: $approvedAt, endedAt: $endedAt)';
  }
}

/// @nodoc
abstract mixin class $TeacherStudentLinkCopyWith<$Res> {
  factory $TeacherStudentLinkCopyWith(
          TeacherStudentLink value, $Res Function(TeacherStudentLink) _then) =
      _$TeacherStudentLinkCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String teacherId,
      String studentId,
      LinkStatus status,
      String? teacherDisplayName,
      String? studentDisplayName,
      String? rejectionReason,
      String? endedBy,
      int memorizedJuzCount,
      DateTime? createdAt,
      DateTime? approvedAt,
      DateTime? endedAt});
}

/// @nodoc
class _$TeacherStudentLinkCopyWithImpl<$Res>
    implements $TeacherStudentLinkCopyWith<$Res> {
  _$TeacherStudentLinkCopyWithImpl(this._self, this._then);

  final TeacherStudentLink _self;
  final $Res Function(TeacherStudentLink) _then;

  /// Create a copy of TeacherStudentLink
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? status = null,
    Object? teacherDisplayName = freezed,
    Object? studentDisplayName = freezed,
    Object? rejectionReason = freezed,
    Object? endedBy = freezed,
    Object? memorizedJuzCount = null,
    Object? createdAt = freezed,
    Object? approvedAt = freezed,
    Object? endedAt = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as LinkStatus,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      rejectionReason: freezed == rejectionReason
          ? _self.rejectionReason
          : rejectionReason // ignore: cast_nullable_to_non_nullable
              as String?,
      endedBy: freezed == endedBy
          ? _self.endedBy
          : endedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      memorizedJuzCount: null == memorizedJuzCount
          ? _self.memorizedJuzCount
          : memorizedJuzCount // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      approvedAt: freezed == approvedAt
          ? _self.approvedAt
          : approvedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      endedAt: freezed == endedAt
          ? _self.endedAt
          : endedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [TeacherStudentLink].
extension TeacherStudentLinkPatterns on TeacherStudentLink {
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
    TResult Function(_TeacherStudentLink value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink() when $default != null:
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
    TResult Function(_TeacherStudentLink value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink():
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
    TResult? Function(_TeacherStudentLink value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink() when $default != null:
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
            String teacherId,
            String studentId,
            LinkStatus status,
            String? teacherDisplayName,
            String? studentDisplayName,
            String? rejectionReason,
            String? endedBy,
            int memorizedJuzCount,
            DateTime? createdAt,
            DateTime? approvedAt,
            DateTime? endedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink() when $default != null:
        return $default(
            _that.id,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.teacherDisplayName,
            _that.studentDisplayName,
            _that.rejectionReason,
            _that.endedBy,
            _that.memorizedJuzCount,
            _that.createdAt,
            _that.approvedAt,
            _that.endedAt);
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
            String teacherId,
            String studentId,
            LinkStatus status,
            String? teacherDisplayName,
            String? studentDisplayName,
            String? rejectionReason,
            String? endedBy,
            int memorizedJuzCount,
            DateTime? createdAt,
            DateTime? approvedAt,
            DateTime? endedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink():
        return $default(
            _that.id,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.teacherDisplayName,
            _that.studentDisplayName,
            _that.rejectionReason,
            _that.endedBy,
            _that.memorizedJuzCount,
            _that.createdAt,
            _that.approvedAt,
            _that.endedAt);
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
            String teacherId,
            String studentId,
            LinkStatus status,
            String? teacherDisplayName,
            String? studentDisplayName,
            String? rejectionReason,
            String? endedBy,
            int memorizedJuzCount,
            DateTime? createdAt,
            DateTime? approvedAt,
            DateTime? endedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherStudentLink() when $default != null:
        return $default(
            _that.id,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.teacherDisplayName,
            _that.studentDisplayName,
            _that.rejectionReason,
            _that.endedBy,
            _that.memorizedJuzCount,
            _that.createdAt,
            _that.approvedAt,
            _that.endedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _TeacherStudentLink extends TeacherStudentLink {
  const _TeacherStudentLink(
      {required this.id,
      required this.teacherId,
      required this.studentId,
      required this.status,
      this.teacherDisplayName,
      this.studentDisplayName,
      this.rejectionReason,
      this.endedBy,
      this.memorizedJuzCount = 0,
      this.createdAt,
      this.approvedAt,
      this.endedAt})
      : super._();
  factory _TeacherStudentLink.fromJson(Map<String, dynamic> json) =>
      _$TeacherStudentLinkFromJson(json);

  @override
  final String id;
  @override
  final String teacherId;
  @override
  final String studentId;
  @override
  final LinkStatus status;
  @override
  final String? teacherDisplayName;
  @override
  final String? studentDisplayName;
  @override
  final String? rejectionReason;
  @override
  final String? endedBy;
  @override
  @JsonKey()
  final int memorizedJuzCount;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? approvedAt;
  @override
  final DateTime? endedAt;

  /// Create a copy of TeacherStudentLink
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TeacherStudentLinkCopyWith<_TeacherStudentLink> get copyWith =>
      __$TeacherStudentLinkCopyWithImpl<_TeacherStudentLink>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$TeacherStudentLinkToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TeacherStudentLink &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason) &&
            (identical(other.endedBy, endedBy) || other.endedBy == endedBy) &&
            (identical(other.memorizedJuzCount, memorizedJuzCount) ||
                other.memorizedJuzCount == memorizedJuzCount) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.approvedAt, approvedAt) ||
                other.approvedAt == approvedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      teacherId,
      studentId,
      status,
      teacherDisplayName,
      studentDisplayName,
      rejectionReason,
      endedBy,
      memorizedJuzCount,
      createdAt,
      approvedAt,
      endedAt);

  @override
  String toString() {
    return 'TeacherStudentLink(id: $id, teacherId: $teacherId, studentId: $studentId, status: $status, teacherDisplayName: $teacherDisplayName, studentDisplayName: $studentDisplayName, rejectionReason: $rejectionReason, endedBy: $endedBy, memorizedJuzCount: $memorizedJuzCount, createdAt: $createdAt, approvedAt: $approvedAt, endedAt: $endedAt)';
  }
}

/// @nodoc
abstract mixin class _$TeacherStudentLinkCopyWith<$Res>
    implements $TeacherStudentLinkCopyWith<$Res> {
  factory _$TeacherStudentLinkCopyWith(
          _TeacherStudentLink value, $Res Function(_TeacherStudentLink) _then) =
      __$TeacherStudentLinkCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String teacherId,
      String studentId,
      LinkStatus status,
      String? teacherDisplayName,
      String? studentDisplayName,
      String? rejectionReason,
      String? endedBy,
      int memorizedJuzCount,
      DateTime? createdAt,
      DateTime? approvedAt,
      DateTime? endedAt});
}

/// @nodoc
class __$TeacherStudentLinkCopyWithImpl<$Res>
    implements _$TeacherStudentLinkCopyWith<$Res> {
  __$TeacherStudentLinkCopyWithImpl(this._self, this._then);

  final _TeacherStudentLink _self;
  final $Res Function(_TeacherStudentLink) _then;

  /// Create a copy of TeacherStudentLink
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? status = null,
    Object? teacherDisplayName = freezed,
    Object? studentDisplayName = freezed,
    Object? rejectionReason = freezed,
    Object? endedBy = freezed,
    Object? memorizedJuzCount = null,
    Object? createdAt = freezed,
    Object? approvedAt = freezed,
    Object? endedAt = freezed,
  }) {
    return _then(_TeacherStudentLink(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as LinkStatus,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      rejectionReason: freezed == rejectionReason
          ? _self.rejectionReason
          : rejectionReason // ignore: cast_nullable_to_non_nullable
              as String?,
      endedBy: freezed == endedBy
          ? _self.endedBy
          : endedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      memorizedJuzCount: null == memorizedJuzCount
          ? _self.memorizedJuzCount
          : memorizedJuzCount // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      approvedAt: freezed == approvedAt
          ? _self.approvedAt
          : approvedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      endedAt: freezed == endedAt
          ? _self.endedAt
          : endedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

// dart format on
