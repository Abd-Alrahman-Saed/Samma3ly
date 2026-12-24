import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran_mobile/core/errors/app_error.dart';
import 'package:quran_mobile/data/audio/device_storage_checker.dart';
import 'package:quran_mobile/data/audio/record_audio_recorder_gateway.dart';
import 'package:quran_mobile/domain/repositories/online/audio_recorder_gateway.dart';

class FakeStorageSpaceProvider implements StorageSpaceProvider {
  FakeStorageSpaceProvider(this.availableBytes);
  final int availableBytes;

  @override
  Future<int> getAvailableBytes() async => availableBytes;
}

class FakeRecorderBackend implements RecorderBackend {
  FakeRecorderBackend({
    this.permissionGranted = true,
    this.bytesToWrite = 4096,
  });

  final bool permissionGranted;
  final int bytesToWrite;
  final _interruptions = StreamController<void>.broadcast();
  String? activePath;
  bool paused = false;

  void triggerInterruption() => _interruptions.add(null);

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<bool> isPermissionPermanentlyDenied() async => !permissionGranted;

  @override
  Stream<void> watchInterruptions() => _interruptions.stream;

  @override
  Future<void> start({
    required String path,
    required int bitRate,
    required int sampleRate,
  }) async {
    activePath = path;
    paused = false;
  }

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<String?> stop() async {
    final path = activePath;
    if (path != null && bytesToWrite > 0) {
      await File(path).writeAsBytes(List<int>.filled(bytesToWrite, 0x41));
    }
    return path;
  }

  @override
  Future<void> cancel() async => activePath = null;

  @override
  Future<double> getNormalizedAmplitude() async => 0.5;

  @override
  Future<void> dispose() async {
    await _interruptions.close();
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('samma3ly_rec_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('TS-019: blocks recording when disk headroom < 20 MB', () async {
    final gw = RecordAudioRecorderGateway(
      backend: FakeRecorderBackend(),
      storageChecker: DeviceStorageChecker(
        provider: FakeStorageSpaceProvider(5 * 1024 * 1024),
      ),
    );
    addTearDown(gw.dispose);

    await expectLater(
      gw.start(targetPath: p.join(tempDir.path, 'rec.m4a')),
      throwsA(isA<AudioError>()),
    );
  });

  test('TS-019: blocks recording when mic permission is denied', () async {
    final gw = RecordAudioRecorderGateway(
      backend: FakeRecorderBackend(permissionGranted: false),
      storageChecker: DeviceStorageChecker(
        provider: FakeStorageSpaceProvider(100 * 1024 * 1024),
      ),
    );
    addTearDown(gw.dispose);

    await expectLater(
      gw.start(targetPath: p.join(tempDir.path, 'rec.m4a')),
      throwsA(isA<AudioError>()),
    );
  });

  test('TS-019: rejects <2s recording and cleans temp file', () async {
    final gw = RecordAudioRecorderGateway(
      backend: FakeRecorderBackend(),
      storageChecker: DeviceStorageChecker(
        provider: FakeStorageSpaceProvider(100 * 1024 * 1024),
      ),
      tickInterval: const Duration(milliseconds: 20),
      minDurationSec: 2,
    );
    addTearDown(gw.dispose);

    final target = p.join(tempDir.path, 'short.m4a');
    await gw.start(targetPath: target);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await expectLater(gw.stop(), throwsA(isA<AudioError>()));
    expect(await File(target).exists(), isFalse);
  });

  test('TS-019: rejects >10 MB recording', () async {
    final gw = RecordAudioRecorderGateway(
      backend: FakeRecorderBackend(bytesToWrite: 1024),
      storageChecker: DeviceStorageChecker(
        provider: FakeStorageSpaceProvider(100 * 1024 * 1024),
      ),
      tickInterval: const Duration(milliseconds: 10),
      minDurationSec: 0,
      maxSizeBytes: 512,
    );
    addTearDown(gw.dispose);

    final target = p.join(tempDir.path, 'big.m4a');
    await gw.start(targetPath: target);
    await Future<void>.delayed(const Duration(milliseconds: 30));

    await expectLater(gw.stop(), throwsA(isA<AudioError>()));
    expect(await File(target).exists(), isFalse);
  });

  test('TS-019: emits warning, pauses on interruption, and auto-stops & finalizes .m4a at maxDuration', () async {
    final backend = FakeRecorderBackend(bytesToWrite: 2048);
    final gw = RecordAudioRecorderGateway(
      backend: backend,
      storageChecker: DeviceStorageChecker(
        provider: FakeStorageSpaceProvider(100 * 1024 * 1024),
      ),
      tickInterval: const Duration(milliseconds: 10),
      warningDuration: const Duration(milliseconds: 30),
      maxDuration: const Duration(milliseconds: 60),
      minDurationSec: 0,
    );
    addTearDown(gw.dispose);

    final warnings = <bool>[];
    final autoStopped = <RecordingResult>[];
    gw.watchDurationWarning().listen(warnings.add);
    gw.watchAutoStopped().listen(autoStopped.add);

    final target = p.join(tempDir.path, 'valid.m4a');
    await gw.start(targetPath: target);
    await Future<void>.delayed(const Duration(milliseconds: 25));

    // Simulate OS interruption (incoming phone call) -> must pause safely.
    backend.triggerInterruption();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(backend.paused, isTrue);

    // Resume and let it hit maxDuration -> must auto-stop and finalize .m4a!
    await gw.resume();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(warnings, contains(true));
    expect(autoStopped, hasLength(1));
    expect(autoStopped.first.filePath, target);
    expect(autoStopped.first.sizeBytes, 2048);
    expect(await File(target).exists(), isTrue);
  });
}
