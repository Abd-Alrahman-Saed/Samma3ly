import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_assignment.dart';
import '../../../../online_providers.dart';
import '../../dashboard/providers/swr_helpers.dart';
import '../../portion_picker/quran_portion_picker.dart';
import '../../relationships/providers/relationship_provider.dart';

class TeacherAssignmentsNotifier
    extends AutoDisposeAsyncNotifier<List<RecitationAssignment>> {
  @override
  Future<List<RecitationAssignment>> build() async {
    ref.watch(onlineRoleSwitchEpochProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null || !profile.isTeacher) return const [];

    var active = true;
    ref.onDispose(() => active = false);

    final cache = ref.read(homeSnapshotCacheProvider);
    final repo = ref.read(assignmentRepositoryProvider);
    return loadWithSwr<List<RecitationAssignment>>(
      readCache: () => cache.loadTeacherAssignments(profile.id),
      fetchFresh: repo.listTeacherAssignments,
      saveCache: (items) => cache.saveTeacherAssignments(profile.id, items),
      onFresh: (items) => state = AsyncValue.data(items),
      onError: (e, st) => state = AsyncValue.error(e, st),
      isActive: () => active,
    );
  }
}

final teacherAssignmentsProvider = AsyncNotifierProvider.autoDispose<
    TeacherAssignmentsNotifier, List<RecitationAssignment>>(
  TeacherAssignmentsNotifier.new,
);

class TeacherAssignmentsScreen extends ConsumerWidget {
  const TeacherAssignmentsScreen({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    RecitationAssignment? existing,
  }) async {
    final relState = await ref.read(teacherRelationshipsProvider.future);
    if (!context.mounted) return;
    if (relState.activeLinks.isEmpty && existing == null) {
      AppSnackbar.error(
        context,
        'لا يوجد طلاب مرتبطون أونلاين بعد. أضف طالباً أولاً.',
      );
      return;
    }

    String selectedStudentId =
        existing?.studentId ?? relState.activeLinks.first.studentId;
    QuranPortion? pickedPortion = existing?.portion;
    final instructionsCtrl = TextEditingController(
      text: existing?.instructions ?? '',
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          builder: (_, scrollCtrl) => SingleChildScrollView(
            controller: scrollCtrl,
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'إنشاء مهمة تسميع جديدة' : 'تعديل مهمة التسميع',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (existing == null)
                  DropdownButtonFormField<String>(
                    initialValue: selectedStudentId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'الطالب'),
                    items: [
                      for (final l in relState.activeLinks)
                        DropdownMenuItem(
                          value: l.studentId,
                          child: Text(
                            l.studentDisplayName ?? 'طالب',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheet(() => selectedStudentId = v);
                    },
                  ),
                const SizedBox(height: 12),
                QuranPortionPicker(
                  initialPortion: existing?.portion,
                  onChanged: (p) => pickedPortion = p,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructionsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'توجيهات المعلم (اختياري)',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('حفظ المهمة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved != true || !context.mounted) {
      instructionsCtrl.dispose();
      return;
    }
    if (pickedPortion == null) {
      instructionsCtrl.dispose();
      AppSnackbar.error(context, 'يرجى تحديد نطاق قرآني صحيح.');
      return;
    }

    try {
      await ref.read(assignmentRepositoryProvider).upsertAssignment(
            assignmentId: existing?.id,
            studentId: selectedStudentId,
            portion: pickedPortion!,
            instructions: instructionsCtrl.text.trim(),
          );
      ref.invalidate(teacherAssignmentsProvider);
      if (context.mounted) {
        AppSnackbar.success(context, 'تم حفظ المهمة بنجاح.');
      }
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, e);
    } finally {
      instructionsCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(teacherAssignmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('مهام التسميع الأونلاين')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('مهمة جديدة'),
      ),
      body: assignmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('لا توجد مهام مسندة بعد.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(teacherAssignmentsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final item = items[i];
                return Card(
                  child: ListTile(
                    title: Text(
                      '${item.studentDisplayName ?? "طالب"} — ${item.portion.portionLabelAr}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${item.portion.recitationType.arabicLabel} • ${item.status.arabicLabel}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.canTeacherEdit)
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () =>
                                _openEditor(context, ref, existing: item),
                          ),
                        if (item.canTeacherCancel)
                          IconButton(
                            icon: const Icon(
                              Icons.cancel_outlined,
                              color: AppColors.error,
                            ),
                            onPressed: () async {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'إلغاء المهمة',
                                message: 'هل تريد إلغاء مهمة التسميع هذه؟',
                                confirmLabel: 'إلغاء المهمة',
                                destructive: true,
                              );
                              if (!ok || !context.mounted) return;
                              try {
                                await ref
                                    .read(assignmentRepositoryProvider)
                                    .cancelAssignment(item.id);
                                ref.invalidate(teacherAssignmentsProvider);
                              } catch (e) {
                                if (context.mounted) {
                                  AppSnackbar.error(context, e);
                                }
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
