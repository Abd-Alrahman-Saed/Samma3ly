import 'package:flutter/services.dart';
import '../../core/errors/app_error.dart';

abstract interface class StorageSpaceProvider {
  Future<int> getAvailableBytes();
}

class MethodChannelStorageSpaceProvider implements StorageSpaceProvider {
  static const _channel = MethodChannel('com.samma3ly.app/storage');

  @override
  Future<int> getAvailableBytes() async {
    try {
      final bytes = await _channel.invokeMethod<int>('getAvailableBytes');
      return bytes ?? DeviceStorageChecker.minRequiredBytes;
    } on MissingPluginException {
      // Non-Android / unit test environments without platform plugin.
      return DeviceStorageChecker.minRequiredBytes;
    } on PlatformException {
      throw const AppError.audio(
        message: 'تعذر فحص المساحة المتاحة على الجهاز. حاول مرة أخرى.',
      );
    }
  }
}

class DeviceStorageChecker {
  DeviceStorageChecker({StorageSpaceProvider? provider})
      : _provider = provider ?? MethodChannelStorageSpaceProvider();

  static const int minRequiredBytes = 20 * 1024 * 1024; // 20 MB

  final StorageSpaceProvider _provider;

  Future<void> ensureHeadroom({int requiredBytes = minRequiredBytes}) async {
    final available = await _provider.getAvailableBytes();
    if (available < requiredBytes) {
      throw const AppError.audio(
        message:
            'مساحة التخزين المتاحة على الجهاز أقل من 20 ميجابايت. يرجى تفريغ مساحة قبل التسجيل.',
      );
    }
  }
}
