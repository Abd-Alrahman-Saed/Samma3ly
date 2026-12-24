// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recitation_evaluation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecitationEvaluation {
  String get id;
  String get submissionId;
  String get teacherId;
  String get studentId;
  EvaluationStatus get status;
  String? get recitationOutcome;
  double? get memorizationScore;
  double? get tajweedScore;
  double? get fluencyScore;
  double? get accuracyScore;
  double? get finalScore;
  String? get generalNotes;
  int get editVersion;
  DateTime? get publishedAt;
  DateTime? get editedAt;
  DateTime? get createdAt;
  DateTime? get updatedAt;
  List<TimestampNote> get timestampNotes;
  FeedbackAudioStatus get feedbackAudioStatus;
  int? get feedbackAudioDurationSec;
  int? get feedbackAudioSizeBytes;
  DateTime? get feedbackAudioExpiresAt;

  /// Create a copy of RecitationEvaluation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RecitationEvaluationCopyWith<RecitationEvaluation> get copyWith =>
      _$RecitationEvaluationCopyWithImpl<RecitationEvaluation>(
          this as RecitationEvaluation, _$identity);

  /// Serializes this RecitationEvaluation to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RecitationEvaluation &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.submissionId, submissionId) ||
                other.submissionId == submissionId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.recitationOutcome, recitationOutcome) ||
                other.recitationOutcome == recitationOutcome) &&
            (identical(other.memorizationScore, memorizationScore) ||
                other.memorizationScore == memorizationScore) &&
            (identical(other.tajweedScore, tajweedScore) ||
                other.tajweedScore == tajweedScore) &&
            (identical(other.fluencyScore, fluencyScore) ||
                other.fluencyScore == fluencyScore) &&
            (identical(other.accuracyScore, accuracyScore) ||
                other.accuracyScore == accuracyScore) &&
            (identical(other.finalScore, finalScore) ||
                other.finalScore == finalScore) &&
            (identical(other.generalNotes, generalNotes) ||
                other.generalNotes == generalNotes) &&
            (identical(other.editVersion, editVersion) ||
                other.editVersion == editVersion) &&
            (identical(other.publishedAt, publishedAt) ||
                other.publishedAt == publishedAt) &&
            (identical(other.editedAt, editedAt) ||
                other.editedAt == editedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            const DeepCollectionEquality()
                .equals(other.timestampNotes, timestampNotes) &&
            (identical(other.feedbackAudioStatus, feedbackAudioStatus) ||
                other.feedbackAudioStatus == feedbackAudioStatus) &&
            (identical(
                    other.feedbackAudioDurationSec, feedbackAudioDurationSec) ||
                other.feedbackAudioDurationSec == feedbackAudioDurationSec) &&
            (identical(other.feedbackAudioSizeBytes, feedbackAudioSizeBytes) ||
                other.feedbackAudioSizeBytes == feedbackAudioSizeBytes) &&
            (identical(other.feedbackAudioExpiresAt, feedbackAudioExpiresAt) ||
                other.feedbackAudioExpiresAt == feedbackAudioExpiresAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        submissionId,
        teacherId,
        studentId,
        status,
        recitationOutcome,
        memorizationScore,
        tajweedScore,
        fluencyScore,
        accuracyScore,
        finalScore,
        generalNotes,
        editVersion,
        publishedAt,
        editedAt,
        createdAt,
        updatedAt,
        const DeepCollectionEquality().hash(timestampNotes),
        feedbackAudioStatus,
        feedbackAudioDurationSec,
        feedbackAudioSizeBytes,
        feedbackAudioExpiresAt
      ]);

  @override
  String toString() {
    return 'RecitationEvaluation(id: $id, submissionId: $submissionId, teacherId: $teacherId, studentId: $studentId, status: $status, recitationOutcome: $recitationOutcome, memorizationScore: $memorizationScore, tajweedScore: $tajweedScore, fluencyScore: $fluencyScore, accuracyScore: $accuracyScore, finalScore: $finalScore, generalNotes: $generalNotes, editVersion: $editVersion, publishedAt: $publishedAt, editedAt: $editedAt, createdAt: $createdAt, updatedAt: $updatedAt, timestampNotes: $timestampNotes, feedbackAudioStatus: $feedbackAudioStatus, feedbackAudioDurationSec: $feedbackAudioDurationSec, feedbackAudioSizeBytes: $feedbackAudioSizeBytes, feedbackAudioExpiresAt: $feedbackAudioExpiresAt)';
  }
}

/// @nodoc
abstract mixin class $RecitationEvaluationCopyWith<$Res> {
  factory $RecitationEvaluationCopyWith(RecitationEvaluation value,
          $Res Function(RecitationEvaluation) _then) =
      _$RecitationEvaluationCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String submissionId,
      String teacherId,
      String studentId,
      EvaluationStatus status,
      String? recitationOutcome,
      double? memorizationScore,
      double? tajweedScore,
      double? fluencyScore,
      double? accuracyScore,
      double? finalScore,
      String? generalNotes,
      int editVersion,
      DateTime? publishedAt,
      DateTime? editedAt,
      DateTime? createdAt,
      DateTime? updatedAt,
      List<TimestampNote> timestampNotes,
      FeedbackAudioStatus feedbackAudioStatus,
      int? feedbackAudioDurationSec,
      int? feedbackAudioSizeBytes,
      DateTime? feedbackAudioExpiresAt});
}

/// @nodoc
class _$RecitationEvaluationCopyWithImpl<$Res>
    implements $RecitationEvaluationCopyWith<$Res> {
  _$RecitationEvaluationCopyWithImpl(this._self, this._then);

  final RecitationEvaluation _self;
  final $Res Function(RecitationEvaluation) _then;

  /// Create a copy of RecitationEvaluation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? submissionId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? status = null,
    Object? recitationOutcome = freezed,
    Object? memorizationScore = freezed,
    Object? tajweedScore = freezed,
    Object? fluencyScore = freezed,
    Object? accuracyScore = freezed,
    Object? finalScore = freezed,
    Object? generalNotes = freezed,
    Object? editVersion = null,
    Object? publishedAt = freezed,
    Object? editedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? timestampNotes = null,
    Object? feedbackAudioStatus = null,
    Object? feedbackAudioDurationSec = freezed,
    Object? feedbackAudioSizeBytes = freezed,
    Object? feedbackAudioExpiresAt = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      submissionId: null == submissionId
          ? _self.submissionId
          : submissionId // ignore: cast_nullable_to_non_nullable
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
              as EvaluationStatus,
      recitationOutcome: freezed == recitationOutcome
          ? _self.recitationOutcome
          : recitationOutcome // ignore: cast_nullable_to_non_nullable
              as String?,
      memorizationScore: freezed == memorizationScore
          ? _self.memorizationScore
          : memorizationScore // ignore: cast_nullable_to_non_nullable
              as double?,
      tajweedScore: freezed == tajweedScore
          ? _self.tajweedScore
          : tajweedScore // ignore: cast_nullable_to_non_nullable
              as double?,
      fluencyScore: freezed == fluencyScore
          ? _self.fluencyScore
          : fluencyScore // ignore: cast_nullable_to_non_nullable
              as double?,
      accuracyScore: freezed == accuracyScore
          ? _self.accuracyScore
          : accuracyScore // ignore: cast_nullable_to_non_nullable
              as double?,
      finalScore: freezed == finalScore
          ? _self.finalScore
          : finalScore // ignore: cast_nullable_to_non_nullable
              as double?,
      generalNotes: freezed == generalNotes
          ? _self.generalNotes
          : generalNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      editVersion: null == editVersion
          ? _self.editVersion
          : editVersion // ignore: cast_nullable_to_non_nullable
              as int,
      publishedAt: freezed == publishedAt
          ? _self.publishedAt
          : publishedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      editedAt: freezed == editedAt
          ? _self.editedAt
          : editedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      timestampNotes: null == timestampNotes
          ? _self.timestampNotes
          : timestampNotes // ignore: cast_nullable_to_non_nullable
              as List<TimestampNote>,
      feedbackAudioStatus: null == feedbackAudioStatus
          ? _self.feedbackAudioStatus
          : feedbackAudioStatus // ignore: cast_nullable_to_non_nullable
              as FeedbackAudioStatus,
      feedbackAudioDurationSec: freezed == feedbackAudioDurationSec
          ? _self.feedbackAudioDurationSec
          : feedbackAudioDurationSec // ignore: cast_nullable_to_non_nullable
              as int?,
      feedbackAudioSizeBytes: freezed == feedbackAudioSizeBytes
          ? _self.feedbackAudioSizeBytes
          : feedbackAudioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int?,
      feedbackAudioExpiresAt: freezed == feedbackAudioExpiresAt
          ? _self.feedbackAudioExpiresAt
          : feedbackAudioExpiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// Adds pattern-matching-related methods to [RecitationEvaluation].
extension RecitationEvaluationPatterns on RecitationEvaluation {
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
    TResult Function(_RecitationEvaluation value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation() when $default != null:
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
    TResult Function(_RecitationEvaluation value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation():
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
    TResult? Function(_RecitationEvaluation value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation() when $default != null:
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
            String submissionId,
            String teacherId,
            String studentId,
            EvaluationStatus status,
            String? recitationOutcome,
            double? memorizationScore,
            double? tajweedScore,
            double? fluencyScore,
            double? accuracyScore,
            double? finalScore,
            String? generalNotes,
            int editVersion,
            DateTime? publishedAt,
            DateTime? editedAt,
            DateTime? createdAt,
            DateTime? updatedAt,
            List<TimestampNote> timestampNotes,
            FeedbackAudioStatus feedbackAudioStatus,
            int? feedbackAudioDurationSec,
            int? feedbackAudioSizeBytes,
            DateTime? feedbackAudioExpiresAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation() when $default != null:
        return $default(
            _that.id,
            _that.submissionId,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.recitationOutcome,
            _that.memorizationScore,
            _that.tajweedScore,
            _that.fluencyScore,
            _that.accuracyScore,
            _that.finalScore,
            _that.generalNotes,
            _that.editVersion,
            _that.publishedAt,
            _that.editedAt,
            _that.createdAt,
            _that.updatedAt,
            _that.timestampNotes,
            _that.feedbackAudioStatus,
            _that.feedbackAudioDurationSec,
            _that.feedbackAudioSizeBytes,
            _that.feedbackAudioExpiresAt);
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
            String submissionId,
            String teacherId,
            String studentId,
            EvaluationStatus status,
            String? recitationOutcome,
            double? memorizationScore,
            double? tajweedScore,
            double? fluencyScore,
            double? accuracyScore,
            double? finalScore,
            String? generalNotes,
            int editVersion,
            DateTime? publishedAt,
            DateTime? editedAt,
            DateTime? createdAt,
            DateTime? updatedAt,
            List<TimestampNote> timestampNotes,
            FeedbackAudioStatus feedbackAudioStatus,
            int? feedbackAudioDurationSec,
            int? feedbackAudioSizeBytes,
            DateTime? feedbackAudioExpiresAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation():
        return $default(
            _that.id,
            _that.submissionId,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.recitationOutcome,
            _that.memorizationScore,
            _that.tajweedScore,
            _that.fluencyScore,
            _that.accuracyScore,
            _that.finalScore,
            _that.generalNotes,
            _that.editVersion,
            _that.publishedAt,
            _that.editedAt,
            _that.createdAt,
            _that.updatedAt,
            _that.timestampNotes,
            _that.feedbackAudioStatus,
            _that.feedbackAudioDurationSec,
            _that.feedbackAudioSizeBytes,
            _that.feedbackAudioExpiresAt);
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
            String submissionId,
            String teacherId,
            String studentId,
            EvaluationStatus status,
            String? recitationOutcome,
            double? memorizationScore,
            double? tajweedScore,
            double? fluencyScore,
            double? accuracyScore,
            double? finalScore,
            String? generalNotes,
            int editVersion,
            DateTime? publishedAt,
            DateTime? editedAt,
            DateTime? createdAt,
            DateTime? updatedAt,
            List<TimestampNote> timestampNotes,
            FeedbackAudioStatus feedbackAudioStatus,
            int? feedbackAudioDurationSec,
            int? feedbackAudioSizeBytes,
            DateTime? feedbackAudioExpiresAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationEvaluation() when $default != null:
        return $default(
            _that.id,
            _that.submissionId,
            _that.teacherId,
            _that.studentId,
            _that.status,
            _that.recitationOutcome,
            _that.memorizationScore,
            _that.tajweedScore,
            _that.fluencyScore,
            _that.accuracyScore,
            _that.finalScore,
            _that.generalNotes,
            _that.editVersion,
            _that.publishedAt,
            _that.editedAt,
            _that.createdAt,
            _that.updatedAt,
            _that.timestampNotes,
            _that.feedbackAudioStatus,
            _that.feedbackAudioDurationSec,
            _that.feedbackAudioSizeBytes,
            _that.feedbackAudioExpiresAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _RecitationEvaluation extends RecitationEvaluation {
  const _RecitationEvaluation(
      {required this.id,
      required this.submissionId,
      required this.teacherId,
      required this.studentId,
      required this.status,
      this.recitationOutcome,
      this.memorizationScore,
      this.tajweedScore,
      this.fluencyScore,
      this.accuracyScore,
      this.finalScore,
      this.generalNotes,
      this.editVersion = 0,
      this.publishedAt,
      this.editedAt,
      this.createdAt,
      this.updatedAt,
      final List<TimestampNote> timestampNotes = const <TimestampNote>[],
      this.feedbackAudioStatus = FeedbackAudioStatus.none,
      this.feedbackAudioDurationSec,
      this.feedbackAudioSizeBytes,
      this.feedbackAudioExpiresAt})
      : _timestampNotes = timestampNotes,
        super._();
  factory _RecitationEvaluation.fromJson(Map<String, dynamic> json) =>
      _$RecitationEvaluationFromJson(json);

  @override
  final String id;
  @override
  final String submissionId;
  @override
  final String teacherId;
  @override
  final String studentId;
  @override
  final EvaluationStatus status;
  @override
  final String? recitationOutcome;
  @override
  final double? memorizationScore;
  @override
  final double? tajweedScore;
  @override
  final double? fluencyScore;
  @override
  final double? accuracyScore;
  @override
  final double? finalScore;
  @override
  final String? generalNotes;
  @override
  @JsonKey()
  final int editVersion;
  @override
  final DateTime? publishedAt;
  @override
  final DateTime? editedAt;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;
  final List<TimestampNote> _timestampNotes;
  @override
  @JsonKey()
  List<TimestampNote> get timestampNotes {
    if (_timestampNotes is EqualUnmodifiableListView) return _timestampNotes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_timestampNotes);
  }

  @override
  @JsonKey()
  final FeedbackAudioStatus feedbackAudioStatus;
  @override
  final int? feedbackAudioDurationSec;
  @override
  final int? feedbackAudioSizeBytes;
  @override
  final DateTime? feedbackAudioExpiresAt;

  /// Create a copy of RecitationEvaluation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RecitationEvaluationCopyWith<_RecitationEvaluation> get copyWith =>
      __$RecitationEvaluationCopyWithImpl<_RecitationEvaluation>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RecitationEvaluationToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RecitationEvaluation &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.submissionId, submissionId) ||
                other.submissionId == submissionId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.recitationOutcome, recitationOutcome) ||
                other.recitationOutcome == recitationOutcome) &&
            (identical(other.memorizationScore, memorizationScore) ||
                other.memorizationScore == memorizationScore) &&
            (identical(other.tajweedScore, tajweedScore) ||
                other.tajweedScore == tajweedScore) &&
            (identical(other.fluencyScore, fluencyScore) ||
                other.fluencyScore == fluencyScore) &&
            (identical(other.accuracyScore, accuracyScore) ||
                other.accuracyScore == accuracyScore) &&
            (identical(other.finalScore, finalScore) ||
                other.finalScore == finalScore) &&
            (identical(other.generalNotes, generalNotes) ||
                other.generalNotes == generalNotes) &&
            (identical(other.editVersion, editVersion) ||
                other.editVersion == editVersion) &&
            (identical(other.publishedAt, publishedAt) ||
                other.publishedAt == publishedAt) &&
            (identical(other.editedAt, editedAt) ||
                other.editedAt == editedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            const DeepCollectionEquality()
                .equals(other._timestampNotes, _timestampNotes) &&
            (identical(other.feedbackAudioStatus, feedbackAudioStatus) ||
                other.feedbackAudioStatus == feedbackAudioStatus) &&
            (identical(
                    other.feedbackAudioDurationSec, feedbackAudioDurationSec) ||
                other.feedbackAudioDurationSec == feedbackAudioDurationSec) &&
            (identical(other.feedbackAudioSizeBytes, feedbackAudioSizeBytes) ||
                other.feedbackAudioSizeBytes == feedbackAudioSizeBytes) &&
            (identical(other.feedbackAudioExpiresAt, feedbackAudioExpiresAt) ||
                other.feedbackAudioExpiresAt == feedbackAudioExpiresAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        submissionId,
        teacherId,
        studentId,
        status,
        recitationOutcome,
        memorizationScore,
        tajweedScore,
        fluencyScore,
        accuracyScore,
        finalScore,
        generalNotes,
        editVersion,
        publishedAt,
        editedAt,
        createdAt,
        updatedAt,
        const DeepCollectionEquality().hash(_timestampNotes),
        feedbackAudioStatus,
        feedbackAudioDurationSec,
        feedbackAudioSizeBytes,
        feedbackAudioExpiresAt
      ]);

  @override
  String toString() {
    return 'RecitationEvaluation(id: $id, submissionId: $submissionId, teacherId: $teacherId, studentId: $studentId, status: $status, recitationOutcome: $recitationOutcome, memorizationScore: $memorizationScore, tajweedScore: $tajweedScore, fluencyScore: $fluencyScore, accuracyScore: $accuracyScore, finalScore: $finalScore, generalNotes: $generalNotes, editVersion: $editVersion, publishedAt: $publishedAt, editedAt: $editedAt, createdAt: $createdAt, updatedAt: $updatedAt, timestampNotes: $timestampNotes, feedbackAudioStatus: $feedbackAudioStatus, feedbackAudioDurationSec: $feedbackAudioDurationSec, feedbackAudioSizeBytes: $feedbackAudioSizeBytes, feedbackAudioExpiresAt: $feedbackAudioExpiresAt)';
  }
}

/// @nodoc
abstract mixin class _$RecitationEvaluationCopyWith<$Res>
    implements $RecitationEvaluationCopyWith<$Res> {
  factory _$RecitationEvaluationCopyWith(_RecitationEvaluation value,
          $Res Function(_RecitationEvaluation) _then) =
      __$RecitationEvaluationCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String submissionId,
      String teacherId,
      String studentId,
      EvaluationStatus status,
      String? recitationOutcome,
      double? memorizationScore,
      double? tajweedScore,
      double? fluencyScore,
      double? accuracyScore,
      double? finalScore,
      String? generalNotes,
      int editVersion,
      DateTime? publishedAt,
      DateTime? editedAt,
      DateTime? createdAt,
      DateTime? updatedAt,
      List<TimestampNote> timestampNotes,
      FeedbackAudioStatus feedbackAudioStatus,
      int? feedbackAudioDurationSec,
      int? feedbackAudioSizeBytes,
      DateTime? feedbackAudioExpiresAt});
}

/// @nodoc
class __$RecitationEvaluationCopyWithImpl<$Res>
    implements _$RecitationEvaluationCopyWith<$Res> {
  __$RecitationEvaluationCopyWithImpl(this._self, this._then);

  final _RecitationEvaluation _self;
  final $Res Function(_RecitationEvaluation) _then;

  /// Create a copy of RecitationEvaluation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? submissionId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? status = null,
    Object? recitationOutcome = freezed,
    Object? memorizationScore = freezed,
    Object? tajweedScore = freezed,
    Object? fluencyScore = freezed,
    Object? accuracyScore = freezed,
    Object? finalScore = freezed,
    Object? generalNotes = freezed,
    Object? editVersion = null,
    Object? publishedAt = freezed,
    Object? editedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? timestampNotes = null,
    Object? feedbackAudioStatus = null,
    Object? feedbackAudioDurationSec = freezed,
    Object? feedbackAudioSizeBytes = freezed,
    Object? feedbackAudioExpiresAt = freezed,
  }) {
    return _then(_RecitationEvaluation(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      submissionId: null == submissionId
          ? _self.submissionId
          : submissionId // ignore: cast_nullable_to_non_nullable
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
              as EvaluationStatus,
      recitationOutcome: freezed == recitationOutcome
          ? _self.recitationOutcome
          : recitationOutcome // ignore: cast_nullable_to_non_nullable
              as String?,
      memorizationScore: freezed == memorizationScore
          ? _self.memorizationScore
          : memorizationScore // ignore: cast_nullable_to_non_nullable
              as double?,
      tajweedScore: freezed == tajweedScore
          ? _self.tajweedScore
          : tajweedScore // ignore: cast_nullable_to_non_nullable
              as double?,
      fluencyScore: freezed == fluencyScore
          ? _self.fluencyScore
          : fluencyScore // ignore: cast_nullable_to_non_nullable
              as double?,
      accuracyScore: freezed == accuracyScore
          ? _self.accuracyScore
          : accuracyScore // ignore: cast_nullable_to_non_nullable
              as double?,
      finalScore: freezed == finalScore
          ? _self.finalScore
          : finalScore // ignore: cast_nullable_to_non_nullable
              as double?,
      generalNotes: freezed == generalNotes
          ? _self.generalNotes
          : generalNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      editVersion: null == editVersion
          ? _self.editVersion
          : editVersion // ignore: cast_nullable_to_non_nullable
              as int,
      publishedAt: freezed == publishedAt
          ? _self.publishedAt
          : publishedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      editedAt: freezed == editedAt
          ? _self.editedAt
          : editedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      createdAt: freezed == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      timestampNotes: null == timestampNotes
          ? _self._timestampNotes
          : timestampNotes // ignore: cast_nullable_to_non_nullable
              as List<TimestampNote>,
      feedbackAudioStatus: null == feedbackAudioStatus
          ? _self.feedbackAudioStatus
          : feedbackAudioStatus // ignore: cast_nullable_to_non_nullable
              as FeedbackAudioStatus,
      feedbackAudioDurationSec: freezed == feedbackAudioDurationSec
          ? _self.feedbackAudioDurationSec
          : feedbackAudioDurationSec // ignore: cast_nullable_to_non_nullable
              as int?,
      feedbackAudioSizeBytes: freezed == feedbackAudioSizeBytes
          ? _self.feedbackAudioSizeBytes
          : feedbackAudioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int?,
      feedbackAudioExpiresAt: freezed == feedbackAudioExpiresAt
          ? _self.feedbackAudioExpiresAt
          : feedbackAudioExpiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

// dart format on
