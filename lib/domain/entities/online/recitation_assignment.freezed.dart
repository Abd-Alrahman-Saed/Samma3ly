// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recitation_assignment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecitationAssignment {
  String get id;
  String get linkId;
  String get teacherId;
  String get studentId;
  QuranPortion get portion;
  AssignmentStatus get status;
  String? get studentDisplayName;
  String? get teacherDisplayName;
  DateTime? get dueDate;
  String? get instructions;
  DateTime? get createdAt;
  DateTime? get updatedAt;

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RecitationAssignmentCopyWith<RecitationAssignment> get copyWith =>
      _$RecitationAssignmentCopyWithImpl<RecitationAssignment>(
          this as RecitationAssignment, _$identity);

  /// Serializes this RecitationAssignment to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RecitationAssignment &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            (identical(other.instructions, instructions) ||
                other.instructions == instructions) &&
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
      linkId,
      teacherId,
      studentId,
      portion,
      status,
      studentDisplayName,
      teacherDisplayName,
      dueDate,
      instructions,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'RecitationAssignment(id: $id, linkId: $linkId, teacherId: $teacherId, studentId: $studentId, portion: $portion, status: $status, studentDisplayName: $studentDisplayName, teacherDisplayName: $teacherDisplayName, dueDate: $dueDate, instructions: $instructions, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class $RecitationAssignmentCopyWith<$Res> {
  factory $RecitationAssignmentCopyWith(RecitationAssignment value,
          $Res Function(RecitationAssignment) _then) =
      _$RecitationAssignmentCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String linkId,
      String teacherId,
      String studentId,
      QuranPortion portion,
      AssignmentStatus status,
      String? studentDisplayName,
      String? teacherDisplayName,
      DateTime? dueDate,
      String? instructions,
      DateTime? createdAt,
      DateTime? updatedAt});

  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class _$RecitationAssignmentCopyWithImpl<$Res>
    implements $RecitationAssignmentCopyWith<$Res> {
  _$RecitationAssignmentCopyWithImpl(this._self, this._then);

  final RecitationAssignment _self;
  final $Res Function(RecitationAssignment) _then;

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? linkId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? portion = null,
    Object? status = null,
    Object? studentDisplayName = freezed,
    Object? teacherDisplayName = freezed,
    Object? dueDate = freezed,
    Object? instructions = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: null == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as AssignmentStatus,
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      dueDate: freezed == dueDate
          ? _self.dueDate
          : dueDate // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      instructions: freezed == instructions
          ? _self.instructions
          : instructions // ignore: cast_nullable_to_non_nullable
              as String?,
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

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $QuranPortionCopyWith<$Res> get portion {
    return $QuranPortionCopyWith<$Res>(_self.portion, (value) {
      return _then(_self.copyWith(portion: value));
    });
  }
}

/// Adds pattern-matching-related methods to [RecitationAssignment].
extension RecitationAssignmentPatterns on RecitationAssignment {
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
    TResult Function(_RecitationAssignment value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment() when $default != null:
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
    TResult Function(_RecitationAssignment value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment():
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
    TResult? Function(_RecitationAssignment value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment() when $default != null:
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
            String linkId,
            String teacherId,
            String studentId,
            QuranPortion portion,
            AssignmentStatus status,
            String? studentDisplayName,
            String? teacherDisplayName,
            DateTime? dueDate,
            String? instructions,
            DateTime? createdAt,
            DateTime? updatedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment() when $default != null:
        return $default(
            _that.id,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.portion,
            _that.status,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.dueDate,
            _that.instructions,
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
            String linkId,
            String teacherId,
            String studentId,
            QuranPortion portion,
            AssignmentStatus status,
            String? studentDisplayName,
            String? teacherDisplayName,
            DateTime? dueDate,
            String? instructions,
            DateTime? createdAt,
            DateTime? updatedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment():
        return $default(
            _that.id,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.portion,
            _that.status,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.dueDate,
            _that.instructions,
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
            String linkId,
            String teacherId,
            String studentId,
            QuranPortion portion,
            AssignmentStatus status,
            String? studentDisplayName,
            String? teacherDisplayName,
            DateTime? dueDate,
            String? instructions,
            DateTime? createdAt,
            DateTime? updatedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationAssignment() when $default != null:
        return $default(
            _that.id,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.portion,
            _that.status,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.dueDate,
            _that.instructions,
            _that.createdAt,
            _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _RecitationAssignment extends RecitationAssignment {
  const _RecitationAssignment(
      {required this.id,
      required this.linkId,
      required this.teacherId,
      required this.studentId,
      required this.portion,
      required this.status,
      this.studentDisplayName,
      this.teacherDisplayName,
      this.dueDate,
      this.instructions,
      this.createdAt,
      this.updatedAt})
      : super._();
  factory _RecitationAssignment.fromJson(Map<String, dynamic> json) =>
      _$RecitationAssignmentFromJson(json);

  @override
  final String id;
  @override
  final String linkId;
  @override
  final String teacherId;
  @override
  final String studentId;
  @override
  final QuranPortion portion;
  @override
  final AssignmentStatus status;
  @override
  final String? studentDisplayName;
  @override
  final String? teacherDisplayName;
  @override
  final DateTime? dueDate;
  @override
  final String? instructions;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RecitationAssignmentCopyWith<_RecitationAssignment> get copyWith =>
      __$RecitationAssignmentCopyWithImpl<_RecitationAssignment>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RecitationAssignmentToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RecitationAssignment &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            (identical(other.instructions, instructions) ||
                other.instructions == instructions) &&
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
      linkId,
      teacherId,
      studentId,
      portion,
      status,
      studentDisplayName,
      teacherDisplayName,
      dueDate,
      instructions,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'RecitationAssignment(id: $id, linkId: $linkId, teacherId: $teacherId, studentId: $studentId, portion: $portion, status: $status, studentDisplayName: $studentDisplayName, teacherDisplayName: $teacherDisplayName, dueDate: $dueDate, instructions: $instructions, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$RecitationAssignmentCopyWith<$Res>
    implements $RecitationAssignmentCopyWith<$Res> {
  factory _$RecitationAssignmentCopyWith(_RecitationAssignment value,
          $Res Function(_RecitationAssignment) _then) =
      __$RecitationAssignmentCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String linkId,
      String teacherId,
      String studentId,
      QuranPortion portion,
      AssignmentStatus status,
      String? studentDisplayName,
      String? teacherDisplayName,
      DateTime? dueDate,
      String? instructions,
      DateTime? createdAt,
      DateTime? updatedAt});

  @override
  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class __$RecitationAssignmentCopyWithImpl<$Res>
    implements _$RecitationAssignmentCopyWith<$Res> {
  __$RecitationAssignmentCopyWithImpl(this._self, this._then);

  final _RecitationAssignment _self;
  final $Res Function(_RecitationAssignment) _then;

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? linkId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? portion = null,
    Object? status = null,
    Object? studentDisplayName = freezed,
    Object? teacherDisplayName = freezed,
    Object? dueDate = freezed,
    Object? instructions = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_RecitationAssignment(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: null == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      studentId: null == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as AssignmentStatus,
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      dueDate: freezed == dueDate
          ? _self.dueDate
          : dueDate // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      instructions: freezed == instructions
          ? _self.instructions
          : instructions // ignore: cast_nullable_to_non_nullable
              as String?,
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

  /// Create a copy of RecitationAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $QuranPortionCopyWith<$Res> get portion {
    return $QuranPortionCopyWith<$Res>(_self.portion, (value) {
      return _then(_self.copyWith(portion: value));
    });
  }
}

// dart format on
