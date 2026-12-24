import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/online/settings/app_update_provider.dart';
import '../services/app_update_service.dart';
import '../theme/app_colors.dart';
import 'app_snackbar.dart';

/// Opens the direct APK download URL in the system browser/downloader.
Future<void> launchAppUpdateDownload(
  BuildContext context,
  AppUpdateInfo info,
) async {
  final uri = Uri.tryParse(info.downloadUrl);
  if (uri == null) {
    AppSnackbar.error(context, 'رابط التحديث غير صالح حالياً.');
    return;
  }
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    AppSnackbar.error(context, 'تعذر فتح رابط التحميل. حاول مجدداً.');
  }
}

/// Shows release notes and direct download action for [info].
Future<void> showAppUpdateDialog(
  BuildContext context,
  WidgetRef ref,
  AppUpdateInfo info,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update_rounded, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'تحديث جديد v${info.latestVersion}',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'إصدارك الحالي: v${AppVersion.current} ← الجديد: v${info.latestVersion}',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            if (info.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                info.releaseNotes,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(appUpdateProvider.notifier).snoozeCurrent();
          },
          child: const Text('لاحقاً'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.pop(ctx);
            launchAppUpdateDownload(context, info);
          },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('تحميل التحديث'),
        ),
      ],
    ),
  );
}

/// Triggers a manual check for updates from Settings / Student Profile.
Future<void> runManualUpdateCheck(BuildContext context, WidgetRef ref) async {
  final info =
      await ref.read(appUpdateProvider.notifier).checkForUpdate(force: true);
  if (!context.mounted) return;
  if (info != null) {
    await showAppUpdateDialog(context, ref, info);
  } else {
    AppSnackbar.success(
      context,
      'أنت على أحدث إصدار من سمَّعلي (v${AppVersion.current}).',
    );
  }
}

/// Non-intrusive home banner shown on Teacher Dashboard & Student Home
/// ONLY when a newer GitHub Release is available.
class AppUpdateBanner extends ConsumerWidget {
  const AppUpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider).availableUpdate;
    if (update == null) return const SizedBox.shrink();

    return Container(
      key: const Key('app_update_banner'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تحديث جديد لسمَّعلي (v${update.latestVersion}) متاح الآن!',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Text(
                      'نزّل النسخة الجديدة عشان تستمتع بأحدث المميزات والتحسينات.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('app_update_snooze_btn'),
                tooltip: 'تذكيرني لاحقاً',
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textSecondary,
                onPressed: () =>
                    ref.read(appUpdateProvider.notifier).snoozeCurrent(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('app_update_download_btn'),
                  onPressed: () => launchAppUpdateDownload(context, update),
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: const Text('تحميل التحديث'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const Key('app_update_details_btn'),
                onPressed: () => showAppUpdateDialog(context, ref, update),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text('التفاصيل'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
