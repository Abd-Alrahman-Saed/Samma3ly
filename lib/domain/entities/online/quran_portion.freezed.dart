// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quran_portion.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuranSegment {
  int get segmentOrder;
  int get surahId;
  int get fromAyah;
  int get toAyah;
  bool get isFullSurah;

  /// Create a copy of QuranSegment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $QuranSegmentCopyWith<QuranSegment> get copyWith =>
      _$QuranSegmentCopyWithImpl<QuranSegment>(
          this as QuranSegment, _$identity);

  /// Serializes this QuranSegment to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is QuranSegment &&
            (identical(other.segmentOrder, segmentOrder) ||
                other.segmentOrder == segmentOrder) &&
            (identical(other.surahId, surahId) || other.surahId == surahId) &&
            (identical(other.fromAyah, fromAyah) ||
                other.fromAyah == fromAyah) &&
            (identical(other.toAyah, toAyah) || other.toAyah == toAyah) &&
            (identical(other.isFullSurah, isFullSurah) ||
                other.isFullSurah == isFullSurah));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, segmentOrder, surahId, fromAyah, toAyah, isFullSurah);

  @override
  String toString() {
    return 'QuranSegment(segmentOrder: $segmentOrder, surahId: $surahId, fromAyah: $fromAyah, toAyah: $toAyah, isFullSurah: $isFullSurah)';
  }
}

/// @nodoc
abstract mixin class $QuranSegmentCopyWith<$Res> {
  factory $QuranSegmentCopyWith(
          QuranSegment value, $Res Function(QuranSegment) _then) =
      _$QuranSegmentCopyWithImpl;
  @useResult
  $Res call(
      {int segmentOrder,
      int surahId,
      int fromAyah,
      int toAyah,
      bool isFullSurah});
}

/// @nodoc
class _$QuranSegmentCopyWithImpl<$Res> implements $QuranSegmentCopyWith<$Res> {
  _$QuranSegmentCopyWithImpl(this._self, this._then);

  final QuranSegment _self;
  final $Res Function(QuranSegment) _then;

  /// Create a copy of QuranSegment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? segmentOrder = null,
    Object? surahId = null,
    Object? fromAyah = null,
    Object? toAyah = null,
    Object? isFullSurah = null,
  }) {
    return _then(_self.copyWith(
      segmentOrder: null == segmentOrder
          ? _self.segmentOrder
          : segmentOrder // ignore: cast_nullable_to_non_nullable
              as int,
      surahId: null == surahId
          ? _self.surahId
          : surahId // ignore: cast_nullable_to_non_nullable
              as int,
      fromAyah: null == fromAyah
          ? _self.fromAyah
          : fromAyah // ignore: cast_nullable_to_non_nullable
              as int,
      toAyah: null == toAyah
          ? _self.toAyah
          : toAyah // ignore: cast_nullable_to_non_nullable
              as int,
      isFullSurah: null == isFullSurah
          ? _self.isFullSurah
          : isFullSurah // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// Adds pattern-matching-related methods to [QuranSegment].
extension QuranSegmentPatterns on QuranSegment {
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
    TResult Function(_QuranSegment value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuranSegment() when $default != null:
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
    TResult Function(_QuranSegment value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranSegment():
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
    TResult? Function(_QuranSegment value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranSegment() when $default != null:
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
    TResult Function(int segmentOrder, int surahId, int fromAyah, int toAyah,
            bool isFullSurah)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuranSegment() when $default != null:
        return $default(_that.segmentOrder, _that.surahId, _that.fromAyah,
            _that.toAyah, _that.isFullSurah);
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
    TResult Function(int segmentOrder, int surahId, int fromAyah, int toAyah,
            bool isFullSurah)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranSegment():
        return $default(_that.segmentOrder, _that.surahId, _that.fromAyah,
            _that.toAyah, _that.isFullSurah);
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
    TResult? Function(int segmentOrder, int surahId, int fromAyah, int toAyah,
            bool isFullSurah)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranSegment() when $default != null:
        return $default(_that.segmentOrder, _that.surahId, _that.fromAyah,
            _that.toAyah, _that.isFullSurah);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _QuranSegment extends QuranSegment {
  const _QuranSegment(
      {required this.segmentOrder,
      required this.surahId,
      required this.fromAyah,
      required this.toAyah,
      this.isFullSurah = false})
      : super._();
  factory _QuranSegment.fromJson(Map<String, dynamic> json) =>
      _$QuranSegmentFromJson(json);

  @override
  final int segmentOrder;
  @override
  final int surahId;
  @override
  final int fromAyah;
  @override
  final int toAyah;
  @override
  @JsonKey()
  final bool isFullSurah;

  /// Create a copy of QuranSegment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$QuranSegmentCopyWith<_QuranSegment> get copyWith =>
      __$QuranSegmentCopyWithImpl<_QuranSegment>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$QuranSegmentToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _QuranSegment &&
            (identical(other.segmentOrder, segmentOrder) ||
                other.segmentOrder == segmentOrder) &&
            (identical(other.surahId, surahId) || other.surahId == surahId) &&
            (identical(other.fromAyah, fromAyah) ||
                other.fromAyah == fromAyah) &&
            (identical(other.toAyah, toAyah) || other.toAyah == toAyah) &&
            (identical(other.isFullSurah, isFullSurah) ||
                other.isFullSurah == isFullSurah));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, segmentOrder, surahId, fromAyah, toAyah, isFullSurah);

  @override
  String toString() {
    return 'QuranSegment(segmentOrder: $segmentOrder, surahId: $surahId, fromAyah: $fromAyah, toAyah: $toAyah, isFullSurah: $isFullSurah)';
  }
}

/// @nodoc
abstract mixin class _$QuranSegmentCopyWith<$Res>
    implements $QuranSegmentCopyWith<$Res> {
  factory _$QuranSegmentCopyWith(
          _QuranSegment value, $Res Function(_QuranSegment) _then) =
      __$QuranSegmentCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int segmentOrder,
      int surahId,
      int fromAyah,
      int toAyah,
      bool isFullSurah});
}

/// @nodoc
class __$QuranSegmentCopyWithImpl<$Res>
    implements _$QuranSegmentCopyWith<$Res> {
  __$QuranSegmentCopyWithImpl(this._self, this._then);

  final _QuranSegment _self;
  final $Res Function(_QuranSegment) _then;

  /// Create a copy of QuranSegment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? segmentOrder = null,
    Object? surahId = null,
    Object? fromAyah = null,
    Object? toAyah = null,
    Object? isFullSurah = null,
  }) {
    return _then(_QuranSegment(
      segmentOrder: null == segmentOrder
          ? _self.segmentOrder
          : segmentOrder // ignore: cast_nullable_to_non_nullable
              as int,
      surahId: null == surahId
          ? _self.surahId
          : surahId // ignore: cast_nullable_to_non_nullable
              as int,
      fromAyah: null == fromAyah
          ? _self.fromAyah
          : fromAyah // ignore: cast_nullable_to_non_nullable
              as int,
      toAyah: null == toAyah
          ? _self.toAyah
          : toAyah // ignore: cast_nullable_to_non_nullable
              as int,
      isFullSurah: null == isFullSurah
          ? _self.isFullSurah
          : isFullSurah // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
mixin _$QuranPortion {
  RecitationType get recitationType;
  SelectionMode get selectionMode;
  List<QuranSegment> get segments;
  String get portionLabelAr;
  int? get fromPage;
  int? get toPage;
  int? get juzNumber;
  int? get fromQuarter;
  int? get toQuarter;

  /// Create a copy of QuranPortion
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $QuranPortionCopyWith<QuranPortion> get copyWith =>
      _$QuranPortionCopyWithImpl<QuranPortion>(
          this as QuranPortion, _$identity);

  /// Serializes this QuranPortion to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is QuranPortion &&
            (identical(other.recitationType, recitationType) ||
                other.recitationType == recitationType) &&
            (identical(other.selectionMode, selectionMode) ||
                other.selectionMode == selectionMode) &&
            const DeepCollectionEquality().equals(other.segments, segments) &&
            (identical(other.portionLabelAr, portionLabelAr) ||
                other.portionLabelAr == portionLabelAr) &&
            (identical(other.fromPage, fromPage) ||
                other.fromPage == fromPage) &&
            (identical(other.toPage, toPage) || other.toPage == toPage) &&
            (identical(other.juzNumber, juzNumber) ||
                other.juzNumber == juzNumber) &&
            (identical(other.fromQuarter, fromQuarter) ||
                other.fromQuarter == fromQuarter) &&
            (identical(other.toQuarter, toQuarter) ||
                other.toQuarter == toQuarter));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      recitationType,
      selectionMode,
      const DeepCollectionEquality().hash(segments),
      portionLabelAr,
      fromPage,
      toPage,
      juzNumber,
      fromQuarter,
      toQuarter);

  @override
  String toString() {
    return 'QuranPortion(recitationType: $recitationType, selectionMode: $selectionMode, segments: $segments, portionLabelAr: $portionLabelAr, fromPage: $fromPage, toPage: $toPage, juzNumber: $juzNumber, fromQuarter: $fromQuarter, toQuarter: $toQuarter)';
  }
}

/// @nodoc
abstract mixin class $QuranPortionCopyWith<$Res> {
  factory $QuranPortionCopyWith(
          QuranPortion value, $Res Function(QuranPortion) _then) =
      _$QuranPortionCopyWithImpl;
  @useResult
  $Res call(
      {RecitationType recitationType,
      SelectionMode selectionMode,
      List<QuranSegment> segments,
      String portionLabelAr,
      int? fromPage,
      int? toPage,
      int? juzNumber,
      int? fromQuarter,
      int? toQuarter});
}

/// @nodoc
class _$QuranPortionCopyWithImpl<$Res> implements $QuranPortionCopyWith<$Res> {
  _$QuranPortionCopyWithImpl(this._self, this._then);

  final QuranPortion _self;
  final $Res Function(QuranPortion) _then;

  /// Create a copy of QuranPortion
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? recitationType = null,
    Object? selectionMode = null,
    Object? segments = null,
    Object? portionLabelAr = null,
    Object? fromPage = freezed,
    Object? toPage = freezed,
    Object? juzNumber = freezed,
    Object? fromQuarter = freezed,
    Object? toQuarter = freezed,
  }) {
    return _then(_self.copyWith(
      recitationType: null == recitationType
          ? _self.recitationType
          : recitationType // ignore: cast_nullable_to_non_nullable
              as RecitationType,
      selectionMode: null == selectionMode
          ? _self.selectionMode
          : selectionMode // ignore: cast_nullable_to_non_nullable
              as SelectionMode,
      segments: null == segments
          ? _self.segments
          : segments // ignore: cast_nullable_to_non_nullable
              as List<QuranSegment>,
      portionLabelAr: null == portionLabelAr
          ? _self.portionLabelAr
          : portionLabelAr // ignore: cast_nullable_to_non_nullable
              as String,
      fromPage: freezed == fromPage
          ? _self.fromPage
          : fromPage // ignore: cast_nullable_to_non_nullable
              as int?,
      toPage: freezed == toPage
          ? _self.toPage
          : toPage // ignore: cast_nullable_to_non_nullable
              as int?,
      juzNumber: freezed == juzNumber
          ? _self.juzNumber
          : juzNumber // ignore: cast_nullable_to_non_nullable
              as int?,
      fromQuarter: freezed == fromQuarter
          ? _self.fromQuarter
          : fromQuarter // ignore: cast_nullable_to_non_nullable
              as int?,
      toQuarter: freezed == toQuarter
          ? _self.toQuarter
          : toQuarter // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// Adds pattern-matching-related methods to [QuranPortion].
extension QuranPortionPatterns on QuranPortion {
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
    TResult Function(_QuranPortion value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuranPortion() when $default != null:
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
    TResult Function(_QuranPortion value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranPortion():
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
    TResult? Function(_QuranPortion value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranPortion() when $default != null:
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
            RecitationType recitationType,
            SelectionMode selectionMode,
            List<QuranSegment> segments,
            String portionLabelAr,
            int? fromPage,
            int? toPage,
            int? juzNumber,
            int? fromQuarter,
            int? toQuarter)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuranPortion() when $default != null:
        return $default(
            _that.recitationType,
            _that.selectionMode,
            _that.segments,
            _that.portionLabelAr,
            _that.fromPage,
            _that.toPage,
            _that.juzNumber,
            _that.fromQuarter,
            _that.toQuarter);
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
            RecitationType recitationType,
            SelectionMode selectionMode,
            List<QuranSegment> segments,
            String portionLabelAr,
            int? fromPage,
            int? toPage,
            int? juzNumber,
            int? fromQuarter,
            int? toQuarter)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranPortion():
        return $default(
            _that.recitationType,
            _that.selectionMode,
            _that.segments,
            _that.portionLabelAr,
            _that.fromPage,
            _that.toPage,
            _that.juzNumber,
            _that.fromQuarter,
            _that.toQuarter);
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
            RecitationType recitationType,
            SelectionMode selectionMode,
            List<QuranSegment> segments,
            String portionLabelAr,
            int? fromPage,
            int? toPage,
            int? juzNumber,
            int? fromQuarter,
            int? toQuarter)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuranPortion() when $default != null:
        return $default(
            _that.recitationType,
            _that.selectionMode,
            _that.segments,
            _that.portionLabelAr,
            _that.fromPage,
            _that.toPage,
            _that.juzNumber,
            _that.fromQuarter,
            _that.toQuarter);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _QuranPortion extends QuranPortion {
  const _QuranPortion(
      {required this.recitationType,
      required this.selectionMode,
      required final List<QuranSegment> segments,
      required this.portionLabelAr,
      this.fromPage,
      this.toPage,
      this.juzNumber,
      this.fromQuarter,
      this.toQuarter})
      : _segments = segments,
        super._();
  factory _QuranPortion.fromJson(Map<String, dynamic> json) =>
      _$QuranPortionFromJson(json);

  @override
  final RecitationType recitationType;
  @override
  final SelectionMode selectionMode;
  final List<QuranSegment> _segments;
  @override
  List<QuranSegment> get segments {
    if (_segments is EqualUnmodifiableListView) return _segments;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_segments);
  }

  @override
  final String portionLabelAr;
  @override
  final int? fromPage;
  @override
  final int? toPage;
  @override
  final int? juzNumber;
  @override
  final int? fromQuarter;
  @override
  final int? toQuarter;

  /// Create a copy of QuranPortion
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$QuranPortionCopyWith<_QuranPortion> get copyWith =>
      __$QuranPortionCopyWithImpl<_QuranPortion>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$QuranPortionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _QuranPortion &&
            (identical(other.recitationType, recitationType) ||
                other.recitationType == recitationType) &&
            (identical(other.selectionMode, selectionMode) ||
                other.selectionMode == selectionMode) &&
            const DeepCollectionEquality().equals(other._segments, _segments) &&
            (identical(other.portionLabelAr, portionLabelAr) ||
                other.portionLabelAr == portionLabelAr) &&
            (identical(other.fromPage, fromPage) ||
                other.fromPage == fromPage) &&
            (identical(other.toPage, toPage) || other.toPage == toPage) &&
            (identical(other.juzNumber, juzNumber) ||
                other.juzNumber == juzNumber) &&
            (identical(other.fromQuarter, fromQuarter) ||
                other.fromQuarter == fromQuarter) &&
            (identical(other.toQuarter, toQuarter) ||
                other.toQuarter == toQuarter));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      recitationType,
      selectionMode,
      const DeepCollectionEquality().hash(_segments),
      portionLabelAr,
      fromPage,
      toPage,
      juzNumber,
      fromQuarter,
      toQuarter);

  @override
  String toString() {
    return 'QuranPortion(recitationType: $recitationType, selectionMode: $selectionMode, segments: $segments, portionLabelAr: $portionLabelAr, fromPage: $fromPage, toPage: $toPage, juzNumber: $juzNumber, fromQuarter: $fromQuarter, toQuarter: $toQuarter)';
  }
}

/// @nodoc
abstract mixin class _$QuranPortionCopyWith<$Res>
    implements $QuranPortionCopyWith<$Res> {
  factory _$QuranPortionCopyWith(
          _QuranPortion value, $Res Function(_QuranPortion) _then) =
      __$QuranPortionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {RecitationType recitationType,
      SelectionMode selectionMode,
      List<QuranSegment> segments,
      String portionLabelAr,
      int? fromPage,
      int? toPage,
      int? juzNumber,
      int? fromQuarter,
      int? toQuarter});
}

/// @nodoc
class __$QuranPortionCopyWithImpl<$Res>
    implements _$QuranPortionCopyWith<$Res> {
  __$QuranPortionCopyWithImpl(this._self, this._then);

  final _QuranPortion _self;
  final $Res Function(_QuranPortion) _then;

  /// Create a copy of QuranPortion
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? recitationType = null,
    Object? selectionMode = null,
    Object? segments = null,
    Object? portionLabelAr = null,
    Object? fromPage = freezed,
    Object? toPage = freezed,
    Object? juzNumber = freezed,
    Object? fromQuarter = freezed,
    Object? toQuarter = freezed,
  }) {
    return _then(_QuranPortion(
      recitationType: null == recitationType
          ? _self.recitationType
          : recitationType // ignore: cast_nullable_to_non_nullable
              as RecitationType,
      selectionMode: null == selectionMode
          ? _self.selectionMode
          : selectionMode // ignore: cast_nullable_to_non_nullable
              as SelectionMode,
      segments: null == segments
          ? _self._segments
          : segments // ignore: cast_nullable_to_non_nullable
              as List<QuranSegment>,
      portionLabelAr: null == portionLabelAr
          ? _self.portionLabelAr
          : portionLabelAr // ignore: cast_nullable_to_non_nullable
              as String,
      fromPage: freezed == fromPage
          ? _self.fromPage
          : fromPage // ignore: cast_nullable_to_non_nullable
              as int?,
      toPage: freezed == toPage
          ? _self.toPage
          : toPage // ignore: cast_nullable_to_non_nullable
              as int?,
      juzNumber: freezed == juzNumber
          ? _self.juzNumber
          : juzNumber // ignore: cast_nullable_to_non_nullable
              as int?,
      fromQuarter: freezed == fromQuarter
          ? _self.fromQuarter
          : fromQuarter // ignore: cast_nullable_to_non_nullable
              as int?,
      toQuarter: freezed == toQuarter
          ? _self.toQuarter
          : toQuarter // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
mixin _$QuarterIntersection {
  int get globalQuarter;
  int get juzNumber;
  int get quarterIndex;
  int get coveredAyahs;
  int get totalQuarterAyahs;

  /// Create a copy of QuarterIntersection
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $QuarterIntersectionCopyWith<QuarterIntersection> get copyWith =>
      _$QuarterIntersectionCopyWithImpl<QuarterIntersection>(
          this as QuarterIntersection, _$identity);

  /// Serializes this QuarterIntersection to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is QuarterIntersection &&
            (identical(other.globalQuarter, globalQuarter) ||
                other.globalQuarter == globalQuarter) &&
            (identical(other.juzNumber, juzNumber) ||
                other.juzNumber == juzNumber) &&
            (identical(other.quarterIndex, quarterIndex) ||
                other.quarterIndex == quarterIndex) &&
            (identical(other.coveredAyahs, coveredAyahs) ||
                other.coveredAyahs == coveredAyahs) &&
            (identical(other.totalQuarterAyahs, totalQuarterAyahs) ||
                other.totalQuarterAyahs == totalQuarterAyahs));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, globalQuarter, juzNumber,
      quarterIndex, coveredAyahs, totalQuarterAyahs);

  @override
  String toString() {
    return 'QuarterIntersection(globalQuarter: $globalQuarter, juzNumber: $juzNumber, quarterIndex: $quarterIndex, coveredAyahs: $coveredAyahs, totalQuarterAyahs: $totalQuarterAyahs)';
  }
}

/// @nodoc
abstract mixin class $QuarterIntersectionCopyWith<$Res> {
  factory $QuarterIntersectionCopyWith(
          QuarterIntersection value, $Res Function(QuarterIntersection) _then) =
      _$QuarterIntersectionCopyWithImpl;
  @useResult
  $Res call(
      {int globalQuarter,
      int juzNumber,
      int quarterIndex,
      int coveredAyahs,
      int totalQuarterAyahs});
}

/// @nodoc
class _$QuarterIntersectionCopyWithImpl<$Res>
    implements $QuarterIntersectionCopyWith<$Res> {
  _$QuarterIntersectionCopyWithImpl(this._self, this._then);

  final QuarterIntersection _self;
  final $Res Function(QuarterIntersection) _then;

  /// Create a copy of QuarterIntersection
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? globalQuarter = null,
    Object? juzNumber = null,
    Object? quarterIndex = null,
    Object? coveredAyahs = null,
    Object? totalQuarterAyahs = null,
  }) {
    return _then(_self.copyWith(
      globalQuarter: null == globalQuarter
          ? _self.globalQuarter
          : globalQuarter // ignore: cast_nullable_to_non_nullable
              as int,
      juzNumber: null == juzNumber
          ? _self.juzNumber
          : juzNumber // ignore: cast_nullable_to_non_nullable
              as int,
      quarterIndex: null == quarterIndex
          ? _self.quarterIndex
          : quarterIndex // ignore: cast_nullable_to_non_nullable
              as int,
      coveredAyahs: null == coveredAyahs
          ? _self.coveredAyahs
          : coveredAyahs // ignore: cast_nullable_to_non_nullable
              as int,
      totalQuarterAyahs: null == totalQuarterAyahs
          ? _self.totalQuarterAyahs
          : totalQuarterAyahs // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [QuarterIntersection].
extension QuarterIntersectionPatterns on QuarterIntersection {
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
    TResult Function(_QuarterIntersection value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection() when $default != null:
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
    TResult Function(_QuarterIntersection value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection():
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
    TResult? Function(_QuarterIntersection value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection() when $default != null:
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
    TResult Function(int globalQuarter, int juzNumber, int quarterIndex,
            int coveredAyahs, int totalQuarterAyahs)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection() when $default != null:
        return $default(_that.globalQuarter, _that.juzNumber,
            _that.quarterIndex, _that.coveredAyahs, _that.totalQuarterAyahs);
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
    TResult Function(int globalQuarter, int juzNumber, int quarterIndex,
            int coveredAyahs, int totalQuarterAyahs)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection():
        return $default(_that.globalQuarter, _that.juzNumber,
            _that.quarterIndex, _that.coveredAyahs, _that.totalQuarterAyahs);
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
    TResult? Function(int globalQuarter, int juzNumber, int quarterIndex,
            int coveredAyahs, int totalQuarterAyahs)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _QuarterIntersection() when $default != null:
        return $default(_that.globalQuarter, _that.juzNumber,
            _that.quarterIndex, _that.coveredAyahs, _that.totalQuarterAyahs);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _QuarterIntersection extends QuarterIntersection {
  const _QuarterIntersection(
      {required this.globalQuarter,
      required this.juzNumber,
      required this.quarterIndex,
      required this.coveredAyahs,
      required this.totalQuarterAyahs})
      : super._();
  factory _QuarterIntersection.fromJson(Map<String, dynamic> json) =>
      _$QuarterIntersectionFromJson(json);

  @override
  final int globalQuarter;
  @override
  final int juzNumber;
  @override
  final int quarterIndex;
  @override
  final int coveredAyahs;
  @override
  final int totalQuarterAyahs;

  /// Create a copy of QuarterIntersection
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$QuarterIntersectionCopyWith<_QuarterIntersection> get copyWith =>
      __$QuarterIntersectionCopyWithImpl<_QuarterIntersection>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$QuarterIntersectionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _QuarterIntersection &&
            (identical(other.globalQuarter, globalQuarter) ||
                other.globalQuarter == globalQuarter) &&
            (identical(other.juzNumber, juzNumber) ||
                other.juzNumber == juzNumber) &&
            (identical(other.quarterIndex, quarterIndex) ||
                other.quarterIndex == quarterIndex) &&
            (identical(other.coveredAyahs, coveredAyahs) ||
                other.coveredAyahs == coveredAyahs) &&
            (identical(other.totalQuarterAyahs, totalQuarterAyahs) ||
                other.totalQuarterAyahs == totalQuarterAyahs));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, globalQuarter, juzNumber,
      quarterIndex, coveredAyahs, totalQuarterAyahs);

  @override
  String toString() {
    return 'QuarterIntersection(globalQuarter: $globalQuarter, juzNumber: $juzNumber, quarterIndex: $quarterIndex, coveredAyahs: $coveredAyahs, totalQuarterAyahs: $totalQuarterAyahs)';
  }
}

/// @nodoc
abstract mixin class _$QuarterIntersectionCopyWith<$Res>
    implements $QuarterIntersectionCopyWith<$Res> {
  factory _$QuarterIntersectionCopyWith(_QuarterIntersection value,
          $Res Function(_QuarterIntersection) _then) =
      __$QuarterIntersectionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int globalQuarter,
      int juzNumber,
      int quarterIndex,
      int coveredAyahs,
      int totalQuarterAyahs});
}

/// @nodoc
class __$QuarterIntersectionCopyWithImpl<$Res>
    implements _$QuarterIntersectionCopyWith<$Res> {
  __$QuarterIntersectionCopyWithImpl(this._self, this._then);

  final _QuarterIntersection _self;
  final $Res Function(_QuarterIntersection) _then;

  /// Create a copy of QuarterIntersection
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? globalQuarter = null,
    Object? juzNumber = null,
    Object? quarterIndex = null,
    Object? coveredAyahs = null,
    Object? totalQuarterAyahs = null,
  }) {
    return _then(_QuarterIntersection(
      globalQuarter: null == globalQuarter
          ? _self.globalQuarter
          : globalQuarter // ignore: cast_nullable_to_non_nullable
              as int,
      juzNumber: null == juzNumber
          ? _self.juzNumber
          : juzNumber // ignore: cast_nullable_to_non_nullable
              as int,
      quarterIndex: null == quarterIndex
          ? _self.quarterIndex
          : quarterIndex // ignore: cast_nullable_to_non_nullable
              as int,
      coveredAyahs: null == coveredAyahs
          ? _self.coveredAyahs
          : coveredAyahs // ignore: cast_nullable_to_non_nullable
              as int,
      totalQuarterAyahs: null == totalQuarterAyahs
          ? _self.totalQuarterAyahs
          : totalQuarterAyahs // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

// dart format on
