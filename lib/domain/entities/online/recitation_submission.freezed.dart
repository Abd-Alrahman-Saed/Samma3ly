// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recitation_submission.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecitationSubmission {
  String get id;
  String get clientSubmissionId;
  String get linkId;
  String get teacherId;
  String get studentId;
  String? get studentDisplayName;
  String? get teacherDisplayName;
  String? get assignmentId;
  String? get parentSubmissionId;
  int get attemptNumber;
  SubmissionMode get submissionMode;
  QuranPortion get portion;
  String? get studentNotes;
  SubmissionStatus get status;
  String? get audioStoragePath;
  int? get audioSizeBytes;
  int? get audioDurationSec;
  String get audioMimeType;
  AudioStatus get audioStatus;
  DateTime? get audioExpiresAt;
  int get reminderStage;
  DateTime get submittedAt;
  DateTime? get reviewStartedAt;
  DateTime? get evaluatedAt;
  DateTime? get updatedAt;
  String? get publishedOutcome;

  /// Create a copy of RecitationSubmission
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RecitationSubmissionCopyWith<RecitationSubmission> get copyWith =>
      _$RecitationSubmissionCopyWithImpl<RecitationSubmission>(
          this as RecitationSubmission, _$identity);

  /// Serializes this RecitationSubmission to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RecitationSubmission &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.clientSubmissionId, clientSubmissionId) ||
                other.clientSubmissionId == clientSubmissionId) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.assignmentId, assignmentId) ||
                other.assignmentId == assignmentId) &&
            (identical(other.parentSubmissionId, parentSubmissionId) ||
                other.parentSubmissionId == parentSubmissionId) &&
            (identical(other.attemptNumber, attemptNumber) ||
                other.attemptNumber == attemptNumber) &&
            (identical(other.submissionMode, submissionMode) ||
                other.submissionMode == submissionMode) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.studentNotes, studentNotes) ||
                other.studentNotes == studentNotes) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.audioStoragePath, audioStoragePath) ||
                other.audioStoragePath == audioStoragePath) &&
            (identical(other.audioSizeBytes, audioSizeBytes) ||
                other.audioSizeBytes == audioSizeBytes) &&
            (identical(other.audioDurationSec, audioDurationSec) ||
                other.audioDurationSec == audioDurationSec) &&
            (identical(other.audioMimeType, audioMimeType) ||
                other.audioMimeType == audioMimeType) &&
            (identical(other.audioStatus, audioStatus) ||
                other.audioStatus == audioStatus) &&
            (identical(other.audioExpiresAt, audioExpiresAt) ||
                other.audioExpiresAt == audioExpiresAt) &&
            (identical(other.reminderStage, reminderStage) ||
                other.reminderStage == reminderStage) &&
            (identical(other.submittedAt, submittedAt) ||
                other.submittedAt == submittedAt) &&
            (identical(other.reviewStartedAt, reviewStartedAt) ||
                other.reviewStartedAt == reviewStartedAt) &&
            (identical(other.evaluatedAt, evaluatedAt) ||
                other.evaluatedAt == evaluatedAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.publishedOutcome, publishedOutcome) ||
                other.publishedOutcome == publishedOutcome));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        clientSubmissionId,
        linkId,
        teacherId,
        studentId,
        studentDisplayName,
        teacherDisplayName,
        assignmentId,
        parentSubmissionId,
        attemptNumber,
        submissionMode,
        portion,
        studentNotes,
        status,
        audioStoragePath,
        audioSizeBytes,
        audioDurationSec,
        audioMimeType,
        audioStatus,
        audioExpiresAt,
        reminderStage,
        submittedAt,
        reviewStartedAt,
        evaluatedAt,
        updatedAt,
        publishedOutcome
      ]);

  @override
  String toString() {
    return 'RecitationSubmission(id: $id, clientSubmissionId: $clientSubmissionId, linkId: $linkId, teacherId: $teacherId, studentId: $studentId, studentDisplayName: $studentDisplayName, teacherDisplayName: $teacherDisplayName, assignmentId: $assignmentId, parentSubmissionId: $parentSubmissionId, attemptNumber: $attemptNumber, submissionMode: $submissionMode, portion: $portion, studentNotes: $studentNotes, status: $status, audioStoragePath: $audioStoragePath, audioSizeBytes: $audioSizeBytes, audioDurationSec: $audioDurationSec, audioMimeType: $audioMimeType, audioStatus: $audioStatus, audioExpiresAt: $audioExpiresAt, reminderStage: $reminderStage, submittedAt: $submittedAt, reviewStartedAt: $reviewStartedAt, evaluatedAt: $evaluatedAt, updatedAt: $updatedAt, publishedOutcome: $publishedOutcome)';
  }
}

/// @nodoc
abstract mixin class $RecitationSubmissionCopyWith<$Res> {
  factory $RecitationSubmissionCopyWith(RecitationSubmission value,
          $Res Function(RecitationSubmission) _then) =
      _$RecitationSubmissionCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String clientSubmissionId,
      String linkId,
      String teacherId,
      String studentId,
      String? studentDisplayName,
      String? teacherDisplayName,
      String? assignmentId,
      String? parentSubmissionId,
      int attemptNumber,
      SubmissionMode submissionMode,
      QuranPortion portion,
      String? studentNotes,
      SubmissionStatus status,
      String? audioStoragePath,
      int? audioSizeBytes,
      int? audioDurationSec,
      String audioMimeType,
      AudioStatus audioStatus,
      DateTime? audioExpiresAt,
      int reminderStage,
      DateTime submittedAt,
      DateTime? reviewStartedAt,
      DateTime? evaluatedAt,
      DateTime? updatedAt,
      String? publishedOutcome});

  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class _$RecitationSubmissionCopyWithImpl<$Res>
    implements $RecitationSubmissionCopyWith<$Res> {
  _$RecitationSubmissionCopyWithImpl(this._self, this._then);

  final RecitationSubmission _self;
  final $Res Function(RecitationSubmission) _then;

  /// Create a copy of RecitationSubmission
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? clientSubmissionId = null,
    Object? linkId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? studentDisplayName = freezed,
    Object? teacherDisplayName = freezed,
    Object? assignmentId = freezed,
    Object? parentSubmissionId = freezed,
    Object? attemptNumber = null,
    Object? submissionMode = null,
    Object? portion = null,
    Object? studentNotes = freezed,
    Object? status = null,
    Object? audioStoragePath = freezed,
    Object? audioSizeBytes = freezed,
    Object? audioDurationSec = freezed,
    Object? audioMimeType = null,
    Object? audioStatus = null,
    Object? audioExpiresAt = freezed,
    Object? reminderStage = null,
    Object? submittedAt = null,
    Object? reviewStartedAt = freezed,
    Object? evaluatedAt = freezed,
    Object? updatedAt = freezed,
    Object? publishedOutcome = freezed,
  }) {
    return _then(_self.copyWith(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      clientSubmissionId: null == clientSubmissionId
          ? _self.clientSubmissionId
          : clientSubmissionId // ignore: cast_nullable_to_non_nullable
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
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      assignmentId: freezed == assignmentId
          ? _self.assignmentId
          : assignmentId // ignore: cast_nullable_to_non_nullable
              as String?,
      parentSubmissionId: freezed == parentSubmissionId
          ? _self.parentSubmissionId
          : parentSubmissionId // ignore: cast_nullable_to_non_nullable
              as String?,
      attemptNumber: null == attemptNumber
          ? _self.attemptNumber
          : attemptNumber // ignore: cast_nullable_to_non_nullable
              as int,
      submissionMode: null == submissionMode
          ? _self.submissionMode
          : submissionMode // ignore: cast_nullable_to_non_nullable
              as SubmissionMode,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      studentNotes: freezed == studentNotes
          ? _self.studentNotes
          : studentNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as SubmissionStatus,
      audioStoragePath: freezed == audioStoragePath
          ? _self.audioStoragePath
          : audioStoragePath // ignore: cast_nullable_to_non_nullable
              as String?,
      audioSizeBytes: freezed == audioSizeBytes
          ? _self.audioSizeBytes
          : audioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int?,
      audioDurationSec: freezed == audioDurationSec
          ? _self.audioDurationSec
          : audioDurationSec // ignore: cast_nullable_to_non_nullable
              as int?,
      audioMimeType: null == audioMimeType
          ? _self.audioMimeType
          : audioMimeType // ignore: cast_nullable_to_non_nullable
              as String,
      audioStatus: null == audioStatus
          ? _self.audioStatus
          : audioStatus // ignore: cast_nullable_to_non_nullable
              as AudioStatus,
      audioExpiresAt: freezed == audioExpiresAt
          ? _self.audioExpiresAt
          : audioExpiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      reminderStage: null == reminderStage
          ? _self.reminderStage
          : reminderStage // ignore: cast_nullable_to_non_nullable
              as int,
      submittedAt: null == submittedAt
          ? _self.submittedAt
          : submittedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      reviewStartedAt: freezed == reviewStartedAt
          ? _self.reviewStartedAt
          : reviewStartedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      evaluatedAt: freezed == evaluatedAt
          ? _self.evaluatedAt
          : evaluatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      publishedOutcome: freezed == publishedOutcome
          ? _self.publishedOutcome
          : publishedOutcome // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of RecitationSubmission
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $QuranPortionCopyWith<$Res> get portion {
    return $QuranPortionCopyWith<$Res>(_self.portion, (value) {
      return _then(_self.copyWith(portion: value));
    });
  }
}

/// Adds pattern-matching-related methods to [RecitationSubmission].
extension RecitationSubmissionPatterns on RecitationSubmission {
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
    TResult Function(_RecitationSubmission value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission() when $default != null:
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
    TResult Function(_RecitationSubmission value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission():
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
    TResult? Function(_RecitationSubmission value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission() when $default != null:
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
            String clientSubmissionId,
            String linkId,
            String teacherId,
            String studentId,
            String? studentDisplayName,
            String? teacherDisplayName,
            String? assignmentId,
            String? parentSubmissionId,
            int attemptNumber,
            SubmissionMode submissionMode,
            QuranPortion portion,
            String? studentNotes,
            SubmissionStatus status,
            String? audioStoragePath,
            int? audioSizeBytes,
            int? audioDurationSec,
            String audioMimeType,
            AudioStatus audioStatus,
            DateTime? audioExpiresAt,
            int reminderStage,
            DateTime submittedAt,
            DateTime? reviewStartedAt,
            DateTime? evaluatedAt,
            DateTime? updatedAt,
            String? publishedOutcome)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission() when $default != null:
        return $default(
            _that.id,
            _that.clientSubmissionId,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.attemptNumber,
            _that.submissionMode,
            _that.portion,
            _that.studentNotes,
            _that.status,
            _that.audioStoragePath,
            _that.audioSizeBytes,
            _that.audioDurationSec,
            _that.audioMimeType,
            _that.audioStatus,
            _that.audioExpiresAt,
            _that.reminderStage,
            _that.submittedAt,
            _that.reviewStartedAt,
            _that.evaluatedAt,
            _that.updatedAt,
            _that.publishedOutcome);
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
            String clientSubmissionId,
            String linkId,
            String teacherId,
            String studentId,
            String? studentDisplayName,
            String? teacherDisplayName,
            String? assignmentId,
            String? parentSubmissionId,
            int attemptNumber,
            SubmissionMode submissionMode,
            QuranPortion portion,
            String? studentNotes,
            SubmissionStatus status,
            String? audioStoragePath,
            int? audioSizeBytes,
            int? audioDurationSec,
            String audioMimeType,
            AudioStatus audioStatus,
            DateTime? audioExpiresAt,
            int reminderStage,
            DateTime submittedAt,
            DateTime? reviewStartedAt,
            DateTime? evaluatedAt,
            DateTime? updatedAt,
            String? publishedOutcome)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission():
        return $default(
            _that.id,
            _that.clientSubmissionId,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.attemptNumber,
            _that.submissionMode,
            _that.portion,
            _that.studentNotes,
            _that.status,
            _that.audioStoragePath,
            _that.audioSizeBytes,
            _that.audioDurationSec,
            _that.audioMimeType,
            _that.audioStatus,
            _that.audioExpiresAt,
            _that.reminderStage,
            _that.submittedAt,
            _that.reviewStartedAt,
            _that.evaluatedAt,
            _that.updatedAt,
            _that.publishedOutcome);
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
            String clientSubmissionId,
            String linkId,
            String teacherId,
            String studentId,
            String? studentDisplayName,
            String? teacherDisplayName,
            String? assignmentId,
            String? parentSubmissionId,
            int attemptNumber,
            SubmissionMode submissionMode,
            QuranPortion portion,
            String? studentNotes,
            SubmissionStatus status,
            String? audioStoragePath,
            int? audioSizeBytes,
            int? audioDurationSec,
            String audioMimeType,
            AudioStatus audioStatus,
            DateTime? audioExpiresAt,
            int reminderStage,
            DateTime submittedAt,
            DateTime? reviewStartedAt,
            DateTime? evaluatedAt,
            DateTime? updatedAt,
            String? publishedOutcome)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationSubmission() when $default != null:
        return $default(
            _that.id,
            _that.clientSubmissionId,
            _that.linkId,
            _that.teacherId,
            _that.studentId,
            _that.studentDisplayName,
            _that.teacherDisplayName,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.attemptNumber,
            _that.submissionMode,
            _that.portion,
            _that.studentNotes,
            _that.status,
            _that.audioStoragePath,
            _that.audioSizeBytes,
            _that.audioDurationSec,
            _that.audioMimeType,
            _that.audioStatus,
            _that.audioExpiresAt,
            _that.reminderStage,
            _that.submittedAt,
            _that.reviewStartedAt,
            _that.evaluatedAt,
            _that.updatedAt,
            _that.publishedOutcome);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _RecitationSubmission extends RecitationSubmission {
  const _RecitationSubmission(
      {required this.id,
      required this.clientSubmissionId,
      required this.linkId,
      required this.teacherId,
      required this.studentId,
      this.studentDisplayName,
      this.teacherDisplayName,
      this.assignmentId,
      this.parentSubmissionId,
      this.attemptNumber = 1,
      this.submissionMode = SubmissionMode.audioRecording,
      required this.portion,
      this.studentNotes,
      required this.status,
      this.audioStoragePath,
      this.audioSizeBytes,
      this.audioDurationSec,
      this.audioMimeType = 'audio/mp4',
      required this.audioStatus,
      this.audioExpiresAt,
      this.reminderStage = 0,
      required this.submittedAt,
      this.reviewStartedAt,
      this.evaluatedAt,
      this.updatedAt,
      this.publishedOutcome})
      : super._();
  factory _RecitationSubmission.fromJson(Map<String, dynamic> json) =>
      _$RecitationSubmissionFromJson(json);

  @override
  final String id;
  @override
  final String clientSubmissionId;
  @override
  final String linkId;
  @override
  final String teacherId;
  @override
  final String studentId;
  @override
  final String? studentDisplayName;
  @override
  final String? teacherDisplayName;
  @override
  final String? assignmentId;
  @override
  final String? parentSubmissionId;
  @override
  @JsonKey()
  final int attemptNumber;
  @override
  @JsonKey()
  final SubmissionMode submissionMode;
  @override
  final QuranPortion portion;
  @override
  final String? studentNotes;
  @override
  final SubmissionStatus status;
  @override
  final String? audioStoragePath;
  @override
  final int? audioSizeBytes;
  @override
  final int? audioDurationSec;
  @override
  @JsonKey()
  final String audioMimeType;
  @override
  final AudioStatus audioStatus;
  @override
  final DateTime? audioExpiresAt;
  @override
  @JsonKey()
  final int reminderStage;
  @override
  final DateTime submittedAt;
  @override
  final DateTime? reviewStartedAt;
  @override
  final DateTime? evaluatedAt;
  @override
  final DateTime? updatedAt;
  @override
  final String? publishedOutcome;

  /// Create a copy of RecitationSubmission
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RecitationSubmissionCopyWith<_RecitationSubmission> get copyWith =>
      __$RecitationSubmissionCopyWithImpl<_RecitationSubmission>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RecitationSubmissionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RecitationSubmission &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.clientSubmissionId, clientSubmissionId) ||
                other.clientSubmissionId == clientSubmissionId) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentDisplayName, studentDisplayName) ||
                other.studentDisplayName == studentDisplayName) &&
            (identical(other.teacherDisplayName, teacherDisplayName) ||
                other.teacherDisplayName == teacherDisplayName) &&
            (identical(other.assignmentId, assignmentId) ||
                other.assignmentId == assignmentId) &&
            (identical(other.parentSubmissionId, parentSubmissionId) ||
                other.parentSubmissionId == parentSubmissionId) &&
            (identical(other.attemptNumber, attemptNumber) ||
                other.attemptNumber == attemptNumber) &&
            (identical(other.submissionMode, submissionMode) ||
                other.submissionMode == submissionMode) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.studentNotes, studentNotes) ||
                other.studentNotes == studentNotes) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.audioStoragePath, audioStoragePath) ||
                other.audioStoragePath == audioStoragePath) &&
            (identical(other.audioSizeBytes, audioSizeBytes) ||
                other.audioSizeBytes == audioSizeBytes) &&
            (identical(other.audioDurationSec, audioDurationSec) ||
                other.audioDurationSec == audioDurationSec) &&
            (identical(other.audioMimeType, audioMimeType) ||
                other.audioMimeType == audioMimeType) &&
            (identical(other.audioStatus, audioStatus) ||
                other.audioStatus == audioStatus) &&
            (identical(other.audioExpiresAt, audioExpiresAt) ||
                other.audioExpiresAt == audioExpiresAt) &&
            (identical(other.reminderStage, reminderStage) ||
                other.reminderStage == reminderStage) &&
            (identical(other.submittedAt, submittedAt) ||
                other.submittedAt == submittedAt) &&
            (identical(other.reviewStartedAt, reviewStartedAt) ||
                other.reviewStartedAt == reviewStartedAt) &&
            (identical(other.evaluatedAt, evaluatedAt) ||
                other.evaluatedAt == evaluatedAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.publishedOutcome, publishedOutcome) ||
                other.publishedOutcome == publishedOutcome));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
        runtimeType,
        id,
        clientSubmissionId,
        linkId,
        teacherId,
        studentId,
        studentDisplayName,
        teacherDisplayName,
        assignmentId,
        parentSubmissionId,
        attemptNumber,
        submissionMode,
        portion,
        studentNotes,
        status,
        audioStoragePath,
        audioSizeBytes,
        audioDurationSec,
        audioMimeType,
        audioStatus,
        audioExpiresAt,
        reminderStage,
        submittedAt,
        reviewStartedAt,
        evaluatedAt,
        updatedAt,
        publishedOutcome
      ]);

  @override
  String toString() {
    return 'RecitationSubmission(id: $id, clientSubmissionId: $clientSubmissionId, linkId: $linkId, teacherId: $teacherId, studentId: $studentId, studentDisplayName: $studentDisplayName, teacherDisplayName: $teacherDisplayName, assignmentId: $assignmentId, parentSubmissionId: $parentSubmissionId, attemptNumber: $attemptNumber, submissionMode: $submissionMode, portion: $portion, studentNotes: $studentNotes, status: $status, audioStoragePath: $audioStoragePath, audioSizeBytes: $audioSizeBytes, audioDurationSec: $audioDurationSec, audioMimeType: $audioMimeType, audioStatus: $audioStatus, audioExpiresAt: $audioExpiresAt, reminderStage: $reminderStage, submittedAt: $submittedAt, reviewStartedAt: $reviewStartedAt, evaluatedAt: $evaluatedAt, updatedAt: $updatedAt, publishedOutcome: $publishedOutcome)';
  }
}

/// @nodoc
abstract mixin class _$RecitationSubmissionCopyWith<$Res>
    implements $RecitationSubmissionCopyWith<$Res> {
  factory _$RecitationSubmissionCopyWith(_RecitationSubmission value,
          $Res Function(_RecitationSubmission) _then) =
      __$RecitationSubmissionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String clientSubmissionId,
      String linkId,
      String teacherId,
      String studentId,
      String? studentDisplayName,
      String? teacherDisplayName,
      String? assignmentId,
      String? parentSubmissionId,
      int attemptNumber,
      SubmissionMode submissionMode,
      QuranPortion portion,
      String? studentNotes,
      SubmissionStatus status,
      String? audioStoragePath,
      int? audioSizeBytes,
      int? audioDurationSec,
      String audioMimeType,
      AudioStatus audioStatus,
      DateTime? audioExpiresAt,
      int reminderStage,
      DateTime submittedAt,
      DateTime? reviewStartedAt,
      DateTime? evaluatedAt,
      DateTime? updatedAt,
      String? publishedOutcome});

  @override
  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class __$RecitationSubmissionCopyWithImpl<$Res>
    implements _$RecitationSubmissionCopyWith<$Res> {
  __$RecitationSubmissionCopyWithImpl(this._self, this._then);

  final _RecitationSubmission _self;
  final $Res Function(_RecitationSubmission) _then;

  /// Create a copy of RecitationSubmission
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? clientSubmissionId = null,
    Object? linkId = null,
    Object? teacherId = null,
    Object? studentId = null,
    Object? studentDisplayName = freezed,
    Object? teacherDisplayName = freezed,
    Object? assignmentId = freezed,
    Object? parentSubmissionId = freezed,
    Object? attemptNumber = null,
    Object? submissionMode = null,
    Object? portion = null,
    Object? studentNotes = freezed,
    Object? status = null,
    Object? audioStoragePath = freezed,
    Object? audioSizeBytes = freezed,
    Object? audioDurationSec = freezed,
    Object? audioMimeType = null,
    Object? audioStatus = null,
    Object? audioExpiresAt = freezed,
    Object? reminderStage = null,
    Object? submittedAt = null,
    Object? reviewStartedAt = freezed,
    Object? evaluatedAt = freezed,
    Object? updatedAt = freezed,
    Object? publishedOutcome = freezed,
  }) {
    return _then(_RecitationSubmission(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      clientSubmissionId: null == clientSubmissionId
          ? _self.clientSubmissionId
          : clientSubmissionId // ignore: cast_nullable_to_non_nullable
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
      studentDisplayName: freezed == studentDisplayName
          ? _self.studentDisplayName
          : studentDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      teacherDisplayName: freezed == teacherDisplayName
          ? _self.teacherDisplayName
          : teacherDisplayName // ignore: cast_nullable_to_non_nullable
              as String?,
      assignmentId: freezed == assignmentId
          ? _self.assignmentId
          : assignmentId // ignore: cast_nullable_to_non_nullable
              as String?,
      parentSubmissionId: freezed == parentSubmissionId
          ? _self.parentSubmissionId
          : parentSubmissionId // ignore: cast_nullable_to_non_nullable
              as String?,
      attemptNumber: null == attemptNumber
          ? _self.attemptNumber
          : attemptNumber // ignore: cast_nullable_to_non_nullable
              as int,
      submissionMode: null == submissionMode
          ? _self.submissionMode
          : submissionMode // ignore: cast_nullable_to_non_nullable
              as SubmissionMode,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      studentNotes: freezed == studentNotes
          ? _self.studentNotes
          : studentNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as SubmissionStatus,
      audioStoragePath: freezed == audioStoragePath
          ? _self.audioStoragePath
          : audioStoragePath // ignore: cast_nullable_to_non_nullable
              as String?,
      audioSizeBytes: freezed == audioSizeBytes
          ? _self.audioSizeBytes
          : audioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int?,
      audioDurationSec: freezed == audioDurationSec
          ? _self.audioDurationSec
          : audioDurationSec // ignore: cast_nullable_to_non_nullable
              as int?,
      audioMimeType: null == audioMimeType
          ? _self.audioMimeType
          : audioMimeType // ignore: cast_nullable_to_non_nullable
              as String,
      audioStatus: null == audioStatus
          ? _self.audioStatus
          : audioStatus // ignore: cast_nullable_to_non_nullable
              as AudioStatus,
      audioExpiresAt: freezed == audioExpiresAt
          ? _self.audioExpiresAt
          : audioExpiresAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      reminderStage: null == reminderStage
          ? _self.reminderStage
          : reminderStage // ignore: cast_nullable_to_non_nullable
              as int,
      submittedAt: null == submittedAt
          ? _self.submittedAt
          : submittedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      reviewStartedAt: freezed == reviewStartedAt
          ? _self.reviewStartedAt
          : reviewStartedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      evaluatedAt: freezed == evaluatedAt
          ? _self.evaluatedAt
          : evaluatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      publishedOutcome: freezed == publishedOutcome
          ? _self.publishedOutcome
          : publishedOutcome // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of RecitationSubmission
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
