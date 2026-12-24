import 'package:google_sign_in/google_sign_in.dart';
import '../../core/config/online_config.dart';
import '../../core/errors/app_error.dart';

class GoogleAuthTokens {
  const GoogleAuthTokens({required this.idToken, this.accessToken});

  final String idToken;
  final String? accessToken;
}

abstract interface class GoogleOAuthGateway {
  Future<GoogleAuthTokens> signIn();
  Future<void> signOut();
}

/// `google_sign_in` v7 Credential Manager adapter (`DEC-001`, `ADR-003`).
class GoogleOAuthAdapter implements GoogleOAuthGateway {
  GoogleOAuthAdapter({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final webClientId = OnlineConfig.googleWebClientId.trim();
    if (webClientId.isEmpty) {
      throw const AppError.auth(
        message: 'تسجيل الدخول بحساب جوجل غير مُعد في هذه النسخة.',
      );
    }
    await _googleSignIn.initialize(serverClientId: webClientId);
    _initialized = true;
  }

  @override
  Future<GoogleAuthTokens> signIn() async {
    await _ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppError.auth(
          message: 'تعذر الحصول على رمز التحقق من حساب جوجل.',
        );
      }
      return GoogleAuthTokens(idToken: idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AppError.auth(message: 'تم إلغاء تسجيل الدخول بحساب جوجل.');
      }
      throw const AppError.auth(
        message: 'تعذر تسجيل الدخول بحساب جوجل. تحقق من الاتصال وحاول مجدداً.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore sign-out errors during cleanup.
    }
  }
}
