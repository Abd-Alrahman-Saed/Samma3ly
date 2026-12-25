import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';
import '../../../../online_providers.dart';
import '../../badges/widgets/award_badge_bottom_sheet.dart';
import '../../badges/widgets/edit_memorized_juz_dialog.dart';
import '../providers/relationship_provider.dart';

/// Unified online-only Teacher Students hub body shared by both the main
/// `/students` tab ([StudentListScreen]) and the backward-safe
/// `/online/teacher/students` route ([TeacherOnlineStudentsScreen]).
class OnlineStudentsHubBody extends ConsumerStatefulWidget {
  const OnlineStudentsHubBody({
    super.key,
    this.showHeaderTitle = false,
  });

  final bool showHeaderTitle;

  @override
  ConsumerState<OnlineStudentsHubBody> createState() =>
      _OnlineStudentsHubBodyState();
}

class _OnlineStudentsHubBodyState extends ConsumerState<OnlineStudentsHubBody> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _busy = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _generateCode() async {
    setState(() => _busy = true);
    try {
      await ref.read(relationshipRepositoryProvider).generateInviteCode();
      ref.invalidate(teacherRelationshipsProvider);
      if (mounted) {
        AppSnackbar.success(
          context,
          'تم توليد كود دعوة جديد وإلغاء الكود السابق.',
        );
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

    // Fast path: returning student or online-only teacher with no unlinked
    // legacy local students -> approve and bind directly without extra modal friction.
    if (returning != null || unlinked.isEmpty) {
      setState(() => _busy = true);
      try {
        await approvalSvc.approveAndBindLocalStudent(
          link: link,
          existingLocalStudentId: returning?.id,
          createNew: returning == null,
          newLocalStudentName: returning == null
              ? ((link.studentDisplayName ?? '').trim().isNotEmpty
                  ? link.studentDisplayName!.trim()
                  : 'طالب أونلاين')
              : null,
        );
        ref.invalidate(teacherRelationshipsProvider);
        if (mounted) {
          AppSnackbar.success(context, 'تم قبول انضمام الطالب بنجاح.');
        }
      } catch (e) {
        if (mounted) AppSnackbar.error(context, e);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    // Legacy migration grace path: teacher has unlinked local students and may
    // choose to bind to one or create a fresh local mirror.
    int? selectedLocalId;
    bool createNew = true;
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
                'قبول الطالب وربطه بسجل محلي',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                value: createNew,
                onChanged: (v) => setSheet(() => createNew = v),
                title: const Text('إنشاء سجل طالب محلي جديد'),
              ),
              if (!createNew)
                DropdownButtonFormField<int>(
                  initialValue: selectedLocalId,
                  decoration: const InputDecoration(
                    labelText: 'اختر الطالب المحلي السابق',
                  ),
                  items: [
                    for (final s in unlinked)
                      DropdownMenuItem(value: s.id, child: Text(s.fullName)),
                  ],
                  onChanged: (v) => setSheet(() => selectedLocalId = v),
                )
              else
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setSheet(() {}),
                  decoration: const InputDecoration(
                    labelText: 'اسم الطالب',
                  ),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: ((createNew && nameCtrl.text.trim().isNotEmpty) ||
                        (!createNew && selectedLocalId != null))
                    ? () => Navigator.pop(ctx, true)
                    : null,
                child: const Text('تأكيد القبول'),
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
        AppSnackbar.success(context, 'تم قبول انضمام الطالب بنجاح.');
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
    setState(() => _busy = true);
    try {
      await showEditMemorizedJuzDialog(
        context,
        ref,
        studentId: link.studentId,
        studentName: link.studentDisplayName ?? 'طالب',
        initialJuzCount: link.memorizedJuzCount,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _awardBadge(TeacherStudentLink link) async {
    await AwardBadgeBottomSheet.show(
      context,
      studentId: link.studentId,
      studentName: link.studentDisplayName ?? 'طالب',
    );
  }

  Future<void> _openStudentProfile(TeacherStudentLink link) async {
    try {
      final local = await ref
          .read(relationshipApprovalServiceProvider)
          .ensureLocalStudentForLink(link);
      if (!mounted) return;
      context.push('/students/${local.id}');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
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

    return stateAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorBanner(
        message: e.toString(),
        onRetry: () => ref.invalidate(teacherRelationshipsProvider),
      ),
      data: (data) {
        final trimmed = _query.trim().toLowerCase();
        final filteredActive = trimmed.isEmpty
            ? data.activeLinks
            : data.activeLinks
                .where(
                  (l) => (l.studentDisplayName ?? '')
                      .toLowerCase()
                      .contains(trimmed),
                )
                .toList();

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(teacherRelationshipsProvider);
            try {
              await ref.read(teacherRelationshipsProvider.future);
            } catch (_) {}
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              if (widget.showHeaderTitle) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'الطلاب',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F3EE),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${data.activeLinks.length} طالب نشط',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Compact Invite Code Card (Share/Copy primary; Regenerate safely in overflow menu)
              Container(
                key: const Key('teacher_invite_code_card'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'كود دعوة الحلقة',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (data.activeInviteCode != null)
                                SelectableText(
                                  data.activeInviteCode!.code,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2.5,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (data.activeInviteCode != null)
                          PopupMenuButton<String>(
                            tooltip: 'خيارات الكود',
                            enabled: !_busy,
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: AppColors.textSecondary,
                            ),
                            onSelected: (value) {
                              if (value == 'regenerate') _generateCode();
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'regenerate',
                                child: Row(
                                  children: [
                                    Icon(Icons.refresh_rounded, size: 18, color: AppColors.error),
                                    SizedBox(width: 8),
                                    Text(
                                      'إلغاء وتوليد كود جديد',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 13,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (data.activeInviteCode != null)
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      'كود الانضمام لحلقة التسميع في تطبيق سمَّعلي: ${data.activeInviteCode!.code}',
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 11),
                              ),
                              icon: const Icon(Icons.share_rounded, size: 17),
                              label: const Text('مشاركة الكود'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text: data.activeInviteCode!.code,
                                  ),
                                );
                                AppSnackbar.success(
                                  context,
                                  'تم نسخ كود الدعوة',
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primarySoft,
                                foregroundColor: AppColors.primary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 11),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: const Text('نسخ'),
                            ),
                          ),
                        ],
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: _busy ? null : _generateCode,
                        icon: const Icon(Icons.add_link_rounded, size: 18),
                        label: const Text('توليد كود دعوة'),
                      ),
                  ],
                ),
              ),
              if (data.pendingLinks.isNotEmpty) ...[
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
                for (final req in data.pendingLinks)
                  Card(
                    child: ListTile(
                      title: Text(req.studentDisplayName ?? 'طالب'),
                      subtitle: const Text('طلب انضمام قيد الانتظار'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed:
                                _busy ? null : () => _rejectRequest(req),
                            child: const Text('رفض'),
                          ),
                          ElevatedButton(
                            onPressed:
                                _busy ? null : () => _approveRequest(req),
                            child: const Text('قبول'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              Text(
                'الطلاب المرتبطون (${data.activeLinks.length})',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (data.activeLinks.isNotEmpty) ...[
                const SizedBox(height: 10),
                TextField(
                  key: const Key('online_students_search_field'),
                  controller: _searchController,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'بحث عن طالب...',
                    hintStyle: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(14),
                      child: AppIcon(
                        AppIcons.search,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const AppIcon(
                              AppIcons.close,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            tooltip: 'مسح البحث',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.inputBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.inputBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 2),
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
              const SizedBox(height: 10),
              if (data.activeLinks.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.group_add_outlined,
                        size: 38,
                        color: AppColors.primary,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'لا يوجد طلاب مرتبطون بعد',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'شارك كود الدعوة أعلاه مع طلابك للانضمام إلى حلقتك.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else if (filteredActive.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'لا يوجد طالب يطابق البحث.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                for (final link in filteredActive)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openStudentProfile(link),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 21,
                                  backgroundColor: AppColors.primary,
                                  child: Text(
                                    (link.studentDisplayName ?? 'ط').isNotEmpty
                                        ? (link.studentDisplayName ?? 'ط')[0]
                                        : 'ط',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        link.studentDisplayName ?? 'طالب',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'محفوظ: ${link.memorizedJuzCount} جزء من 30',
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'خيارات الطالب',
                                  enabled: !_busy,
                                  icon: const Icon(
                                    Icons.more_vert_rounded,
                                    size: 20,
                                    color: AppColors.textSecondary,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'unlink') {
                                      _terminateLink(link);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'unlink',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.link_off_rounded,
                                            size: 18,
                                            color: AppColors.error,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'إنهاء الارتباط',
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 13,
                                              color: AppColors.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: (link.memorizedJuzCount.clamp(0, 30)) / 30,
                                minHeight: 5,
                                backgroundColor: AppColors.dividerLight,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: Key('award_badge_${link.studentId}'),
                                    onPressed: _busy ? null : () => _awardBadge(link),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.accentText,
                                      backgroundColor: AppColors.accentSoft,
                                      side: const BorderSide(color: AppColors.accentBorder),
                                      padding: const EdgeInsets.symmetric(vertical: 7),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(Icons.card_giftcard_rounded, size: 16),
                                    label: const Text(
                                      'منح شارة',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: Key('edit_juz_${link.studentId}'),
                                    onPressed: _busy ? null : () => _editMemorizedJuz(link),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      backgroundColor: AppColors.primarySoft,
                                      side: BorderSide(
                                        color: AppColors.primary.withValues(alpha: 0.2),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 7),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(Icons.menu_book_outlined, size: 16),
                                    label: const Text(
                                      'تعديل الأجزاء',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
