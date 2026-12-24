import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../domain/entities/online/smart_notification_preferences.dart';
import '../../../../online_providers.dart';
import '../providers/smart_notification_preferences_provider.dart';

/// Role-aware RTL Egyptian Arabic screen for configuring Samma3ly's
/// Smart Notifications & Reminder System (Students + Teachers).
class SmartNotificationSettingsScreen extends ConsumerStatefulWidget {
  const SmartNotificationSettingsScreen({super.key});

  @override
  ConsumerState<SmartNotificationSettingsScreen> createState() =>
      _SmartNotificationSettingsScreenState();
}

class _SmartNotificationSettingsScreenState
    extends ConsumerState<SmartNotificationSettingsScreen> {
  static const List<({int dow, String shortAr})> _weekdays = [
    (dow: 6, shortAr: 'السبت'),
    (dow: 0, shortAr: 'الأحد'),
    (dow: 1, shortAr: 'الإثنين'),
    (dow: 2, shortAr: 'الثلاثاء'),
    (dow: 3, shortAr: 'الأربعاء'),
    (dow: 4, shortAr: 'الخميس'),
    (dow: 5, shortAr: 'الجمعة'),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(smartNotificationPreferencesProvider.notifier).load(),
    );
  }

  Future<void> _save(SmartNotificationPreferences updated) async {
    final ok = await ref
        .read(smartNotificationPreferencesProvider.notifier)
        .save(updated);
    if (!mounted) return;
    if (ok) {
      AppSnackbar.success(context, 'تمام! تم حفظ إعدادات الإشعارات بنجاح.');
    } else {
      final err = ref.read(smartNotificationPreferencesProvider).error;
      final msg = err is AppError
          ? err.message
          : 'تعذر حفظ الإعدادات حالياً. تحقق من الاتصال وحاول تاني.';
      AppSnackbar.error(context, msg);
    }
  }

  Future<void> _pickTime({
    required String currentHHmm,
    required ValueChanged<String> onPicked,
  }) async {
    final initial = SmartNotificationPreferences.parseTimeOfDay(currentHHmm);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null && mounted) {
      onPicked(SmartNotificationPreferences.formatTimeOfDay(picked));
    }
  }

  Future<void> _pickTimezone(SmartNotificationPreferences prefs) async {
    final detected = SmartNotificationPreferences.detectLocalIanaTimezone();
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(Icons.public_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'اختار منطقتك الزمنية',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.my_location_rounded, color: AppColors.primary),
                title: const Text(
                  'اكتشاف تلقائي حسب جهازك',
                  style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  detected,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12),
                ),
                onTap: () => Navigator.pop(ctx, detected),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: kSupportedTimezones.length,
                  itemBuilder: (_, i) {
                    final z = kSupportedTimezones[i];
                    final isCurrent = z.iana == prefs.timezone;
                    return ListTile(
                      title: Text(
                        z.labelAr,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        z.iana,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                      trailing: isCurrent
                          ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                          : null,
                      onTap: () => Navigator.pop(ctx, z.iana),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && selected != prefs.timezone && mounted) {
      await _save(prefs.copyWith(timezone: selected));
    }
  }

  String _timezoneLabel(String iana) {
    for (final z in kSupportedTimezones) {
      if (z.iana == iana) return z.labelAr;
    }
    return iana;
  }

  String _formatTimeAr(BuildContext context, String hhmm) {
    final tod = SmartNotificationPreferences.parseTimeOfDay(hhmm);
    return tod.format(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(smartNotificationPreferencesProvider);
    final profile = ref.watch(onlineProfileProvider);
    final prefs = state.preferences;

    final showStudent = profile == null ? true : profile.isStudent;
    final showTeacher = profile == null ? false : profile.isTeacher;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('إعدادات الإشعارات الذكية'),
        actions: [
          if (state.saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: state.loading && !state.loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (state.error != null && !state.loaded)
                  _ErrorBanner(
                    message: state.error is AppError
                        ? (state.error as AppError).message
                        : 'تعذر تحميل إعداداتك حالياً.',
                    onRetry: () => ref
                        .read(smartNotificationPreferencesProvider.notifier)
                        .load(),
                  ),
                // Timezone card
                const _SectionHeader(
                  icon: Icons.schedule_rounded,
                  title: 'المنطقة الزمنية',
                  subtitle: 'بنبعتلك التذكيرات في مواعيدها بالظبط حسب توقيت بلدك',
                ),
                const SizedBox(height: 8),
                _CardShell(
                  child: ListTile(
                    key: const Key('smart_notif_timezone_tile'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: const _IconBadge(
                      icon: Icons.public_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'التوقيت المحلي',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${_timezoneLabel(prefs.timezone)} (${prefs.timezone})',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textMuted,
                    ),
                    onTap: state.saving ? null : () => _pickTimezone(prefs),
                  ),
                ),

                // Student section
                if (showStudent) ...[
                  const SizedBox(height: 22),
                  const _SectionHeader(
                    icon: Icons.auto_awesome_rounded,
                    title: 'تذكيرات الطالب',
                    subtitle: 'تذكيرات ودودة تحافظ بيها على وردك والستريك بتاعك',
                  ),
                  const SizedBox(height: 8),
                  _CardShell(
                    child: Column(
                      children: [
                        _ToggleWithTimeRow(
                          switchKey: const Key('student_mem_switch'),
                          timeKey: const Key('student_mem_time_btn'),
                          icon: Icons.menu_book_rounded,
                          iconColor: AppColors.primary,
                          title: 'تذكير ورد الحفظ',
                          subtitle: 'رسالة تشجيعية لو لسه مسمّعتش حفظ جديد النهارده',
                          enabled: prefs.studentMemorizationEnabled,
                          timeLabel: _formatTimeAr(context, prefs.studentMemorizationTime),
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(studentMemorizationEnabled: v),
                          ),
                          onPickTime: () => _pickTime(
                            currentHHmm: prefs.studentMemorizationTime,
                            onPicked: (t) => _save(
                              prefs.copyWith(studentMemorizationTime: t),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _ToggleWithTimeRow(
                          switchKey: const Key('student_rev_switch'),
                          timeKey: const Key('student_rev_time_btn'),
                          icon: Icons.auto_stories_rounded,
                          iconColor: const Color(0xFF0F766E),
                          title: 'تذكير المراجعة',
                          subtitle: 'عشان اللي حفظته يفضل ثابت وميتنسيش',
                          enabled: prefs.studentRevisionEnabled,
                          timeLabel: _formatTimeAr(context, prefs.studentRevisionTime),
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(studentRevisionEnabled: v),
                          ),
                          onPickTime: () => _pickTime(
                            currentHHmm: prefs.studentRevisionTime,
                            onPicked: (t) => _save(
                              prefs.copyWith(studentRevisionTime: t),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _ToggleWithTimeRow(
                          switchKey: const Key('student_streak_switch'),
                          timeKey: const Key('student_streak_time_btn'),
                          icon: Icons.local_fire_department_rounded,
                          iconColor: const Color(0xFFEA580C),
                          title: 'تنبيه حماية الستريك',
                          subtitle: 'بيتبعت بس لو الستريك بتاعك فعلاً في خطر ولسه مسمّعتش النهارده',
                          enabled: prefs.studentStreakWarningEnabled,
                          timeLabel: _formatTimeAr(context, prefs.studentStreakWarningTime),
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(studentStreakWarningEnabled: v),
                          ),
                          onPickTime: () => _pickTime(
                            currentHHmm: prefs.studentStreakWarningTime,
                            onPicked: (t) => _save(
                              prefs.copyWith(studentStreakWarningTime: t),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _SimpleToggleRow(
                          switchKey: const Key('student_ach_switch'),
                          icon: Icons.emoji_events_rounded,
                          iconColor: const Color(0xFFB45309),
                          title: 'إشعارات الإنجازات والشارات',
                          subtitle: 'نحتفل معاك أول ما تفتح شارة جديدة أو معلمك يكرّمك',
                          enabled: prefs.studentAchievementEnabled,
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(studentAchievementEnabled: v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Teacher section
                if (showTeacher) ...[
                  const SizedBox(height: 22),
                  const _SectionHeader(
                    icon: Icons.school_rounded,
                    title: 'تذكيرات المعلم',
                    subtitle: 'تذكيرات ذكية بتتبعت بس لما يكون عندك تسميعات مستنية تقييم فعلاً',
                  ),
                  const SizedBox(height: 8),
                  _CardShell(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ToggleWithTimeRow(
                          switchKey: const Key('teacher_eval_switch'),
                          timeKey: const Key('teacher_eval_time_btn'),
                          icon: Icons.fact_check_outlined,
                          iconColor: const Color(0xFF1D4ED8),
                          title: 'تذكير التقييم والمتابعة',
                          subtitle: 'تذكير لطيف بمراجعة تسميعات طلابك في الوقت اللي يناسبك',
                          enabled: prefs.teacherEvaluationEnabled,
                          timeLabel: _formatTimeAr(context, prefs.teacherEvaluationTime),
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(teacherEvaluationEnabled: v),
                          ),
                          onPickTime: () => _pickTime(
                            currentHHmm: prefs.teacherEvaluationTime,
                            onPicked: (t) => _save(
                              prefs.copyWith(teacherEvaluationTime: t),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'أيام التذكير',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final day in _weekdays)
                                    FilterChip(
                                      key: Key('teacher_day_chip_${day.dow}'),
                                      label: Text(
                                        day.shortAr,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: prefs.teacherReminderDays.contains(day.dow)
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      selected: prefs.teacherReminderDays.contains(day.dow),
                                      selectedColor: AppColors.primary,
                                      checkmarkColor: Colors.white,
                                      backgroundColor: AppColors.appBackground,
                                      onSelected: state.saving
                                          ? null
                                          : (selected) {
                                              final next = List<int>.from(
                                                prefs.teacherReminderDays,
                                              );
                                              if (selected) {
                                                if (!next.contains(day.dow)) {
                                                  next.add(day.dow);
                                                }
                                              } else {
                                                next.remove(day.dow);
                                              }
                                              next.sort();
                                              _save(
                                                prefs.copyWith(
                                                  teacherReminderDays: next,
                                                ),
                                              );
                                            },
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        _SimpleToggleRow(
                          switchKey: const Key('teacher_pending_switch'),
                          icon: Icons.pending_actions_rounded,
                          iconColor: const Color(0xFFD97706),
                          title: 'تنبيهات التسميعات المعلقة',
                          subtitle: 'يعرفك العدد الحقيقي للطلاب والتسميعات اللي مستنية تقييمك',
                          enabled: prefs.teacherPendingEnabled,
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(teacherPendingEnabled: v),
                          ),
                        ),
                        const Divider(height: 1),
                        _SimpleToggleRow(
                          switchKey: const Key('teacher_ach_switch'),
                          icon: Icons.workspace_premium_rounded,
                          iconColor: const Color(0xFF15803D),
                          title: 'إشعارات إنجاز التقييمات',
                          subtitle: 'رسالة تقدير حلوة لما تخلص كل التسميعات المعلقة عندك',
                          enabled: prefs.teacherAchievementEnabled,
                          busy: state.saving,
                          onToggle: (v) => _save(
                            prefs.copyWith(teacherAchievementEnabled: v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

class _ToggleWithTimeRow extends StatelessWidget {
  const _ToggleWithTimeRow({
    required this.switchKey,
    required this.timeKey,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.timeLabel,
    required this.busy,
    required this.onToggle,
    required this.onPickTime,
  });

  final Key switchKey;
  final Key timeKey;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool enabled;
  final String timeLabel;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _IconBadge(icon: icon, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: switchKey,
                value: enabled,
                activeThumbColor: AppColors.primary,
                onChanged: busy ? null : onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 50),
                child: OutlinedButton.icon(
                  key: timeKey,
                  onPressed: busy ? null : onPickTime,
                  icon: const Icon(Icons.access_time_rounded, size: 16),
                  label: Text(
                    'الموعد: $timeLabel',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SimpleToggleRow extends StatelessWidget {
  const _SimpleToggleRow({
    required this.switchKey,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.busy,
    required this.onToggle,
  });

  final Key switchKey;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool enabled;
  final bool busy;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          _IconBadge(icon: icon, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: switchKey,
            value: enabled,
            activeThumbColor: AppColors.primary,
            onChanged: busy ? null : onToggle,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
