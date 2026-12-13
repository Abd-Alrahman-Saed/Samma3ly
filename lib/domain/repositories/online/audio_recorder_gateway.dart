enum RecorderState {
  idle,
  recording,
  paused,
}

class RecordingResult {
  const RecordingResult({
    required this.filePath,
    required this.durationSec,
    required this.sizeBytes,
  });

  final String filePath;
  final int durationSec;
  final int sizeBytes;
}

abstract interface class AudioRecorderGateway {
  Stream<RecorderState> watchState();
  Stream<Duration> watchDuration();
  Stream<double> watchAmplitude();
  Stream<bool> watchDurationWarning();
  Stream<RecordingResult> watchAutoStopped();

  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<bool> isPermissionPermanentlyDenied();
  Future<void> handleInterruption();
  Future<void> start({required String targetPath, int? bitrateBps});
  Future<void> pause();
  Future<void> resume();
  Future<RecordingResult> stop();
  Future<void> cancel();
  Future<void> dispose();
}
