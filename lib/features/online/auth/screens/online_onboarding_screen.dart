import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_form_field.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../providers/online_auth_provider.dart';

class OnlineOnboardingScreen extends ConsumerStatefulWidget {
  const OnlineOnboardingScreen({super.key});

  @override
  ConsumerState<OnlineOnboardingScreen> createState() =>
      _OnlineOnboardingScreenState();
}

class _OnlineOnboardingScreenState
    extends ConsumerState<OnlineOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _isTeacher = true;
  bool _isStudent = false;
  bool _isMinor = false;
  bool _guardianConsent = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(onlineProfileProvider);
    if (existing != null) {
      _nameController.text = existing.displayName;
      if (existing.hasAnyRole) {
        _isTeacher = existing.isTeacher;
        _isStudent = existing.isStudent;
      }
      _isMinor = existing.isMinorSelfDeclared;
      _guardianConsent = existing.guardianConsentConfirmedAt != null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isTeacher && !_isStudent) {
      AppSnackbar.error(context, 'اختر دوراً واحداً على الأقل (معلم أو طالب).');
      return;
    }
    if (_isMinor && !_guardianConsent) {
      AppSnackbar.error(
        context,
        'يلزم تأكيد موافقة ولي الأمر للمستخدمين دون سن الرشد.',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final profile =
          await ref.read(onlineAuthProvider.notifier).completeOnboarding(
                displayName: _nameController.text.trim(),
                isTeacher: _isTeacher,
                isStudent: _isStudent,
                isMinorSelfDeclared: _isMinor,
                guardianConsentConfirmed: _guardianConsent,
              );
      if (!mounted) return;
      if (profile.isStudent && !profile.isTeacher) {
        context.go('/student');
      } else {
        context.go('/');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('إعداد الحساب السحابي')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'أكمل بياناتك للبدء في التسميع الأونلاين',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                AppFormField(
                  controller: _nameController,
                  label: 'الاسم المعروض',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'يرجى إدخال الاسم' : null,
                ),
                const SizedBox(height: 18),
                const Text(
                  'اختر دورك في التطبيق (يمكنك تفعيل الدورين معاً):',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _isTeacher,
                  onChanged: (v) => setState(() => _isTeacher = v ?? false),
                  title: const Text('معلم قرآن (متابعة وتقييم الطلاب)'),
                  activeColor: AppColors.primary,
                ),
                CheckboxListTile(
                  value: _isStudent,
                  onChanged: (v) => setState(() => _isStudent = v ?? false),
                  title: const Text('طالب (إرسال التسميع الصوتي للمعلم)'),
                  activeColor: AppColors.primary,
                ),
                if (_isStudent) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF3DD),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE6D096)),
                    ),
                    child: const Text(
                      'إرشاد لأولياء الأمور: للطلاب دون سن الرشد، يُفضّل تشغيل وضع الطالب تحت إشراف ولي الأمر. التسجيلات الصوتية تُحذف تلقائياً بعد 14 يوماً من التقييم أو 60 يوماً دون تقييم.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    value: _isMinor,
                    onChanged: (v) => setState(() {
                      _isMinor = v;
                      if (!v) _guardianConsent = false;
                    }),
                    title: const Text('الطالب دون سن الرشد (قاصر)'),
                    activeThumbColor: AppColors.primary,
                  ),
                  if (_isMinor)
                    CheckboxListTile(
                      value: _guardianConsent,
                      onChanged: (v) =>
                          setState(() => _guardianConsent = v ?? false),
                      title: const Text(
                        'أقرّ بموافقة ولي الأمر على تسجيل وإرسال الصوت للمعلم وفق سياسة الخصوصية وحذف الصوت التلقائي.',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      activeColor: AppColors.primary,
                    ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text('حفظ والمتابعة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
