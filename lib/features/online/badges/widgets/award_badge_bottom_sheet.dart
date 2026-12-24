import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../domain/entities/online/student_badge.dart';
import '../../../../online_providers.dart';
import '../../leaderboard/providers/leaderboard_provider.dart';
import '../providers/badges_provider.dart';
import 'badge_visuals.dart';

/// Teacher-only bottom sheet for awarding a motivational badge/prize to an
/// active online student with an optional note (<= 200 chars).
class AwardBadgeBottomSheet extends ConsumerStatefulWidget {
  const AwardBadgeBottomSheet({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  final String studentId;
  final String studentName;

  static Future<bool> show(
    BuildContext context, {
    required String studentId,
    required String studentName,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AwardBadgeBottomSheet(
        studentId: studentId,
        studentName: studentName,
      ),
    );
    return result == true;
  }

  @override
  ConsumerState<AwardBadgeBottomSheet> createState() =>
      _AwardBadgeBottomSheetState();
}

class _AwardBadgeBottomSheetState extends ConsumerState<AwardBadgeBottomSheet> {
  final _noteController = TextEditingController();
  String? _selectedCode;
  bool _submitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _selectedCode;
    if (code == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      await ref.read(badgesRepositoryProvider).awardStudentBadge(
            studentId: widget.studentId,
            badgeCode: code,
            noteAr: _noteController.text.trim(),
          );
      ref.invalidate(studentProfileSummaryProvider(widget.studentId));
      ref.invalidate(teacherLeaderboardProvider);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        'تم منح الشارة للطالب ${widget.studentName} وإرسال إشعار له.',
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final defsAsync = ref.watch(teacherAwardDefinitionsProvider);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.dividerLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'منح شارة / جائزة — ${widget.studentName}',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              defsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        e is AppError
                            ? e.message
                            : 'تعذر تحميل قائمة الشارات حالياً.',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () =>
                              ref.invalidate(teacherAwardDefinitionsProvider),
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (defs) {
                  if (defs.isEmpty) {
                    return const Text('لا توجد شارات متاحة حالياً.');
                  }
                  return Column(
                    children: [
                      for (final def in defs) ...[
                        _BadgeOptionTile(
                          definition: def,
                          selected: _selectedCode == def.code,
                          onTap: _submitting
                              ? null
                              : () => setState(() => _selectedCode = def.code),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('award_badge_note_field'),
                controller: _noteController,
                maxLength: 200,
                maxLines: 2,
                enabled: !_submitting,
                decoration: const InputDecoration(
                  labelText: 'رسالة تشجيعية للطالب (اختياري)',
                  hintText: 'مثال: بارك الله فيك على إتقان أحكام التجويد اليوم!',
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                key: const Key('award_badge_submit_btn'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: (_selectedCode != null && !_submitting)
                    ? _submit
                    : null,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.card_giftcard_rounded),
                label: const Text('تأكيد منح الشارة'),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _BadgeOptionTile extends StatelessWidget {
  const _BadgeOptionTile({
    required this.definition,
    required this.selected,
    required this.onTap,
  });

  final BadgeDefinition definition;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = BadgeVisuals.resolve(
      badgeCode: definition.code,
      iconKey: definition.iconKey,
    );
    return InkWell(
      key: Key('badge_option_${definition.code}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF5F0) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            BadgeMedallion(
              badgeCode: definition.code,
              iconKey: definition.iconKey,
              size: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          definition.titleAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: style.palette.pillBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          style.tier.arabicLabel,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: style.palette.pillFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    definition.descriptionAr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
