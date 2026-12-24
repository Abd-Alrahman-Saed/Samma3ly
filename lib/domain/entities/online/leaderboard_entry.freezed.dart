// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'leaderboard_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LeaderboardEntry {
  int get rank;
  String? get studentId;
  String get displayName;
  bool get isMe;
  bool get isFounder;
  int get streakDays;
  int get longestStreakDays;
  double? get overallScore;
  int get memorizedJuzCount;
  int get totalEvaluatedCount;
  int get badgeCount;

  /// Create a copy of LeaderboardEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LeaderboardEntryCopyWith<LeaderboardEntry> get copyWith =>
      _$LeaderboardEntryCopyWithImpl<LeaderboardEntry>(
          this as LeaderboardEntry, _$identity);

  /// Serializes this LeaderboardEntry to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LeaderboardEntry &&
            (identical(other.rank, rank) || other.rank == rank) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.isMe, isMe) || other.isMe == isMe) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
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
                other.badgeCount == badgeCount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      rank,
      studentId,
      displayName,
      isMe,
      isFounder,
      streakDays,
      longestStreakDays,
      overallScore,
      memorizedJuzCount,
      totalEvaluatedCount,
      badgeCount);

  @override
  String toString() {
    return 'LeaderboardEntry(rank: $rank, studentId: $studentId, displayName: $displayName, isMe: $isMe, isFounder: $isFounder, streakDays: $streakDays, longestStreakDays: $longestStreakDays, overallScore: $overallScore, memorizedJuzCount: $memorizedJuzCount, totalEvaluatedCount: $totalEvaluatedCount, badgeCount: $badgeCount)';
  }
}

/// @nodoc
abstract mixin class $LeaderboardEntryCopyWith<$Res> {
  factory $LeaderboardEntryCopyWith(
          LeaderboardEntry value, $Res Function(LeaderboardEntry) _then) =
      _$LeaderboardEntryCopyWithImpl;
  @useResult
  $Res call(
      {int rank,
      String? studentId,
      String displayName,
      bool isMe,
      bool isFounder,
      int streakDays,
      int longestStreakDays,
      double? overallScore,
      int memorizedJuzCount,
      int totalEvaluatedCount,
      int badgeCount});
}

/// @nodoc
class _$LeaderboardEntryCopyWithImpl<$Res>
    implements $LeaderboardEntryCopyWith<$Res> {
  _$LeaderboardEntryCopyWithImpl(this._self, this._then);

  final LeaderboardEntry _self;
  final $Res Function(LeaderboardEntry) _then;

  /// Create a copy of LeaderboardEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? rank = null,
    Object? studentId = freezed,
    Object? displayName = null,
    Object? isMe = null,
    Object? isFounder = null,
    Object? streakDays = null,
    Object? longestStreakDays = null,
    Object? overallScore = freezed,
    Object? memorizedJuzCount = null,
    Object? totalEvaluatedCount = null,
    Object? badgeCount = null,
  }) {
    return _then(_self.copyWith(
      rank: null == rank
          ? _self.rank
          : rank // ignore: cast_nullable_to_non_nullable
              as int,
      studentId: freezed == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String?,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      isMe: null == isMe
          ? _self.isMe
          : isMe // ignore: cast_nullable_to_non_nullable
              as bool,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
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
    ));
  }
}

/// Adds pattern-matching-related methods to [LeaderboardEntry].
extension LeaderboardEntryPatterns on LeaderboardEntry {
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
    TResult Function(_LeaderboardEntry value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry() when $default != null:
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
    TResult Function(_LeaderboardEntry value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry():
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
    TResult? Function(_LeaderboardEntry value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry() when $default != null:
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
            int rank,
            String? studentId,
            String displayName,
            bool isMe,
            bool isFounder,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry() when $default != null:
        return $default(
            _that.rank,
            _that.studentId,
            _that.displayName,
            _that.isMe,
            _that.isFounder,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount);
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
            int rank,
            String? studentId,
            String displayName,
            bool isMe,
            bool isFounder,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry():
        return $default(
            _that.rank,
            _that.studentId,
            _that.displayName,
            _that.isMe,
            _that.isFounder,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount);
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
            int rank,
            String? studentId,
            String displayName,
            bool isMe,
            bool isFounder,
            int streakDays,
            int longestStreakDays,
            double? overallScore,
            int memorizedJuzCount,
            int totalEvaluatedCount,
            int badgeCount)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LeaderboardEntry() when $default != null:
        return $default(
            _that.rank,
            _that.studentId,
            _that.displayName,
            _that.isMe,
            _that.isFounder,
            _that.streakDays,
            _that.longestStreakDays,
            _that.overallScore,
            _that.memorizedJuzCount,
            _that.totalEvaluatedCount,
            _that.badgeCount);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _LeaderboardEntry implements LeaderboardEntry {
  const _LeaderboardEntry(
      {required this.rank,
      this.studentId,
      required this.displayName,
      this.isMe = false,
      this.isFounder = false,
      this.streakDays = 0,
      this.longestStreakDays = 0,
      this.overallScore,
      this.memorizedJuzCount = 0,
      this.totalEvaluatedCount = 0,
      this.badgeCount = 0});
  factory _LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      _$LeaderboardEntryFromJson(json);

  @override
  final int rank;
  @override
  final String? studentId;
  @override
  final String displayName;
  @override
  @JsonKey()
  final bool isMe;
  @override
  @JsonKey()
  final bool isFounder;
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

  /// Create a copy of LeaderboardEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LeaderboardEntryCopyWith<_LeaderboardEntry> get copyWith =>
      __$LeaderboardEntryCopyWithImpl<_LeaderboardEntry>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$LeaderboardEntryToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LeaderboardEntry &&
            (identical(other.rank, rank) || other.rank == rank) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.isMe, isMe) || other.isMe == isMe) &&
            (identical(other.isFounder, isFounder) ||
                other.isFounder == isFounder) &&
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
                other.badgeCount == badgeCount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      rank,
      studentId,
      displayName,
      isMe,
      isFounder,
      streakDays,
      longestStreakDays,
      overallScore,
      memorizedJuzCount,
      totalEvaluatedCount,
      badgeCount);

  @override
  String toString() {
    return 'LeaderboardEntry(rank: $rank, studentId: $studentId, displayName: $displayName, isMe: $isMe, isFounder: $isFounder, streakDays: $streakDays, longestStreakDays: $longestStreakDays, overallScore: $overallScore, memorizedJuzCount: $memorizedJuzCount, totalEvaluatedCount: $totalEvaluatedCount, badgeCount: $badgeCount)';
  }
}

/// @nodoc
abstract mixin class _$LeaderboardEntryCopyWith<$Res>
    implements $LeaderboardEntryCopyWith<$Res> {
  factory _$LeaderboardEntryCopyWith(
          _LeaderboardEntry value, $Res Function(_LeaderboardEntry) _then) =
      __$LeaderboardEntryCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int rank,
      String? studentId,
      String displayName,
      bool isMe,
      bool isFounder,
      int streakDays,
      int longestStreakDays,
      double? overallScore,
      int memorizedJuzCount,
      int totalEvaluatedCount,
      int badgeCount});
}

/// @nodoc
class __$LeaderboardEntryCopyWithImpl<$Res>
    implements _$LeaderboardEntryCopyWith<$Res> {
  __$LeaderboardEntryCopyWithImpl(this._self, this._then);

  final _LeaderboardEntry _self;
  final $Res Function(_LeaderboardEntry) _then;

  /// Create a copy of LeaderboardEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rank = null,
    Object? studentId = freezed,
    Object? displayName = null,
    Object? isMe = null,
    Object? isFounder = null,
    Object? streakDays = null,
    Object? longestStreakDays = null,
    Object? overallScore = freezed,
    Object? memorizedJuzCount = null,
    Object? totalEvaluatedCount = null,
    Object? badgeCount = null,
  }) {
    return _then(_LeaderboardEntry(
      rank: null == rank
          ? _self.rank
          : rank // ignore: cast_nullable_to_non_nullable
              as int,
      studentId: freezed == studentId
          ? _self.studentId
          : studentId // ignore: cast_nullable_to_non_nullable
              as String?,
      displayName: null == displayName
          ? _self.displayName
          : displayName // ignore: cast_nullable_to_non_nullable
              as String,
      isMe: null == isMe
          ? _self.isMe
          : isMe // ignore: cast_nullable_to_non_nullable
              as bool,
      isFounder: null == isFounder
          ? _self.isFounder
          : isFounder // ignore: cast_nullable_to_non_nullable
              as bool,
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
    ));
  }
}

/// @nodoc
mixin _$TeacherLeaderboard {
  String get teacherId;
  String get teacherDisplayName;
  DateTime get generatedAt;
  List<LeaderboardEntry> get entries;

  /// Create a copy of TeacherLeaderboard
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TeacherLeaderboardCopyWith<TeacherLeaderboard> get copyWith =>
      _$TeacherLeaderboardCopyWithImpl<TeacherLeaderboard>(
          this as TeacherLeaderboard, _$identity);

  /// Serializes this TeacherLeaderboard to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TeacherLeaderboard &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.generatedAt, generatedAt) ||
                other.generatedAt == generatedAt) &&
            const DeepCollectionEquality().equals(other.entries, entries));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, teacherId, teacherDisplayName,
      generatedAt, const DeepCollectionEquality().hash(entries));

  @override
  String toString() {
    return 'TeacherLeaderboard(teacherId: $teacherId, teacherDisplayName: $teacherDisplayName, generatedAt: $generatedAt, entries: $entries)';
  }
}

/// @nodoc
abstract mixin class $TeacherLeaderboardCopyWith<$Res> {
  factory $TeacherLeaderboardCopyWith(
          TeacherLeaderboard value, $Res Function(TeacherLeaderboard) _then) =
      _$TeacherLeaderboardCopyWithImpl;
  @useResult
  $Res call(
      {String teacherId,
      String teacherDisplayName,
      DateTime generatedAt,
      List<LeaderboardEntry> entries});
}

/// @nodoc
class _$TeacherLeaderboardCopyWithImpl<$Res>
    implements $TeacherLeaderboardCopyWith<$Res> {
  _$TeacherLeaderboardCopyWithImpl(this._self, this._then);

  final TeacherLeaderboard _self;
  final $Res Function(TeacherLeaderboard) _then;

  /// Create a copy of TeacherLeaderboard
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? teacherId = null,
    Object? teacherDisplayName = null,
    Object? generatedAt = null,
    Object? entries = null,
  }) {
    return _then(_self.copyWith(
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherDisplayName: null == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String,
      generatedAt: null == generatedAt
          ? _self.generatedAt
          : generatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      entries: null == entries
          ? _self.entries
          : entries // ignore: cast_nullable_to_non_nullable
              as List<LeaderboardEntry>,
    ));
  }
}

/// Adds pattern-matching-related methods to [TeacherLeaderboard].
extension TeacherLeaderboardPatterns on TeacherLeaderboard {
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
    TResult Function(_TeacherLeaderboard value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard() when $default != null:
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
    TResult Function(_TeacherLeaderboard value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard():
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
    TResult? Function(_TeacherLeaderboard value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard() when $default != null:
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
    TResult Function(String teacherId, String teacherDisplayName,
            DateTime generatedAt, List<LeaderboardEntry> entries)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard() when $default != null:
        return $default(_that.teacherId, _that.teacherDisplayName,
            _that.generatedAt, _that.entries);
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
    TResult Function(String teacherId, String teacherDisplayName,
            DateTime generatedAt, List<LeaderboardEntry> entries)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard():
        return $default(_that.teacherId, _that.teacherDisplayName,
            _that.generatedAt, _that.entries);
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
    TResult? Function(String teacherId, String teacherDisplayName,
            DateTime generatedAt, List<LeaderboardEntry> entries)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TeacherLeaderboard() when $default != null:
        return $default(_that.teacherId, _that.teacherDisplayName,
            _that.generatedAt, _that.entries);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _TeacherLeaderboard implements TeacherLeaderboard {
  const _TeacherLeaderboard(
      {required this.teacherId,
      required this.teacherDisplayName,
      required this.generatedAt,
      final List<LeaderboardEntry> entries = const []})
      : _entries = entries;
  factory _TeacherLeaderboard.fromJson(Map<String, dynamic> json) =>
      _$TeacherLeaderboardFromJson(json);

  @override
  final String teacherId;
  @override
  final String teacherDisplayName;
  @override
  final DateTime generatedAt;
  final List<LeaderboardEntry> _entries;
  @override
  @JsonKey()
  List<LeaderboardEntry> get entries {
    if (_entries is EqualUnmodifiableListView) return _entries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_entries);
  }

  /// Create a copy of TeacherLeaderboard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TeacherLeaderboardCopyWith<_TeacherLeaderboard> get copyWith =>
      __$TeacherLeaderboardCopyWithImpl<_TeacherLeaderboard>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$TeacherLeaderboardToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TeacherLeaderboard &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.generatedAt, generatedAt) ||
                other.generatedAt == generatedAt) &&
            const DeepCollectionEquality().equals(other._entries, _entries));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, teacherId, teacherDisplayName,
      generatedAt, const DeepCollectionEquality().hash(_entries));

  @override
  String toString() {
    return 'TeacherLeaderboard(teacherId: $teacherId, teacherDisplayName: $teacherDisplayName, generatedAt: $generatedAt, entries: $entries)';
  }
}

/// @nodoc
abstract mixin class _$TeacherLeaderboardCopyWith<$Res>
    implements $TeacherLeaderboardCopyWith<$Res> {
  factory _$TeacherLeaderboardCopyWith(
          _TeacherLeaderboard value, $Res Function(_TeacherLeaderboard) _then) =
      __$TeacherLeaderboardCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String teacherId,
      String teacherDisplayName,
      DateTime generatedAt,
      List<LeaderboardEntry> entries});
}

/// @nodoc
class __$TeacherLeaderboardCopyWithImpl<$Res>
    implements _$TeacherLeaderboardCopyWith<$Res> {
  __$TeacherLeaderboardCopyWithImpl(this._self, this._then);

  final _TeacherLeaderboard _self;
  final $Res Function(_TeacherLeaderboard) _then;

  /// Create a copy of TeacherLeaderboard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? teacherId = null,
    Object? teacherDisplayName = null,
    Object? generatedAt = null,
    Object? entries = null,
  }) {
    return _then(_TeacherLeaderboard(
      teacherId: null == teacherId
          ? _self.teacherId
          : teacherId // ignore: cast_nullable_to_non_nullable
              as String,
      teacherDisplayName: null == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String,
      generatedAt: null == generatedAt
          ? _self.generatedAt
          : generatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      entries: null == entries
          ? _self._entries
          : entries // ignore: cast_nullable_to_non_nullable
              as List<LeaderboardEntry>,
    ));
  }
}

// dart format on
