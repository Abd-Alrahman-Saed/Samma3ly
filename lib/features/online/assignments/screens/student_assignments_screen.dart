import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/entities/online/recitation_assignment.dart';
import '../../../../domain/entities/online/recitation_draft.dart';
import '../../../../online_providers.dart';
import '../../dashboard/providers/swr_helpers.dart';

class StudentRecordArgs {
  const StudentRecordArgs({
    this.portion,
    this.assignmentId,
    this.parentSubmissionId,
    this.draft,
  });

  final QuranPortion? portion;
  final String? assignmentId;
  final String? parentSubmissionId;
  final RecitationDraft? draft;
}

class StudentAssignmentsNotifier
    extends AutoDisposeAsyncNotifier<List<RecitationAssignment>> {
  @override
  Future<List<RecitationAssignment>> build() async {
    ref.watch(onlineRoleSwitchEpochProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null || !profile.isStudent) return const [];

    var active = true;
    ref.onDispose(() => active = false);

    final cache = ref.read(homeSnapshotCacheProvider);
    final repo = ref.read(assignmentRepositoryProvider);
    return loadWithSwr<List<RecitationAssignment>>(
      readCache: () => cache.loadStudentAssignments(profile.id),
      fetchFresh: repo.listStudentAssignments,
      saveCache: (items) => cache.saveStudentAssignments(profile.id, items),
      onFresh: (items) => state = AsyncValue.data(items),
      onError: (e, st) => state = AsyncValue.error(e, st),
      isActive: () => active,
    );
  }
}

final studentAssignmentsProvider = AsyncNotifierProvider.autoDispose<
    StudentAssignmentsNotifier, List<RecitationAssignment>>(
  StudentAssignmentsNotifier.new,
);

class StudentAssignmentsScreen extends ConsumerWidget {
  const StudentAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(studentAssignmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('المهام المطلوبة')),
      body: assignmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('لا توجد مهام تسميع مطلوبة حالياً.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(studentAssignmentsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final item = items[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.portion.portionLabelAr,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Chip(label: Text(item.status.arabicLabel)),
                          ],
                        ),
                        Text(
                          item.portion.recitationType.arabicLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (item.instructions != null &&
                            item.instructions!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(item.instructions!),
                        ],
                        if (item.canStudentSubmit) ...[
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: () => context.push(
                              '/student/record',
                              extra: StudentRecordArgs(
                                portion: item.portion,
                                assignmentId: item.id,
                              ),
                            ),
                            child: const Text('ابدأ التسميع'),
                          ),
                        ],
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
