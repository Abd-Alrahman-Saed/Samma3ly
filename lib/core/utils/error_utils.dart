import 'dart:developer' as developer;

import 'package:quran_mobile/core/errors/app_error.dart';

class AppErrorUtils {
  static final RegExp _arabic = RegExp(r'[؀-ۿ]');

  static const String genericMessage = 'حدث خطأ غير متوقع. الرجاء المحاولة مرة أخرى.';

  static String _localized(String message, String fallback) =>
      _arabic.hasMatch(message) && !RegExp('[a-zA-Z]').hasMatch(message)
          ? message
          : fallback;

  /// Logs the raw [error] for developers and returns a friendly Arabic
  /// message safe to show to end users. If [error] already carries a
  /// human-written Arabic message (e.g. a domain-level exception), that
  /// message is surfaced as-is; otherwise a generic message is returned so
  /// raw technical/exception text never reaches the UI.
  static String friendlyMessage(Object error, [StackTrace? stackTrace]) {
    if (error is AppError) {
      return switch (error) {
        DatabaseError(:final message) => _localized(message, 'تعذر حفظ البيانات أو قراءتها.'),
        ValidationError(:final message) => _localized(message, 'راجع البيانات المدخلة.'),
        UnknownError() => genericMessage,
        NetworkError() => const AppError.network().message,
        AuthError() => const AppError.auth().message,
        ForbiddenError() => const AppError.forbidden().message,
        QuotaExceededError() => const AppError.quotaExceeded().message,
        StorageCircuitBreakerError() => const AppError.storageCircuitBreaker().message,
        AudioError() => const AppError.audio().message,
        AudioExpiredError() => const AppError.audioExpired().message,
        ConflictError() => const AppError.conflict().message,
      };
    }
    developer.log('Unhandled error', error: error, stackTrace: stackTrace, name: 'quran_mobile');

    final raw = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    if (raw.isNotEmpty && _arabic.hasMatch(raw)) {
      return raw;
    }
    return genericMessage;
  }
}
