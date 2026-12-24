import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/core/utils/error_utils.dart';

void main() {
  test('all typed errors produce distinct, localized user messages', () {
    const errors = [
      AppError.database(message: 'SQL error'),
      AppError.validation(message: 'invalid'),
      AppError.unknown(message: 'unknown'),
      AppError.network(),
      AppError.auth(),
      AppError.forbidden(),
      AppError.quotaExceeded(),
      AppError.storageCircuitBreaker(),
      AppError.audio(),
      AppError.audioExpired(),
      AppError.conflict(),
    ];
    final messages =
        errors.map((e) => AppErrorUtils.friendlyMessage(e)).toSet();
    expect(messages, hasLength(errors.length));
    for (final message in messages) {
      expect(message, matches(RegExp('[ء-ي]')));
      expect(message, isNot(matches(RegExp('[a-zA-Z]'))));
    }
    expect(
        AppErrorUtils.friendlyMessage(
            const AppError.validation(message: 'ملف غير صالح')),
        'ملف غير صالح');
  });
}
