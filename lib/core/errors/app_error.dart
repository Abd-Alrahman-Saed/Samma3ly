import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_error.freezed.dart';

@freezed
sealed class AppError with _$AppError {
  const factory AppError.database({
    required String message,
    String? operation,
  }) = DatabaseError;

  const factory AppError.validation({
    required String message,
    @Default({}) Map<String, String> fieldErrors,
  }) = ValidationError;

  const factory AppError.unknown({
    required String message,
    Object? originalError,
  }) = UnknownError;

  const factory AppError.network(
      {@Default('تعذر الاتصال. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.')
      String message}) = NetworkError;
  const factory AppError.auth(
      {@Default('سجّل الدخول مرة أخرى للمتابعة.') String message}) = AuthError;
  const factory AppError.forbidden(
          {@Default('ليس لديك صلاحية لتنفيذ هذا الإجراء.') String message}) =
      ForbiddenError;
  const factory AppError.quotaExceeded(
          {@Default('وصلت إلى الحد المسموح به. حاول لاحقًا.') String message}) =
      QuotaExceededError;
  const factory AppError.storageCircuitBreaker(
      {@Default('رفع التسجيلات متوقف مؤقتًا. حاول لاحقًا.')
      String message}) = StorageCircuitBreakerError;
  const factory AppError.audio(
      {@Default('تعذر التعامل مع التسجيل الصوتي. حاول مرة أخرى.')
      String message}) = AudioError;
  const factory AppError.audioExpired(
          {@Default('انتهت مدة الاحتفاظ بهذا التسجيل.') String message}) =
      AudioExpiredError;
  const factory AppError.conflict(
      {@Default('تغيرت البيانات. حدّث الصفحة وحاول مرة أخرى.')
      String message}) = ConflictError;
}
