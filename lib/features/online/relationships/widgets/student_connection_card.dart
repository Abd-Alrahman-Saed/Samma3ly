import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../online_providers.dart';
import '../providers/relationship_provider.dart';

class StudentConnectionCard extends ConsumerStatefulWidget {
  const StudentConnectionCard({super.key, this.showTerminateAction = true});

  final bool showTerminateAction;

  @override
  ConsumerState<StudentConnectionCard> createState() =>
      _StudentConnectionCardState();
}

class _StudentConnectionCardState extends ConsumerState<StudentConnectionCard> {
  final _codeCtrl = TextEditingController();
  String? _previewTeacherName;
  bool _busy = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 8) {
      AppSnackbar.error(context, 'أدخل كود الدعوة المكوّن من 8 رموز.');
      return;
    }
    setState(() => _busy = true);
    try {
      final name =
          await ref.read(relationshipRepositoryProvider).lookupInviteCode(code);
      if (mounted) setState(() => _previewTeacherName = name);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _redeem() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 8) {
      AppSnackbar.error(context, 'أدخل كود الدعوة المكوّن من 8 رموز.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(relationshipRepositoryProvider).redeemInviteCode(code);
      _codeCtrl.clear();
      setState(() => _previewTeacherName = null);
      ref.invalidate(studentActiveLinkProvider);
      if (mounted) {
        AppSnackbar.success(context, 'تم إرسال طلب الانضمام للمعلم.');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linkAsync = ref.watch(studentActiveLinkProvider);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: linkAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text(e.toString()),
        data: (link) {
          if (link == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'الارتباط بالمعلم',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _codeCtrl,
                  maxLength: 8,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'كود الدعوة (8 رموز)',
                    counterText: '',
                  ),
                ),
                if (_previewTeacherName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'المعلم: $_previewTeacherName',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _lookup,
                        child: const Text('معاينة'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _busy ? null : _redeem,
                        child: const Text('إرسال طلب'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          if (link.isPending) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'طلب انضمام معلق مع ${link.teacherDisplayName ?? "المعلم"}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          try {
                            await ref
                                .read(relationshipRepositoryProvider)
                                .cancelConnectionRequest(link.id);
                            ref.invalidate(studentActiveLinkProvider);
                            if (context.mounted) {
                              AppSnackbar.success(context, 'تم إلغاء الطلب.');
                            }
                          } catch (e) {
                            if (context.mounted) AppSnackbar.error(context, e);
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                  child: const Text('إلغاء الطلب'),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.school_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'معلمك الحالي: ${link.teacherDisplayName ?? "المعلم"}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.showTerminateAction) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'إنهاء الارتباط بالمعلم',
                            message:
                                'سيتم حذف تسجيلاتك غير المُقيّمة وإلغاء المهام المفتوحة، بينما تبقى التقييمات المنشورة محفوظة للقراءة فقط.',
                            confirmLabel: 'إنهاء الارتباط',
                            destructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          setState(() => _busy = true);
                          try {
                            await ref
                                .read(relationshipRepositoryProvider)
                                .terminateLink(link.id);
                            ref.invalidate(studentActiveLinkProvider);
                            if (context.mounted) {
                              AppSnackbar.success(
                                context,
                                'تم إنهاء الارتباط بنجاح.',
                              );
                            }
                          } catch (e) {
                            if (context.mounted) AppSnackbar.error(context, e);
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text('إنهاء الارتباط'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
