import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/online_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../providers/online_auth_provider.dart';

class CloudAccountSettingsSection extends ConsumerStatefulWidget {
  const CloudAccountSettingsSection({super.key});

  @override
  ConsumerState<CloudAccountSettingsSection> createState() =>
      _CloudAccountSettingsSectionState();
}

class _CloudAccountSettingsSectionState
    extends ConsumerState<CloudAccountSettingsSection> {
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      final profile =
          await ref.read(onlineAuthProvider.notifier).signInWithGoogle();
      if (!mounted) return;
      if (!profile.hasAnyRole) {
        context.push('/online/onboarding');
      } else {
        AppSnackbar.success(context, 'تم ربط الحساب السحابي بنجاح');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await ref.read(onlineAuthProvider.notifier).signOut();
      if (mounted) {
        AppSnackbar.success(
          context,
          'تم تسجيل الخروج من الحساب السحابي (بياناتك المحلية محفوظة).',
        );
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteCloudAccount() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'حذف الحساب السحابي نهائياً',
      message:
          'سيتم حذف حسابك السحابي وجميع التسجيلات الصوتية والمهام والتقييمات السحابية نهائياً. ستبقى بياناتك المحلية (الطلاب، الجلسات، الحلقات) محفوظة بالكامل على جهازك.',
      confirmLabel: 'حذف حسابي السحابي',
      cancelLabel: 'إلغاء',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(onlineAuthProvider.notifier).deleteCloudAccount();
      if (mounted) {
        AppSnackbar.success(
          context,
          'تم حذف حسابك السحابي بنجاح مع الحفاظ على بياناتك المحلية.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(onlineProfileProvider);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الحساب السحابي (التسميع الأونلاين)',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      profile != null
                          ? '${profile.displayName} • ${profile.hasDualRole ? "معلم وطالب" : profile.isTeacher ? "معلم" : "طالب"}'
                          : OnlineConfig.isConfigured
                              ? 'غير متصل بحساب سحابي (الوضع الأوفلاين يعمل بالكامل)'
                              : 'الوضع الأوفلاين مفعل — الميزات السحابية غير مُعدة في هذه النسخة',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (profile == null) ...[
            if (OnlineConfig.isConfigured)
              ElevatedButton(
                onPressed: _busy ? null : _signIn,
                child: _busy
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Text('تسجيل الدخول بحساب جوجل'),
              ),
          ] else ...[
            if (profile.isOperator) ...[
              OutlinedButton.icon(
                onPressed: _busy ? null : () => context.push('/online/operator-health'),
                icon: const Icon(Icons.monitor_heart_outlined, size: 18),
                label: const Text('صحة النظام السحابي (المشغّل)'),
              ),
              const SizedBox(height: 8),
            ],
            if (!profile.hasDualRole)
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () async {
                        // Activating Student role must pass through onboarding for DEC-012 guardian consent.
                        if (!profile.isStudent) {
                          context.push('/online/onboarding');
                          return;
                        }
                        setState(() => _busy = true);
                        try {
                          await ref
                              .read(onlineAuthProvider.notifier)
                              .activateSecondRole(
                                isTeacher: true,
                                isStudent: true,
                              );
                          if (context.mounted) {
                            AppSnackbar.success(
                              context,
                              'تم تفعيل الدور الثاني (معلم + طالب) بنجاح.',
                            );
                          }
                        } catch (e) {
                          if (context.mounted) AppSnackbar.error(context, e);
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                child: Text(
                  profile.isTeacher
                      ? 'تفعيل وضع الطالب أيضاً'
                      : 'تفعيل وضع المعلم أيضاً',
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _signOut,
                    child: const Text('تسجيل الخروج'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton(
                    onPressed: _busy ? null : _deleteCloudAccount,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    child: const Text('حذف حسابي السحابي'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
