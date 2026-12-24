import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../online_providers.dart';
import '../../leaderboard/providers/leaderboard_provider.dart';
import '../../relationships/providers/relationship_provider.dart';
import '../providers/badges_provider.dart';

/// Shared teacher dialog to manually edit a linked student's cloud
/// `memorized_juz_count` (`0..30`). Reused in the unified `/students` hub and
/// in `StudentDetailsScreen`.
Future<int?> showEditMemorizedJuzDialog(
  BuildContext context,
  WidgetRef ref, {
  required String studentId,
  required String studentName,
  required int initialJuzCount,
}) async {
  var selected = initialJuzCount.clamp(0, 30);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: Text(
          'الأجزاء المحفوظة — $studentName',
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
  if (confirmed != true || !context.mounted) return null;

  try {
    final saved = await ref
        .read(leaderboardRepositoryProvider)
        .setStudentMemorizedJuz(
          studentId: studentId,
          juzCount: selected,
        );
    ref.invalidate(teacherRelationshipsProvider);
    ref.invalidate(teacherLeaderboardProvider);
    ref.invalidate(studentProfileSummaryProvider(studentId));
    ref.invalidate(studentProfileSummaryProvider(null));
    if (context.mounted) {
      AppSnackbar.success(
        context,
        'تم تحديث عدد الأجزاء المحفوظة إلى $saved جزء.',
      );
    }
    return saved;
  } catch (e) {
    if (context.mounted) AppSnackbar.error(context, e);
    return null;
  }
}
