import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import '../../core/config/online_config.dart';
import '../../core/errors/app_error.dart';
import '../../domain/repositories/online/audio_recorder_gateway.dart';
import 'device_storage_checker.dart';

/// Abstraction over hardware recorder & permissions so [RecordAudioRecorderGateway]
/// can be exhaustively unit-tested without physical microphone hardware.
abstract interface class RecorderBackend {
  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<void> start({
    required String path,
    required int bitRate,
    required int sampleRate,
  });
  Future<void> pause();
  Future<void> resume();
  Future<String?> stop();
  Future<void> cancel();
  Future<double> getNormalizedAmplitude();
  Future<void> dispose();
}

class PluginRecorderBackend implements RecorderBackend {
  PluginRecorderBackend({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }

  @override
  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  @override
  Future<void> start({
    required String path,
    required int bitRate,
    required int sampleRate,
  }) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    await session.setActive(true);
    await _recorder.start(
      RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: bitRate,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
      ),
      path: path,
    );
  }

  @override
  Future<void> pause() => _recorder.pause();

  @override
  Future<void> resume() => _recorder.resume();

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<double> getNormalizedAmplitude() async {
    final amp = await _recorder.getAmplitude();
    // Map dBFS (-60..0) to 0.0..1.0.
    return ((amp.current + 60.0) / 60.0).clamp(0.0, 1.0);
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}

class RecordAudioRecorderGateway implements AudioRecorderGateway {
  RecordAudioRecorderGateway({
    RecorderBackend? backend,
    DeviceStorageChecker? storageChecker,
    this.maxDuration = const Duration(minutes: 15),
    this.warningDuration = const Duration(minutes: 14),
    this.minDurationSec = 2,
    this.maxSizeBytes = 10 * 1024 * 1024,
    this.tickInterval = const Duration(milliseconds: 250),
  })  : _backend = backend ?? PluginRecorderBackend(),
        _storageChecker = storageChecker ?? DeviceStorageChecker();

  final RecorderBackend _backend;
  final DeviceStorageChecker _storageChecker;
  final Duration maxDuration;
  final Duration warningDuration;
  final int minDurationSec;
  final int maxSizeBytes;
  final Duration tickInterval;

  final _stateController = StreamController<RecorderState>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _amplitudeController = StreamController<double>.broadcast();
  final _warningController = StreamController<bool>.broadcast();

  RecorderState _state = RecorderState.idle;
  Duration _elapsed = Duration.zero;
  bool _warningEmitted = false;
  String? _finalTargetPath;
  String? _tempPath;
  Timer? _timer;
  bool _stopping = false;

  @override
  Stream<RecorderState> watchState() => _stateController.stream;

  @override
  Stream<Duration> watchDuration() => _durationController.stream;

  @override
  Stream<double> watchAmplitude() => _amplitudeController.stream;

  @override
  Stream<bool> watchDurationWarning() => _warningController.stream;

  @override
  Future<bool> hasPermission() => _backend.hasPermission();

  @override
  Future<bool> requestPermission() => _backend.requestPermission();

  @override
  Future<void> start({required String targetPath, int? bitrateBps}) async {
    if (_state != RecorderState.idle) {
      throw const AppError.audio(message: 'يوجد تسجيل قيد العمل بالفعل.');
    }

    final granted = await _backend.hasPermission() ||
        await _backend.requestPermission();
    if (!granted) {
      throw const AppError.audio(
        message: 'يلزم منح صلاحية الميكروفون من الإعدادات للبدء في التسجيل.',
      );
    }

    await _storageChecker.ensureHeadroom();

    _finalTargetPath = targetPath;
    _tempPath = targetPath.endsWith('.m4a')
        ? '${targetPath.substring(0, targetPath.length - 4)}.tmp.m4a'
        : '$targetPath.tmp.m4a';

    final tempFile = File(_tempPath!);
    await tempFile.parent.create(recursive: true);
    if (await tempFile.exists()) {
      await tempFile.delete();
    }

    final bitRate = bitrateBps ?? OnlineConfig.audioBitrateBps;
    final sampleRate = bitRate <= 32000 ? 24000 : 44100;

    _elapsed = Duration.zero;
    _warningEmitted = false;
    await _backend.start(
      path: _tempPath!,
      bitRate: bitRate,
      sampleRate: sampleRate,
    );
    _setState(RecorderState.recording);
    _durationController.add(_elapsed);
    _warningController.add(false);
    _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(tickInterval, (_) async {
      if (_state != RecorderState.recording) return;
      _elapsed += tickInterval;
      _durationController.add(_elapsed);

      try {
        final amp = await _backend.getNormalizedAmplitude();
        _amplitudeController.add(amp);
      } catch (_) {
        // Ignore amplitude sampling errors.
      }

      if (!_warningEmitted && _elapsed >= warningDuration) {
        _warningEmitted = true;
        _warningController.add(true);
      }

      if (_elapsed >= maxDuration && !_stopping) {
        await pause();
      }
    });
  }

  /// Safe handler for OS audio interruptions or app backgrounding (`AC-013`).
  Future<void> handleInterruption() async {
    if (_state == RecorderState.recording) {
      await pause();
    }
  }

  @override
  Future<void> pause() async {
    if (_state != RecorderState.recording) return;
    _timer?.cancel();
    await _backend.pause();
    _setState(RecorderState.paused);
  }

  @override
  Future<void> resume() async {
    if (_state != RecorderState.paused) return;
    if (_elapsed >= maxDuration) return;
    await _backend.resume();
    _setState(RecorderState.recording);
    _startTicker();
  }

  @override
  Future<RecordingResult> stop() async {
    if (_state == RecorderState.idle) {
      throw const AppError.audio(message: 'لا يوجد تسجيل نشط لإيقافه.');
    }
    _stopping = true;
    _timer?.cancel();
    try {
      final recordedPath = await _backend.stop() ?? _tempPath;
      _setState(RecorderState.idle);

      final durationSec = _elapsed.inSeconds;
      if (durationSec < minDurationSec) {
        await _cleanupTemp(recordedPath);
        throw const AppError.audio(
          message: 'مدة التسجيل قصيرة جداً (أقل من ثانيتين). حاول مرة أخرى.',
        );
      }

      if (recordedPath == null || !await File(recordedPath).exists()) {
        throw const AppError.audio(
          message: 'تعذر حفظ ملف التسجيل الصوتي. حاول مرة أخرى.',
        );
      }

      final src = File(recordedPath);
      final sizeBytes = await src.length();
      if (sizeBytes <= 0) {
        await _cleanupTemp(recordedPath);
        throw const AppError.audio(
          message: 'ملف التسجيل الصوتي فارغ. تحقق من الميكروفون وحاول مرة أخرى.',
        );
      }
      if (sizeBytes > maxSizeBytes) {
        await _cleanupTemp(recordedPath);
        throw const AppError.audio(
          message: 'حجم التسجيل يتجاوز الحد الأقصى المسموح به (10 ميجابايت).',
        );
      }

      final destPath = _finalTargetPath!;
      final destFile = File(destPath);
      if (await destFile.exists()) {
        await destFile.delete();
      }
      await src.rename(destPath);

      return RecordingResult(
        filePath: destPath,
        durationSec: durationSec,
        sizeBytes: sizeBytes,
      );
    } finally {
      _stopping = false;
      _tempPath = null;
      _finalTargetPath = null;
    }
  }

  @override
  Future<void> cancel() async {
    _timer?.cancel();
    if (_state != RecorderState.idle) {
      await _backend.cancel();
      _setState(RecorderState.idle);
    }
    await _cleanupTemp(_tempPath);
    _tempPath = null;
    _finalTargetPath = null;
    _elapsed = Duration.zero;
    _warningEmitted = false;
  }

  Future<void> _cleanupTemp(String? path) async {
    if (path == null) return;
    final f = File(path);
    if (await f.exists()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  void _setState(RecorderState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    await _backend.dispose();
    await _stateController.close();
    await _durationController.close();
    await _amplitudeController.close();
    await _warningController.close();
  }
}
