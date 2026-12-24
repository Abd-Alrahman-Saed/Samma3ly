import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/services/online/audio_retention_formatter.dart';

/// Translates Supabase PostgREST, Auth, Storage, and Edge Function errors
/// into localized Arabic [AppError] instances (`NFR-027`).
abstract final class SupabaseErrorMapper {
  static AppError map(Object error) {
    if (error is AppError) return error;
    if (error is SocketException) return const AppError.network();

    if (error is FunctionException) {
      final details = error.details;
      final code = details is Map ? details['code']?.toString() : null;
      final messageAr = details is Map ? details['message_ar']?.toString() : null;
      return mapCode(code ?? '', fallbackMessage: messageAr, statusCode: error.status);
    }

    if (error is PostgrestException) {
      return mapCode(error.message, statusCode: int.tryParse(error.code ?? ''));
    }

    if (error is AuthRetryableFetchException) {
      return const AppError.network();
    }

    if (error is AuthException) {
      return AppError.auth(
        message: error.message.isNotEmpty
            ? 'تعذر المصادقة السحابية. سجّل الدخول مرة أخرى.'
            : 'سجّل الدخول مرة أخرى للمتابعة.',
      );
    }

    return AppError.unknown(
      message: 'حدث خطأ غير متوقع أثناء الاتصال بالخدمة السحابية.',
      originalError: error,
    );
  }

  static AppError mapCode(
    String rawCode, {
    String? fallbackMessage,
    int? statusCode,
  }) {
    final code = rawCode.trim();
    if (code.contains('STORAGE_CIRCUIT_BREAKER')) {
      return AppError.storageCircuitBreaker(
        message: fallbackMessage ??
            AudioRetentionFormatter.formatQuotaError('STORAGE_CIRCUIT_BREAKER'),
      );
    }
    if (code.contains('QUOTA_DAILY') ||
        code.contains('QUOTA_MONTHLY') ||
        code.contains('QUOTA_PENDING') ||
        code.contains('QUOTA_EXCEEDED')) {
      final matched = code.contains('QUOTA_DAILY')
          ? 'QUOTA_DAILY'
          : code.contains('QUOTA_MONTHLY')
              ? 'QUOTA_MONTHLY'
              : code.contains('QUOTA_PENDING')
                  ? 'QUOTA_PENDING'
                  : 'QUOTA_EXCEEDED';
      return AppError.quotaExceeded(
        message: fallbackMessage ??
            AudioRetentionFormatter.formatQuotaError(matched),
      );
    }
    if (code.contains('SELF_LINK_FORBIDDEN')) {
      return const AppError.validation(
        message: 'لا يمكنك ربط حسابك بنفسك كمعلم وطالب.',
      );
    }
    if (code.contains('RATE_LIMITED')) {
      return const AppError.quotaExceeded(
        message: 'تم تجاوز عدد المحاولات المسموح به. انتظر ساعة ثم حاول مجدداً.',
      );
    }
    if (code.contains('ACTIVE_LINK_EXISTS')) {
      return const AppError.conflict(
        message: 'لديك ارتباط نشط أو طلب قيد الانتظار بالفعل.',
      );
    }
    if (code.contains('INVALID_INVITE_CODE')) {
      return const AppError.validation(
        message: 'كود الدعوة غير صحيح أو تم إلغاؤه.',
      );
    }
    if (code.contains('ALREADY_IN_REVIEW')) {
      return const AppError.conflict(
        message: 'لا يمكن سحب التسميع بعد بدء المعلم في مراجعته.',
      );
    }
    if (code.contains('INTENT_CONFLICT')) {
      return const AppError.conflict(
        message: 'INTENT_CONFLICT: جاري تنظيف محاولة رفع سابقة.',
      );
    }
    if (code.contains('VERSION_CONFLICT')) {
      return const AppError.conflict(
        message: 'تم تعديل التقييم من جهاز آخر. حدّث الصفحة وحاول مرة أخرى.',
      );
    }
    if (code.contains('AUDIO_EXPIRED') || statusCode == 410) {
      return const AppError.audioExpired();
    }
    if (code.contains('UNAUTHENTICATED') || statusCode == 401) {
      return const AppError.auth();
    }
    if (code.contains('FORBIDDEN') ||
        code.contains('ACCESS_DENIED') ||
        code.contains('NO_ACTIVE_LINK') ||
        statusCode == 403) {
      return AppError.forbidden(
        message: fallbackMessage ?? 'ليس لديك صلاحية لتنفيذ هذا الإجراء.',
      );
    }
    if (code.contains('INVALID_SCORES')) {
      return const AppError.validation(
        message: 'الدرجات يجب أن تكون بين 0.0 و 10.0 برقم عشري واحد كحد أقصى.',
      );
    }
    if (code.contains('INVALID_TIMESTAMP_NOTE')) {
      return const AppError.validation(
        message: 'تحقق من توقيت ونص الملاحظة الزمنية (حتى 500 حرف).',
      );
    }
    if (code.contains('INVALID_OUTCOME')) {
      return const AppError.validation(
        message: 'اختر نتيجة صحيحة للتسميع (اجتاز أو يُعاد).',
      );
    }
    if (code.contains('INVALID_GENERAL_NOTES')) {
      return const AppError.validation(
        message: 'الملاحظات العامة تتجاوز الحد الأقصى (2000 حرف).',
      );
    }
    if (code.contains('INVALID_JUZ_COUNT')) {
      return const AppError.validation(
        message: 'عدد الأجزاء المحفوظة يجب أن يكون بين 0 و 30 جزءاً.',
      );
    }
    if (code.contains('INVALID_BADGE')) {
      return const AppError.validation(
        message: 'الشارة المختارة غير صالحة للمنح اليدوي.',
      );
    }
    if (code.contains('INVALID_NOTE')) {
      return const AppError.validation(
        message: 'ملاحظة الشارة يجب ألا تتجاوز 200 حرف.',
      );
    }
    if (code.contains('INVALID_FEEDBACK_AUDIO')) {
      return const AppError.validation(
        message: 'تعذر إرفاق الملاحظة الصوتية. أعد التسجيل وحاول مرة أخرى.',
      );
    }
    if (code.contains('INVALID_PORTION') ||
        code.contains('INVALID_AUDIO_FORMAT') ||
        code.contains('INVALID_REQUEST') ||
        statusCode == 422) {
      return AppError.validation(
        message: fallbackMessage ?? 'يرجى مراجعة البيانات المدخلة والمحاولة مجدداً.',
      );
    }
    if (statusCode == 503 || statusCode == 504) {
      return const AppError.network(
        message: 'الخدمة السحابية غير متاحة مؤقتاً. حاول لاحقاً.',
      );
    }
    return AppError.unknown(
      message: fallbackMessage ?? 'تعذر إتمام العملية. حاول مرة أخرى.',
    );
  }
}
