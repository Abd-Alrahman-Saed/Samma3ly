import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';
import '../../../../online_providers.dart';
import '../../../../providers.dart';
import '../../leaderboard/providers/leaderboard_provider.dart';
import '../providers/relationship_provider.dart';

class TeacherOnlineStudentsScreen extends ConsumerStatefulWidget {
  const TeacherOnlineStudentsScreen({super.key});

  @override
  ConsumerState<TeacherOnlineStudentsScreen> createState() =>
      _TeacherOnlineStudentsScreenState();
}

class _TeacherOnlineStudentsScreenState
    extends ConsumerState<TeacherOnlineStudentsScreen> {
  bool _busy = false;

  Future<void> _generateCode() async {
    setState(() => _busy = true);
    try {
      await ref.read(relationshipRepositoryProvider).generateInviteCode();
      ref.invalidate(teacherRelationshipsProvider);
      if (mounted) {
        AppSnackbar.success(context, 'تم توليد كود دعوة جديد وإلغاء الكود السابق.');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approveRequest(TeacherStudentLink link) async {
    final approvalSvc = ref.read(relationshipApprovalServiceProvider);
    final returning = await approvalSvc.findReturningLocalStudent(link.studentId);
    final unlinked = await approvalSvc.listUnlinkedLocalStudents();
    if (!mounted) return;

    int? selectedLocalId = returning?.id;
    bool createNew = returning == null && unlinked.isEmpty;
    final nameCtrl = TextEditingController(
      text: link.studentDisplayName ?? 'طالب أونلاين',
    );

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'ربط الطالب بسجل محلي (1 إلى 1)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (returning != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F3EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'تم التعرف على سجل سابق لهذا الطالب: ${returning.fullName}',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 12),
                  ),
                ),
              const SizedBox(height: 10),
              if (returning == null && unlinked.isNotEmpty) ...[
                SwitchListTile(
                  value: createNew,
                  onChanged: (v) => setSheet(() => createNew = v),
                  title: const Text('إنشاء سجل طالب محلي جديد'),
                ),
              ],
              if (!createNew) ...[
                DropdownButtonFormField<int>(
                  initialValue: selectedLocalId,
                  decoration: const InputDecoration(
                    labelText: 'اختر الطالب المحلي',
                  ),
                  items: [
                    if (returning != null)
                      DropdownMenuItem(
                        value: returning.id,
                        child: Text('${returning.fullName} (سجل سابق)'),
                      )
                    else
                      for (final s in unlinked)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(s.fullName),
                        ),
                  ],
                  onChanged: returning != null
                      ? null
                      : (v) => setSheet(() => selectedLocalId = v),
                ),
              ] else ...[
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setSheet(() {}),
                  decoration: const InputDecoration(
                    labelText: 'اسم الطالب المحلي الجديد',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: ((createNew && nameCtrl.text.trim().isNotEmpty) ||
                        (!createNew && selectedLocalId != null))
                    ? () => Navigator.pop(ctx, true)
                    : null,
                child: const Text('تأكيد القبول والربط'),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      nameCtrl.dispose();
      return;
    }

    setState(() => _busy = true);
    try {
      await approvalSvc.approveAndBindLocalStudent(
        link: link,
        existingLocalStudentId: createNew ? null : selectedLocalId,
        createNew: createNew,
        newLocalStudentName: createNew ? nameCtrl.text.trim() : null,
      );
      ref.invalidate(teacherRelationshipsProvider);
      if (mounted) {
        AppSnackbar.success(context, 'تم قبول الطالب وربطه بسجله المحلي بنجاح.');
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      nameCtrl.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rejectRequest(TeacherStudentLink link) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(relationshipRepositoryProvider)
          .respondConnectionRequest(linkId: link.id, approve: false);
      ref.invalidate(teacherRelationshipsProvider);
      if (mounted) AppSnackbar.success(context, 'تم رفض طلب الانضمام.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editMemorizedJuz(TeacherStudentLink link) async {
    var selected = link.memorizedJuzCount.clamp(0, 30);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(
            'الأجزاء المحفوظة — ${link.studentDisplayName ?? "طالب"}',
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'حدّد إجمالي عدد الأجزاء المحفوظة (0 إلى 30):',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    key: const Key('juz_decrement_btn'),
                    onPressed: selected > 0
                        ? () => setDialog(() => selected--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 18),
                  Text(
                    '$selected / 30',
                    key: const Key('juz_count_label'),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 18),
                  IconButton.outlined(
                    key: const Key('juz_increment_btn'),
                    onPressed: selected < 30
                        ? () => setDialog(() => selected++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              key: const Key('juz_save_btn'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(leaderboardRepositoryProvider).setStudentMemorizedJuz(
            studentId: link.studentId,
            juzCount: selected,
          );
      ref.invalidate(teacherRelationshipsProvider);
      ref.invalidate(teacherLeaderboardProvider);
      if (mounted) {
        AppSnackbar.success(
          context,
          'تم تحديث عدد الأجزاء المحفوظة إلى $selected جزء.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _terminateLink(TeacherStudentLink link) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'إنهاء الارتباط بالطالب',
      message:
          'سيتم إلغاء المهام المفتوحة وحذف التسجيلات الصوتية غير المُقيّمة فوراً، بينما تبقى التقييمات النصية المنشورة محفوظة للقراءة فقط.',
      confirmLabel: 'إنهاء الارتباط',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(relationshipRepositoryProvider).terminateLink(link.id);
      ref.invalidate(teacherRelationshipsProvider);
      if (mounted) AppSnackbar.success(context, 'تم إنهاء الارتباط بنجاح.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(teacherRelationshipsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('طلاب التسميع الأونلاين')),
      body: stateAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (data) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(teacherRelationshipsProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Invite Code Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'كود دعوة الطلاب',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (data.activeInviteCode != null) ...[
                      SelectableText(
                        data.activeInviteCode!.code,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: data.activeInviteCode!.code),
                                );
                                AppSnackbar.success(context, 'تم نسخ كود الدعوة');
                              },
                              child: const Text('نسخ'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      'كود الانضمام لحلقة التسميع في تطبيق سمَّعلي: ${data.activeInviteCode!.code}',
                                ),
                              ),
                              child: const Text('مشاركة'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    ElevatedButton(
                      onPressed: _busy ? null : _generateCode,
                      child: Text(
                        data.activeInviteCode == null
                            ? 'توليد كود دعوة'
                            : 'إلغاء وتوليد كود جديد',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'طلبات الانضمام المعلقة (${data.pendingLinks.length})',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (data.pendingLinks.isEmpty)
                const Text(
                  'لا توجد طلبات انضمام حالياً.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                for (final req in data.pendingLinks)
                  Card(
                    child: ListTile(
                      title: Text(req.studentDisplayName ?? 'طالب'),
                      subtitle: const Text('طلب انضمام قيد الانتظار'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: _busy ? null : () => _rejectRequest(req),
                            child: const Text('رفض'),
                          ),
                          ElevatedButton(
                            onPressed: _busy ? null : () => _approveRequest(req),
                            child: const Text('قبول'),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 18),
              Text(
                'الطلاب المرتبطون (${data.activeLinks.length})',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (data.activeLinks.isEmpty)
                const Text(
                  'لا يوجد طلاب مرتبطون أونلاين بعد.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                for (final link in data.activeLinks)
                  Card(
                    child: ListTile(
                      onTap: () async {
                        final local = await ref
                            .read(studentDaoProvider)
                            .findByCloudStudentId(link.studentId);
                        if (!context.mounted) return;
                        if (local != null) {
                          context.push('/students/${local.id}');
                        } else {
                          AppSnackbar.error(
                            context,
                            'لا يوجد ملف محلي مرتبط بهذا الطالب حالياً.',
                          );
                        }
                      },
                      title: Text(link.studentDisplayName ?? 'طالب'),
                      subtitle: Text(
                        'ارتباط نشط • محفوظ: ${link.memorizedJuzCount} جزء',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: Key('edit_juz_${link.studentId}'),
                            tooltip: 'تعديل الأجزاء المحفوظة',
                            onPressed:
                                _busy ? null : () => _editMemorizedJuz(link),
                            icon: const Icon(
                              Icons.menu_book_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          TextButton(
                            onPressed:
                                _busy ? null : () => _terminateLink(link),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                            ),
                            child: const Text('إنهاء'),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
