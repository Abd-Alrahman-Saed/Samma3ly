import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/widgets/confirm_dialog.dart';

/// Explicit "Save copy to device" with Arabic privacy notice (`FR-061`, `AC-031`).
Future<bool> saveAudioCopyToDevice(
  BuildContext context, {
  required String localFilePath,
  required String labelAr,
}) async {
  final file = File(localFilePath);
  if (!await file.exists()) return false;
  if (!context.mounted) return false;

  final confirmed = await showConfirmDialog(
    context,
    title: 'حفظ نسخة من التسجيل الصوتي',
    message:
        'سيتم تصدير نسخة من التسجيل الصوتي خارج التطبيق. يرجى مراعاة خصوصية الطالب وعدم مشاركة التسجيل مع غير المخولين.',
    confirmLabel: 'حفظ / مشاركة النسخة',
    cancelLabel: 'إلغاء',
  );
  if (!confirmed) return false;

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(localFilePath, mimeType: 'audio/mp4')],
      subject: labelAr,
    ),
  );
  return true;
}
