// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_error.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppError {
  String get message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AppErrorCopyWith<AppError> get copyWith =>
      _$AppErrorCopyWithImpl<AppError>(this as AppError, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AppError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError(message: $message)';
  }
}

/// @nodoc
abstract mixin class $AppErrorCopyWith<$Res> {
  factory $AppErrorCopyWith(AppError value, $Res Function(AppError) _then) =
      _$AppErrorCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$AppErrorCopyWithImpl<$Res> implements $AppErrorCopyWith<$Res> {
  _$AppErrorCopyWithImpl(this._self, this._then);

  final AppError _self;
  final $Res Function(AppError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? message = null,
  }) {
    return _then(_self.copyWith(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [AppError].
extension AppErrorPatterns on AppError {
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
  TResult maybeMap<TResult extends Object?>({
    TResult Function(DatabaseError value)? database,
    TResult Function(ValidationError value)? validation,
    TResult Function(UnknownError value)? unknown,
    TResult Function(NetworkError value)? network,
    TResult Function(AuthError value)? auth,
    TResult Function(ForbiddenError value)? forbidden,
    TResult Function(QuotaExceededError value)? quotaExceeded,
    TResult Function(StorageCircuitBreakerError value)? storageCircuitBreaker,
    TResult Function(AudioError value)? audio,
    TResult Function(AudioExpiredError value)? audioExpired,
    TResult Function(ConflictError value)? conflict,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError() when database != null:
        return database(_that);
      case ValidationError() when validation != null:
        return validation(_that);
      case UnknownError() when unknown != null:
        return unknown(_that);
      case NetworkError() when network != null:
        return network(_that);
      case AuthError() when auth != null:
        return auth(_that);
      case ForbiddenError() when forbidden != null:
        return forbidden(_that);
      case QuotaExceededError() when quotaExceeded != null:
        return quotaExceeded(_that);
      case StorageCircuitBreakerError() when storageCircuitBreaker != null:
        return storageCircuitBreaker(_that);
      case AudioError() when audio != null:
        return audio(_that);
      case AudioExpiredError() when audioExpired != null:
        return audioExpired(_that);
      case ConflictError() when conflict != null:
        return conflict(_that);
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
  TResult map<TResult extends Object?>({
    required TResult Function(DatabaseError value) database,
    required TResult Function(ValidationError value) validation,
    required TResult Function(UnknownError value) unknown,
    required TResult Function(NetworkError value) network,
    required TResult Function(AuthError value) auth,
    required TResult Function(ForbiddenError value) forbidden,
    required TResult Function(QuotaExceededError value) quotaExceeded,
    required TResult Function(StorageCircuitBreakerError value)
        storageCircuitBreaker,
    required TResult Function(AudioError value) audio,
    required TResult Function(AudioExpiredError value) audioExpired,
    required TResult Function(ConflictError value) conflict,
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError():
        return database(_that);
      case ValidationError():
        return validation(_that);
      case UnknownError():
        return unknown(_that);
      case NetworkError():
        return network(_that);
      case AuthError():
        return auth(_that);
      case ForbiddenError():
        return forbidden(_that);
      case QuotaExceededError():
        return quotaExceeded(_that);
      case StorageCircuitBreakerError():
        return storageCircuitBreaker(_that);
      case AudioError():
        return audio(_that);
      case AudioExpiredError():
        return audioExpired(_that);
      case ConflictError():
        return conflict(_that);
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
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(DatabaseError value)? database,
    TResult? Function(ValidationError value)? validation,
    TResult? Function(UnknownError value)? unknown,
    TResult? Function(NetworkError value)? network,
    TResult? Function(AuthError value)? auth,
    TResult? Function(ForbiddenError value)? forbidden,
    TResult? Function(QuotaExceededError value)? quotaExceeded,
    TResult? Function(StorageCircuitBreakerError value)? storageCircuitBreaker,
    TResult? Function(AudioError value)? audio,
    TResult? Function(AudioExpiredError value)? audioExpired,
    TResult? Function(ConflictError value)? conflict,
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError() when database != null:
        return database(_that);
      case ValidationError() when validation != null:
        return validation(_that);
      case UnknownError() when unknown != null:
        return unknown(_that);
      case NetworkError() when network != null:
        return network(_that);
      case AuthError() when auth != null:
        return auth(_that);
      case ForbiddenError() when forbidden != null:
        return forbidden(_that);
      case QuotaExceededError() when quotaExceeded != null:
        return quotaExceeded(_that);
      case StorageCircuitBreakerError() when storageCircuitBreaker != null:
        return storageCircuitBreaker(_that);
      case AudioError() when audio != null:
        return audio(_that);
      case AudioExpiredError() when audioExpired != null:
        return audioExpired(_that);
      case ConflictError() when conflict != null:
        return conflict(_that);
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
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(String message, String? operation)? database,
    TResult Function(String message, Map<String, String> fieldErrors)?
        validation,
    TResult Function(String message, Object? originalError)? unknown,
    TResult Function(String message)? network,
    TResult Function(String message)? auth,
    TResult Function(String message)? forbidden,
    TResult Function(String message)? quotaExceeded,
    TResult Function(String message)? storageCircuitBreaker,
    TResult Function(String message)? audio,
    TResult Function(String message)? audioExpired,
    TResult Function(String message)? conflict,
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError() when database != null:
        return database(_that.message, _that.operation);
      case ValidationError() when validation != null:
        return validation(_that.message, _that.fieldErrors);
      case UnknownError() when unknown != null:
        return unknown(_that.message, _that.originalError);
      case NetworkError() when network != null:
        return network(_that.message);
      case AuthError() when auth != null:
        return auth(_that.message);
      case ForbiddenError() when forbidden != null:
        return forbidden(_that.message);
      case QuotaExceededError() when quotaExceeded != null:
        return quotaExceeded(_that.message);
      case StorageCircuitBreakerError() when storageCircuitBreaker != null:
        return storageCircuitBreaker(_that.message);
      case AudioError() when audio != null:
        return audio(_that.message);
      case AudioExpiredError() when audioExpired != null:
        return audioExpired(_that.message);
      case ConflictError() when conflict != null:
        return conflict(_that.message);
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
  TResult when<TResult extends Object?>({
    required TResult Function(String message, String? operation) database,
    required TResult Function(String message, Map<String, String> fieldErrors)
        validation,
    required TResult Function(String message, Object? originalError) unknown,
    required TResult Function(String message) network,
    required TResult Function(String message) auth,
    required TResult Function(String message) forbidden,
    required TResult Function(String message) quotaExceeded,
    required TResult Function(String message) storageCircuitBreaker,
    required TResult Function(String message) audio,
    required TResult Function(String message) audioExpired,
    required TResult Function(String message) conflict,
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError():
        return database(_that.message, _that.operation);
      case ValidationError():
        return validation(_that.message, _that.fieldErrors);
      case UnknownError():
        return unknown(_that.message, _that.originalError);
      case NetworkError():
        return network(_that.message);
      case AuthError():
        return auth(_that.message);
      case ForbiddenError():
        return forbidden(_that.message);
      case QuotaExceededError():
        return quotaExceeded(_that.message);
      case StorageCircuitBreakerError():
        return storageCircuitBreaker(_that.message);
      case AudioError():
        return audio(_that.message);
      case AudioExpiredError():
        return audioExpired(_that.message);
      case ConflictError():
        return conflict(_that.message);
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
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(String message, String? operation)? database,
    TResult? Function(String message, Map<String, String> fieldErrors)?
        validation,
    TResult? Function(String message, Object? originalError)? unknown,
    TResult? Function(String message)? network,
    TResult? Function(String message)? auth,
    TResult? Function(String message)? forbidden,
    TResult? Function(String message)? quotaExceeded,
    TResult? Function(String message)? storageCircuitBreaker,
    TResult? Function(String message)? audio,
    TResult? Function(String message)? audioExpired,
    TResult? Function(String message)? conflict,
  }) {
    final _that = this;
    switch (_that) {
      case DatabaseError() when database != null:
        return database(_that.message, _that.operation);
      case ValidationError() when validation != null:
        return validation(_that.message, _that.fieldErrors);
      case UnknownError() when unknown != null:
        return unknown(_that.message, _that.originalError);
      case NetworkError() when network != null:
        return network(_that.message);
      case AuthError() when auth != null:
        return auth(_that.message);
      case ForbiddenError() when forbidden != null:
        return forbidden(_that.message);
      case QuotaExceededError() when quotaExceeded != null:
        return quotaExceeded(_that.message);
      case StorageCircuitBreakerError() when storageCircuitBreaker != null:
        return storageCircuitBreaker(_that.message);
      case AudioError() when audio != null:
        return audio(_that.message);
      case AudioExpiredError() when audioExpired != null:
        return audioExpired(_that.message);
      case ConflictError() when conflict != null:
        return conflict(_that.message);
      case _:
        return null;
    }
  }
}

/// @nodoc

class DatabaseError implements AppError {
  const DatabaseError({required this.message, this.operation});

  @override
  final String message;
  final String? operation;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DatabaseErrorCopyWith<DatabaseError> get copyWith =>
      _$DatabaseErrorCopyWithImpl<DatabaseError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DatabaseError &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.operation, operation) ||
                other.operation == operation));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message, operation);

  @override
  String toString() {
    return 'AppError.database(message: $message, operation: $operation)';
  }
}

/// @nodoc
abstract mixin class $DatabaseErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $DatabaseErrorCopyWith(
          DatabaseError value, $Res Function(DatabaseError) _then) =
      _$DatabaseErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message, String? operation});
}

/// @nodoc
class _$DatabaseErrorCopyWithImpl<$Res>
    implements $DatabaseErrorCopyWith<$Res> {
  _$DatabaseErrorCopyWithImpl(this._self, this._then);

  final DatabaseError _self;
  final $Res Function(DatabaseError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
    Object? operation = freezed,
  }) {
    return _then(DatabaseError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
      operation: freezed == operation
          ? _self.operation
          : operation // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class ValidationError implements AppError {
  const ValidationError(
      {required this.message, final Map<String, String> fieldErrors = const {}})
      : _fieldErrors = fieldErrors;

  @override
  final String message;
  final Map<String, String> _fieldErrors;
  @JsonKey()
  Map<String, String> get fieldErrors {
    if (_fieldErrors is EqualUnmodifiableMapView) return _fieldErrors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_fieldErrors);
  }

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ValidationErrorCopyWith<ValidationError> get copyWith =>
      _$ValidationErrorCopyWithImpl<ValidationError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ValidationError &&
            (identical(other.message, message) || other.message == message) &&
            const DeepCollectionEquality()
                .equals(other._fieldErrors, _fieldErrors));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType, message, const DeepCollectionEquality().hash(_fieldErrors));

  @override
  String toString() {
    return 'AppError.validation(message: $message, fieldErrors: $fieldErrors)';
  }
}

/// @nodoc
abstract mixin class $ValidationErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $ValidationErrorCopyWith(
          ValidationError value, $Res Function(ValidationError) _then) =
      _$ValidationErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message, Map<String, String> fieldErrors});
}

/// @nodoc
class _$ValidationErrorCopyWithImpl<$Res>
    implements $ValidationErrorCopyWith<$Res> {
  _$ValidationErrorCopyWithImpl(this._self, this._then);

  final ValidationError _self;
  final $Res Function(ValidationError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
    Object? fieldErrors = null,
  }) {
    return _then(ValidationError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
      fieldErrors: null == fieldErrors
          ? _self._fieldErrors
          : fieldErrors // ignore: cast_nullable_to_non_nullable
              as Map<String, String>,
    ));
  }
}

/// @nodoc

class UnknownError implements AppError {
  const UnknownError({required this.message, this.originalError});

  @override
  final String message;
  final Object? originalError;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $UnknownErrorCopyWith<UnknownError> get copyWith =>
      _$UnknownErrorCopyWithImpl<UnknownError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is UnknownError &&
            (identical(other.message, message) || other.message == message) &&
            const DeepCollectionEquality()
                .equals(other.originalError, originalError));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType, message, const DeepCollectionEquality().hash(originalError));

  @override
  String toString() {
    return 'AppError.unknown(message: $message, originalError: $originalError)';
  }
}

/// @nodoc
abstract mixin class $UnknownErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $UnknownErrorCopyWith(
          UnknownError value, $Res Function(UnknownError) _then) =
      _$UnknownErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message, Object? originalError});
}

/// @nodoc
class _$UnknownErrorCopyWithImpl<$Res> implements $UnknownErrorCopyWith<$Res> {
  _$UnknownErrorCopyWithImpl(this._self, this._then);

  final UnknownError _self;
  final $Res Function(UnknownError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
    Object? originalError = freezed,
  }) {
    return _then(UnknownError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
      originalError:
          freezed == originalError ? _self.originalError : originalError,
    ));
  }
}

/// @nodoc

class NetworkError implements AppError {
  const NetworkError(
      {this.message =
          'تعذر الاتصال. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NetworkErrorCopyWith<NetworkError> get copyWith =>
      _$NetworkErrorCopyWithImpl<NetworkError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NetworkError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.network(message: $message)';
  }
}

/// @nodoc
abstract mixin class $NetworkErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $NetworkErrorCopyWith(
          NetworkError value, $Res Function(NetworkError) _then) =
      _$NetworkErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$NetworkErrorCopyWithImpl<$Res> implements $NetworkErrorCopyWith<$Res> {
  _$NetworkErrorCopyWithImpl(this._self, this._then);

  final NetworkError _self;
  final $Res Function(NetworkError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(NetworkError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class AuthError implements AppError {
  const AuthError({this.message = 'سجّل الدخول مرة أخرى للمتابعة.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AuthErrorCopyWith<AuthError> get copyWith =>
      _$AuthErrorCopyWithImpl<AuthError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AuthError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.auth(message: $message)';
  }
}

/// @nodoc
abstract mixin class $AuthErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $AuthErrorCopyWith(AuthError value, $Res Function(AuthError) _then) =
      _$AuthErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$AuthErrorCopyWithImpl<$Res> implements $AuthErrorCopyWith<$Res> {
  _$AuthErrorCopyWithImpl(this._self, this._then);

  final AuthError _self;
  final $Res Function(AuthError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(AuthError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class ForbiddenError implements AppError {
  const ForbiddenError({this.message = 'ليس لديك صلاحية لتنفيذ هذا الإجراء.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ForbiddenErrorCopyWith<ForbiddenError> get copyWith =>
      _$ForbiddenErrorCopyWithImpl<ForbiddenError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ForbiddenError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.forbidden(message: $message)';
  }
}

/// @nodoc
abstract mixin class $ForbiddenErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $ForbiddenErrorCopyWith(
          ForbiddenError value, $Res Function(ForbiddenError) _then) =
      _$ForbiddenErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$ForbiddenErrorCopyWithImpl<$Res>
    implements $ForbiddenErrorCopyWith<$Res> {
  _$ForbiddenErrorCopyWithImpl(this._self, this._then);

  final ForbiddenError _self;
  final $Res Function(ForbiddenError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(ForbiddenError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class QuotaExceededError implements AppError {
  const QuotaExceededError(
      {this.message = 'وصلت إلى الحد المسموح به. حاول لاحقًا.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $QuotaExceededErrorCopyWith<QuotaExceededError> get copyWith =>
      _$QuotaExceededErrorCopyWithImpl<QuotaExceededError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is QuotaExceededError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.quotaExceeded(message: $message)';
  }
}

/// @nodoc
abstract mixin class $QuotaExceededErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $QuotaExceededErrorCopyWith(
          QuotaExceededError value, $Res Function(QuotaExceededError) _then) =
      _$QuotaExceededErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$QuotaExceededErrorCopyWithImpl<$Res>
    implements $QuotaExceededErrorCopyWith<$Res> {
  _$QuotaExceededErrorCopyWithImpl(this._self, this._then);

  final QuotaExceededError _self;
  final $Res Function(QuotaExceededError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(QuotaExceededError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class StorageCircuitBreakerError implements AppError {
  const StorageCircuitBreakerError(
      {this.message = 'رفع التسجيلات متوقف مؤقتًا. حاول لاحقًا.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $StorageCircuitBreakerErrorCopyWith<StorageCircuitBreakerError>
      get copyWith =>
          _$StorageCircuitBreakerErrorCopyWithImpl<StorageCircuitBreakerError>(
              this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is StorageCircuitBreakerError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.storageCircuitBreaker(message: $message)';
  }
}

/// @nodoc
abstract mixin class $StorageCircuitBreakerErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $StorageCircuitBreakerErrorCopyWith(StorageCircuitBreakerError value,
          $Res Function(StorageCircuitBreakerError) _then) =
      _$StorageCircuitBreakerErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$StorageCircuitBreakerErrorCopyWithImpl<$Res>
    implements $StorageCircuitBreakerErrorCopyWith<$Res> {
  _$StorageCircuitBreakerErrorCopyWithImpl(this._self, this._then);

  final StorageCircuitBreakerError _self;
  final $Res Function(StorageCircuitBreakerError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(StorageCircuitBreakerError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class AudioError implements AppError {
  const AudioError(
      {this.message = 'تعذر التعامل مع التسجيل الصوتي. حاول مرة أخرى.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AudioErrorCopyWith<AudioError> get copyWith =>
      _$AudioErrorCopyWithImpl<AudioError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AudioError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.audio(message: $message)';
  }
}

/// @nodoc
abstract mixin class $AudioErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $AudioErrorCopyWith(
          AudioError value, $Res Function(AudioError) _then) =
      _$AudioErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$AudioErrorCopyWithImpl<$Res> implements $AudioErrorCopyWith<$Res> {
  _$AudioErrorCopyWithImpl(this._self, this._then);

  final AudioError _self;
  final $Res Function(AudioError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(AudioError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class AudioExpiredError implements AppError {
  const AudioExpiredError({this.message = 'انتهت مدة الاحتفاظ بهذا التسجيل.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AudioExpiredErrorCopyWith<AudioExpiredError> get copyWith =>
      _$AudioExpiredErrorCopyWithImpl<AudioExpiredError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AudioExpiredError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.audioExpired(message: $message)';
  }
}

/// @nodoc
abstract mixin class $AudioExpiredErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $AudioExpiredErrorCopyWith(
          AudioExpiredError value, $Res Function(AudioExpiredError) _then) =
      _$AudioExpiredErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$AudioExpiredErrorCopyWithImpl<$Res>
    implements $AudioExpiredErrorCopyWith<$Res> {
  _$AudioExpiredErrorCopyWithImpl(this._self, this._then);

  final AudioExpiredError _self;
  final $Res Function(AudioExpiredError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(AudioExpiredError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class ConflictError implements AppError {
  const ConflictError(
      {this.message = 'تغيرت البيانات. حدّث الصفحة وحاول مرة أخرى.'});

  @override
  @JsonKey()
  final String message;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ConflictErrorCopyWith<ConflictError> get copyWith =>
      _$ConflictErrorCopyWithImpl<ConflictError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ConflictError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() {
    return 'AppError.conflict(message: $message)';
  }
}

/// @nodoc
abstract mixin class $ConflictErrorCopyWith<$Res>
    implements $AppErrorCopyWith<$Res> {
  factory $ConflictErrorCopyWith(
          ConflictError value, $Res Function(ConflictError) _then) =
      _$ConflictErrorCopyWithImpl;
  @override
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$ConflictErrorCopyWithImpl<$Res>
    implements $ConflictErrorCopyWith<$Res> {
  _$ConflictErrorCopyWithImpl(this._self, this._then);

  final ConflictError _self;
  final $Res Function(ConflictError) _then;

  /// Create a copy of AppError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
  }) {
    return _then(ConflictError(
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
