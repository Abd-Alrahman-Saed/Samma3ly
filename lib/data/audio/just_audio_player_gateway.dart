import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import '../../domain/repositories/online/audio_player_gateway.dart';

class JustAudioPlayerGateway implements AudioPlayerGateway {
  JustAudioPlayerGateway({AudioPlayer? player})
      : _player = player ?? AudioPlayer() {
    _subscriptions.add(_player.playerStateStream.listen((_) => _emit()));
    _subscriptions.add(_player.positionStream.listen((_) => _emit()));
    _subscriptions.add(_player.bufferedPositionStream.listen((_) => _emit()));
    _subscriptions.add(_player.durationStream.listen((_) => _emit()));
    _subscriptions.add(_player.speedStream.listen((_) => _emit()));
  }

  static const supportedSpeeds = <double>[0.75, 1.0, 1.25, 1.5];

  final AudioPlayer _player;
  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _subscriptions = <StreamSubscription<dynamic>>[];

  void _emit() {
    if (_stateController.isClosed) return;
    final ps = _player.playerState;
    _stateController.add(
      AudioPlaybackState(
        isPlaying: ps.playing,
        isBuffering: ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering,
        position: _player.position,
        bufferedPosition: _player.bufferedPosition,
        duration: _player.duration ?? Duration.zero,
        speed: _player.speed,
      ),
    );
  }

  @override
  Stream<AudioPlaybackState> watchState() => _stateController.stream;

  @override
  Future<Duration?> loadFile(String localFilePath) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    final duration = await _player.setFilePath(localFilePath);
    _emit();
    return duration;
  }

  @override
  Future<void> play() async {
    final session = await AudioSession.instance;
    await session.setActive(true);
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) async {
    final max = _player.duration;
    var clamped = position;
    if (clamped < Duration.zero) clamped = Duration.zero;
    if (max != null && clamped > max) clamped = max;
    await _player.seek(clamped);
    _emit();
  }

  @override
  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.75, 1.5);
    await _player.setSpeed(clamped);
    _emit();
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    await _player.dispose();
    await _stateController.close();
  }
}
