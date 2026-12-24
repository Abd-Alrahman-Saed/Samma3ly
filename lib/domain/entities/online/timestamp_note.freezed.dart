// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'timestamp_note.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TimestampNote {
  String get id;
  String get evaluationId;
  int? get timestampMs;
  int? get surahId;
  int? get ayahNumber;
  String get category;
  String get noteText;
  DateTime? get createdAt;

  /// Create a copy of TimestampNote
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TimestampNoteCopyWith<TimestampNote> get copyWith =>
      _$TimestampNoteCopyWithImpl<TimestampNote>(
          this as TimestampNote, _$identity);

  /// Serializes this TimestampNote to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TimestampNote &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.evaluationId, evaluationId) ||
                other.evaluationId == evaluationId) &&
            (identical(other.timestampMs, timestampMs) ||
                other.timestampMs == timestampMs) &&
            (identical(other.surahId, surahId) || other.surahId == surahId) &&
            (identical(other.ayahNumber, ayahNumber) ||
                other.ayahNumber == ayahNumber) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.noteText, noteText) ||
                other.noteText == noteText) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, evaluationId, timestampMs,
      surahId, ayahNumber, category, noteText, createdAt);

  @override
  String toString() {
    return 'TimestampNote(id: $id, evaluationId: $evaluationId, timestampMs: $timestampMs, surahId: $surahId, ayahNumber: $ayahNumber, category: $category, noteText: $noteText, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class $TimestampNoteCopyWith<$Res> {
  factory $TimestampNoteCopyWith(
          TimestampNote value, $Res Function(TimestampNote) _then) =
      _$TimestampNoteCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String evaluationId,
      int? timestampMs,
      int? surahId,
      int? ayahNumber,
      String category,
      String noteText,
      DateTime? createdAt});
}

/// @nodoc
class _$TimestampNoteCopyWithImpl<$Res>
    implements $TimestampNoteCopyWith<$Res> {
  _$TimestampNoteCopyWithImpl(this._self, this._then);

  final TimestampNote _self;
  final $Res Function(TimestampNote) _then;

  /// Create a copy of TimestampNote
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? evaluationId = null,
    Object? timestampMs = freezed,
    Object? surahId = freezed,
    Object? ayahNumber = freezed,
    Object? category = null,
    Object? noteText = null,
    Object? createdAt = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      evaluationId: null == evaluationId
          ? _self.evaluationId
          : evaluationId // ignore: cast_nullable_to_non_nullable
              as String,
      timestampMs: freezed == timestampMs
          ? _self.timestampMs
          : timestampMs // ignore: cast_nullable_to_non_nullable
              as int?,
      surahId: freezed == surahId
          ? _self.surahId
          : surahId // ignore: cast_nullable_to_non_nullable
              as int?,
      ayahNumber: freezed == ayahNumber
          ? _self.ayahNumber
          : ayahNumber // ignore: cast_nullable_to_non_nullable
              as int?,
      category: null == category
          ? _self.category
          : category // ignore: cast_nullable_to_non_nullable
              as String,
      noteText: null == noteText
          ? _self.noteText
          : noteText // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [TimestampNote].
extension TimestampNotePatterns on TimestampNote {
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
    TResult Function(_TimestampNote value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TimestampNote() when $default != null:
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
    TResult Function(_TimestampNote value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TimestampNote():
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
    TResult? Function(_TimestampNote value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TimestampNote() when $default != null:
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
            String evaluationId,
            int? timestampMs,
            int? surahId,
            int? ayahNumber,
            String category,
            String noteText,
            DateTime? createdAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TimestampNote() when $default != null:
        return $default(
            _that.id,
            _that.evaluationId,
            _that.timestampMs,
            _that.surahId,
            _that.ayahNumber,
            _that.category,
            _that.noteText,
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
            String evaluationId,
            int? timestampMs,
            int? surahId,
            int? ayahNumber,
            String category,
            String noteText,
            DateTime? createdAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TimestampNote():
        return $default(
            _that.id,
            _that.evaluationId,
            _that.timestampMs,
            _that.surahId,
            _that.ayahNumber,
            _that.category,
            _that.noteText,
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
            String evaluationId,
            int? timestampMs,
            int? surahId,
            int? ayahNumber,
            String category,
            String noteText,
            DateTime? createdAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TimestampNote() when $default != null:
        return $default(
            _that.id,
            _that.evaluationId,
            _that.timestampMs,
            _that.surahId,
            _that.ayahNumber,
            _that.category,
            _that.noteText,
            _that.createdAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _TimestampNote extends TimestampNote {
  const _TimestampNote(
      {required this.id,
      required this.evaluationId,
      this.timestampMs,
      this.surahId,
      this.ayahNumber,
      this.category = 'عام',
      required this.noteText,
      this.createdAt})
      : super._();
  factory _TimestampNote.fromJson(Map<String, dynamic> json) =>
      _$TimestampNoteFromJson(json);

  @override
  final String id;
  @override
  final String evaluationId;
  @override
  final int? timestampMs;
  @override
  final int? surahId;
  @override
  final int? ayahNumber;
  @override
  @JsonKey()
  final String category;
  @override
  final String noteText;
  @override
  final DateTime? createdAt;

  /// Create a copy of TimestampNote
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TimestampNoteCopyWith<_TimestampNote> get copyWith =>
      __$TimestampNoteCopyWithImpl<_TimestampNote>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$TimestampNoteToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TimestampNote &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.evaluationId, evaluationId) ||
                other.evaluationId == evaluationId) &&
            (identical(other.timestampMs, timestampMs) ||
                other.timestampMs == timestampMs) &&
            (identical(other.surahId, surahId) || other.surahId == surahId) &&
            (identical(other.ayahNumber, ayahNumber) ||
                other.ayahNumber == ayahNumber) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.noteText, noteText) ||
                other.noteText == noteText) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, evaluationId, timestampMs,
      surahId, ayahNumber, category, noteText, createdAt);

  @override
  String toString() {
    return 'TimestampNote(id: $id, evaluationId: $evaluationId, timestampMs: $timestampMs, surahId: $surahId, ayahNumber: $ayahNumber, category: $category, noteText: $noteText, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$TimestampNoteCopyWith<$Res>
    implements $TimestampNoteCopyWith<$Res> {
  factory _$TimestampNoteCopyWith(
          _TimestampNote value, $Res Function(_TimestampNote) _then) =
      __$TimestampNoteCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String evaluationId,
      int? timestampMs,
      int? surahId,
      int? ayahNumber,
      String category,
      String noteText,
      DateTime? createdAt});
}

/// @nodoc
class __$TimestampNoteCopyWithImpl<$Res>
    implements _$TimestampNoteCopyWith<$Res> {
  __$TimestampNoteCopyWithImpl(this._self, this._then);

  final _TimestampNote _self;
  final $Res Function(_TimestampNote) _then;

  /// Create a copy of TimestampNote
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? evaluationId = null,
    Object? timestampMs = freezed,
    Object? surahId = freezed,
    Object? ayahNumber = freezed,
    Object? category = null,
    Object? noteText = null,
    Object? createdAt = freezed,
  }) {
    return _then(_TimestampNote(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      evaluationId: null == evaluationId
          ? _self.evaluationId
          : evaluationId // ignore: cast_nullable_to_non_nullable
              as String,
      timestampMs: freezed == timestampMs
          ? _self.timestampMs
          : timestampMs // ignore: cast_nullable_to_non_nullable
              as int?,
      surahId: freezed == surahId
          ? _self.surahId
          : surahId // ignore: cast_nullable_to_non_nullable
              as int?,
      ayahNumber: freezed == ayahNumber
          ? _self.ayahNumber
          : ayahNumber // ignore: cast_nullable_to_non_nullable
              as int?,
      category: null == category
          ? _self.category
          : category // ignore: cast_nullable_to_non_nullable
              as String,
      noteText: null == noteText
          ? _self.noteText
          : noteText // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

// dart format on
