// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recitation_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecitationDraft {
  String get clientSubmissionId;
  String get ownerCloudUserId;
  String? get linkId;
  String? get assignmentId;
  String? get parentSubmissionId;
  QuranPortion get portion;
  String? get studentNotes;
  String get localAudioPath;
  int get audioDurationSec;
  int get audioSizeBytes;
  DraftSyncStatus get syncStatus;
  String? get lastError;
  DateTime get createdAt;
  DateTime get updatedAt;

  /// Create a copy of RecitationDraft
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RecitationDraftCopyWith<RecitationDraft> get copyWith =>
      _$RecitationDraftCopyWithImpl<RecitationDraft>(
          this as RecitationDraft, _$identity);

  /// Serializes this RecitationDraft to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RecitationDraft &&
            (identical(other.clientSubmissionId, clientSubmissionId) ||
                other.clientSubmissionId == clientSubmissionId) &&
            (identical(other.ownerCloudUserId, ownerCloudUserId) ||
                other.ownerCloudUserId == ownerCloudUserId) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.assignmentId, assignmentId) ||
                other.assignmentId == assignmentId) &&
            (identical(other.parentSubmissionId, parentSubmissionId) ||
                other.parentSubmissionId == parentSubmissionId) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.studentNotes, studentNotes) ||
                other.studentNotes == studentNotes) &&
            (identical(other.localAudioPath, localAudioPath) ||
                other.localAudioPath == localAudioPath) &&
            (identical(other.audioDurationSec, audioDurationSec) ||
                other.audioDurationSec == audioDurationSec) &&
            (identical(other.audioSizeBytes, audioSizeBytes) ||
                other.audioSizeBytes == audioSizeBytes) &&
            (identical(other.syncStatus, syncStatus) ||
                other.syncStatus == syncStatus) &&
            (identical(other.lastError, lastError) ||
                other.lastError == lastError) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      clientSubmissionId,
      ownerCloudUserId,
      linkId,
      assignmentId,
      parentSubmissionId,
      portion,
      studentNotes,
      localAudioPath,
      audioDurationSec,
      audioSizeBytes,
      syncStatus,
      lastError,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'RecitationDraft(clientSubmissionId: $clientSubmissionId, ownerCloudUserId: $ownerCloudUserId, linkId: $linkId, assignmentId: $assignmentId, parentSubmissionId: $parentSubmissionId, portion: $portion, studentNotes: $studentNotes, localAudioPath: $localAudioPath, audioDurationSec: $audioDurationSec, audioSizeBytes: $audioSizeBytes, syncStatus: $syncStatus, lastError: $lastError, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class $RecitationDraftCopyWith<$Res> {
  factory $RecitationDraftCopyWith(
          RecitationDraft value, $Res Function(RecitationDraft) _then) =
      _$RecitationDraftCopyWithImpl;
  @useResult
  $Res call(
      {String clientSubmissionId,
      String ownerCloudUserId,
      String? linkId,
      String? assignmentId,
      String? parentSubmissionId,
      QuranPortion portion,
      String? studentNotes,
      String localAudioPath,
      int audioDurationSec,
      int audioSizeBytes,
      DraftSyncStatus syncStatus,
      String? lastError,
      DateTime createdAt,
      DateTime updatedAt});

  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class _$RecitationDraftCopyWithImpl<$Res>
    implements $RecitationDraftCopyWith<$Res> {
  _$RecitationDraftCopyWithImpl(this._self, this._then);

  final RecitationDraft _self;
  final $Res Function(RecitationDraft) _then;

  /// Create a copy of RecitationDraft
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? clientSubmissionId = null,
    Object? ownerCloudUserId = null,
    Object? linkId = freezed,
    Object? assignmentId = freezed,
    Object? parentSubmissionId = freezed,
    Object? portion = null,
    Object? studentNotes = freezed,
    Object? localAudioPath = null,
    Object? audioDurationSec = null,
    Object? audioSizeBytes = null,
    Object? syncStatus = null,
    Object? lastError = freezed,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(_self.copyWith(
      clientSubmissionId: null == clientSubmissionId
          ? _self.clientSubmissionId
          : clientSubmissionId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerCloudUserId: null == ownerCloudUserId
          ? _self.ownerCloudUserId
          : ownerCloudUserId // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: freezed == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String?,
      assignmentId: freezed == assignmentId
          ? _self.assignmentId
          : assignmentId // ignore: cast_nullable_to_non_nullable
              as String?,
      parentSubmissionId: freezed == parentSubmissionId
          ? _self.parentSubmissionId
          : parentSubmissionId // ignore: cast_nullable_to_non_nullable
              as String?,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      studentNotes: freezed == studentNotes
          ? _self.studentNotes
          : studentNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      localAudioPath: null == localAudioPath
          ? _self.localAudioPath
          : localAudioPath // ignore: cast_nullable_to_non_nullable
              as String,
      audioDurationSec: null == audioDurationSec
          ? _self.audioDurationSec
          : audioDurationSec // ignore: cast_nullable_to_non_nullable
              as int,
      audioSizeBytes: null == audioSizeBytes
          ? _self.audioSizeBytes
          : audioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int,
      syncStatus: null == syncStatus
          ? _self.syncStatus
          : syncStatus // ignore: cast_nullable_to_non_nullable
              as DraftSyncStatus,
      lastError: freezed == lastError
          ? _self.lastError
          : lastError // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }

  /// Create a copy of RecitationDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $QuranPortionCopyWith<$Res> get portion {
    return $QuranPortionCopyWith<$Res>(_self.portion, (value) {
      return _then(_self.copyWith(portion: value));
    });
  }
}

/// Adds pattern-matching-related methods to [RecitationDraft].
extension RecitationDraftPatterns on RecitationDraft {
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
    TResult Function(_RecitationDraft value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft() when $default != null:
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
    TResult Function(_RecitationDraft value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft():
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
    TResult? Function(_RecitationDraft value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft() when $default != null:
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
            String clientSubmissionId,
            String ownerCloudUserId,
            String? linkId,
            String? assignmentId,
            String? parentSubmissionId,
            QuranPortion portion,
            String? studentNotes,
            String localAudioPath,
            int audioDurationSec,
            int audioSizeBytes,
            DraftSyncStatus syncStatus,
            String? lastError,
            DateTime createdAt,
            DateTime updatedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft() when $default != null:
        return $default(
            _that.clientSubmissionId,
            _that.ownerCloudUserId,
            _that.linkId,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.portion,
            _that.studentNotes,
            _that.localAudioPath,
            _that.audioDurationSec,
            _that.audioSizeBytes,
            _that.syncStatus,
            _that.lastError,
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
            String clientSubmissionId,
            String ownerCloudUserId,
            String? linkId,
            String? assignmentId,
            String? parentSubmissionId,
            QuranPortion portion,
            String? studentNotes,
            String localAudioPath,
            int audioDurationSec,
            int audioSizeBytes,
            DraftSyncStatus syncStatus,
            String? lastError,
            DateTime createdAt,
            DateTime updatedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft():
        return $default(
            _that.clientSubmissionId,
            _that.ownerCloudUserId,
            _that.linkId,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.portion,
            _that.studentNotes,
            _that.localAudioPath,
            _that.audioDurationSec,
            _that.audioSizeBytes,
            _that.syncStatus,
            _that.lastError,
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
            String clientSubmissionId,
            String ownerCloudUserId,
            String? linkId,
            String? assignmentId,
            String? parentSubmissionId,
            QuranPortion portion,
            String? studentNotes,
            String localAudioPath,
            int audioDurationSec,
            int audioSizeBytes,
            DraftSyncStatus syncStatus,
            String? lastError,
            DateTime createdAt,
            DateTime updatedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RecitationDraft() when $default != null:
        return $default(
            _that.clientSubmissionId,
            _that.ownerCloudUserId,
            _that.linkId,
            _that.assignmentId,
            _that.parentSubmissionId,
            _that.portion,
            _that.studentNotes,
            _that.localAudioPath,
            _that.audioDurationSec,
            _that.audioSizeBytes,
            _that.syncStatus,
            _that.lastError,
            _that.createdAt,
            _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _RecitationDraft implements RecitationDraft {
  const _RecitationDraft(
      {required this.clientSubmissionId,
      required this.ownerCloudUserId,
      this.linkId,
      this.assignmentId,
      this.parentSubmissionId,
      required this.portion,
      this.studentNotes,
      required this.localAudioPath,
      required this.audioDurationSec,
      required this.audioSizeBytes,
      this.syncStatus = DraftSyncStatus.draftLocal,
      this.lastError,
      required this.createdAt,
      required this.updatedAt});
  factory _RecitationDraft.fromJson(Map<String, dynamic> json) =>
      _$RecitationDraftFromJson(json);

  @override
  final String clientSubmissionId;
  @override
  final String ownerCloudUserId;
  @override
  final String? linkId;
  @override
  final String? assignmentId;
  @override
  final String? parentSubmissionId;
  @override
  final QuranPortion portion;
  @override
  final String? studentNotes;
  @override
  final String localAudioPath;
  @override
  final int audioDurationSec;
  @override
  final int audioSizeBytes;
  @override
  @JsonKey()
  final DraftSyncStatus syncStatus;
  @override
  final String? lastError;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  /// Create a copy of RecitationDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RecitationDraftCopyWith<_RecitationDraft> get copyWith =>
      __$RecitationDraftCopyWithImpl<_RecitationDraft>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RecitationDraftToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RecitationDraft &&
            (identical(other.clientSubmissionId, clientSubmissionId) ||
                other.clientSubmissionId == clientSubmissionId) &&
            (identical(other.ownerCloudUserId, ownerCloudUserId) ||
                other.ownerCloudUserId == ownerCloudUserId) &&
            (identical(other.linkId, linkId) || other.linkId == linkId) &&
            (identical(other.assignmentId, assignmentId) ||
                other.assignmentId == assignmentId) &&
            (identical(other.parentSubmissionId, parentSubmissionId) ||
                other.parentSubmissionId == parentSubmissionId) &&
            (identical(other.portion, portion) || other.portion == portion) &&
            (identical(other.studentNotes, studentNotes) ||
                other.studentNotes == studentNotes) &&
            (identical(other.localAudioPath, localAudioPath) ||
                other.localAudioPath == localAudioPath) &&
            (identical(other.audioDurationSec, audioDurationSec) ||
                other.audioDurationSec == audioDurationSec) &&
            (identical(other.audioSizeBytes, audioSizeBytes) ||
                other.audioSizeBytes == audioSizeBytes) &&
            (identical(other.syncStatus, syncStatus) ||
                other.syncStatus == syncStatus) &&
            (identical(other.lastError, lastError) ||
                other.lastError == lastError) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      clientSubmissionId,
      ownerCloudUserId,
      linkId,
      assignmentId,
      parentSubmissionId,
      portion,
      studentNotes,
      localAudioPath,
      audioDurationSec,
      audioSizeBytes,
      syncStatus,
      lastError,
      createdAt,
      updatedAt);

  @override
  String toString() {
    return 'RecitationDraft(clientSubmissionId: $clientSubmissionId, ownerCloudUserId: $ownerCloudUserId, linkId: $linkId, assignmentId: $assignmentId, parentSubmissionId: $parentSubmissionId, portion: $portion, studentNotes: $studentNotes, localAudioPath: $localAudioPath, audioDurationSec: $audioDurationSec, audioSizeBytes: $audioSizeBytes, syncStatus: $syncStatus, lastError: $lastError, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$RecitationDraftCopyWith<$Res>
    implements $RecitationDraftCopyWith<$Res> {
  factory _$RecitationDraftCopyWith(
          _RecitationDraft value, $Res Function(_RecitationDraft) _then) =
      __$RecitationDraftCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String clientSubmissionId,
      String ownerCloudUserId,
      String? linkId,
      String? assignmentId,
      String? parentSubmissionId,
      QuranPortion portion,
      String? studentNotes,
      String localAudioPath,
      int audioDurationSec,
      int audioSizeBytes,
      DraftSyncStatus syncStatus,
      String? lastError,
      DateTime createdAt,
      DateTime updatedAt});

  @override
  $QuranPortionCopyWith<$Res> get portion;
}

/// @nodoc
class __$RecitationDraftCopyWithImpl<$Res>
    implements _$RecitationDraftCopyWith<$Res> {
  __$RecitationDraftCopyWithImpl(this._self, this._then);

  final _RecitationDraft _self;
  final $Res Function(_RecitationDraft) _then;

  /// Create a copy of RecitationDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? clientSubmissionId = null,
    Object? ownerCloudUserId = null,
    Object? linkId = freezed,
    Object? assignmentId = freezed,
    Object? parentSubmissionId = freezed,
    Object? portion = null,
    Object? studentNotes = freezed,
    Object? localAudioPath = null,
    Object? audioDurationSec = null,
    Object? audioSizeBytes = null,
    Object? syncStatus = null,
    Object? lastError = freezed,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(_RecitationDraft(
      clientSubmissionId: null == clientSubmissionId
          ? _self.clientSubmissionId
          : clientSubmissionId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerCloudUserId: null == ownerCloudUserId
          ? _self.ownerCloudUserId
          : ownerCloudUserId // ignore: cast_nullable_to_non_nullable
              as String,
      linkId: freezed == linkId
          ? _self.linkId
          : linkId // ignore: cast_nullable_to_non_nullable
              as String?,
      assignmentId: freezed == assignmentId
          ? _self.assignmentId
          : assignmentId // ignore: cast_nullable_to_non_nullable
              as String?,
      parentSubmissionId: freezed == parentSubmissionId
          ? _self.parentSubmissionId
          : parentSubmissionId // ignore: cast_nullable_to_non_nullable
              as String?,
      portion: null == portion
          ? _self.portion
          : portion // ignore: cast_nullable_to_non_nullable
              as QuranPortion,
      studentNotes: freezed == studentNotes
          ? _self.studentNotes
          : studentNotes // ignore: cast_nullable_to_non_nullable
              as String?,
      localAudioPath: null == localAudioPath
          ? _self.localAudioPath
          : localAudioPath // ignore: cast_nullable_to_non_nullable
              as String,
      audioDurationSec: null == audioDurationSec
          ? _self.audioDurationSec
          : audioDurationSec // ignore: cast_nullable_to_non_nullable
              as int,
      audioSizeBytes: null == audioSizeBytes
          ? _self.audioSizeBytes
          : audioSizeBytes // ignore: cast_nullable_to_non_nullable
              as int,
      syncStatus: null == syncStatus
          ? _self.syncStatus
          : syncStatus // ignore: cast_nullable_to_non_nullable
              as DraftSyncStatus,
      lastError: freezed == lastError
          ? _self.lastError
          : lastError // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }

  /// Create a copy of RecitationDraft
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
