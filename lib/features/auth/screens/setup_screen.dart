import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/config/online_config.dart';
import 'package:quran_mobile/core/icons/app_icons.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/widgets/app_logo_mark.dart';
import 'package:quran_mobile/core/widgets/app_snackbar.dart';
import 'package:quran_mobile/features/auth/providers/auth_provider.dart';
import 'package:quran_mobile/online_providers.dart';

/// شاشة تسجيل الدخول الإلزامية بحساب جوجل (طالب أو معلم).
/// بعد تسجيل الدخول مرة واحدة، يعمل التطبيق أوفلاين بالجلسة والملف المحفوظين محلياً.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  bool _isLoading = false;

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final profile =
          await ref.read(onlineAuthProvider.notifier).signInWithGoogle();
      if (!mounted) return;
      if (!profile.hasAnyRole) {
        context.go('/online/onboarding');
      } else if (profile.isStudent && !profile.isTeacher) {
        context.go('/student');
      } else {
        ref.invalidate(authStateProvider);
        context.go('/');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCloudConfigured = OnlineConfig.isConfigured ||
        ref.watch(cloudAuthRepositoryProvider).isConfigured;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppLogoMark(
                  size: 54,
                  radius: 14,
                  icon: AppIcons.person,
                  iconSize: 26,
                  showBadge: false,
                ),
                const SizedBox(height: 14),
                const Text(
                  'مرحباً بك',
                  style: TextStyle(
                    fontFamily: 'Reem Kufi',
                    fontSize: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'سجّل الدخول بحساب جوجل لتحديد دورك (معلم أو طالب) والبدء في استخدام التطبيق',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  onPressed:
                      (_isLoading || !isCloudConfigured) ? null : _signInWithGoogle,
                  icon: _isLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.login_rounded),
                  label: const Text('تسجيل الدخول بحساب جوجل'),
                ),
                if (!isCloudConfigured) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'الخدمة السحابية غير مُعدّة في هذه النسخة.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
