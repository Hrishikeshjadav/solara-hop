import 'package:audioplayers/audioplayers.dart';

/// Fixed-size pooled audio engine so rapid coin/stomp SFX never leak native Android AudioPlayers.
class AudioService {
  bool sfxEnabled = true;
  bool musicEnabled = true;
  final AudioPlayer _bgmPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPool = List.generate(6, (_) => AudioPlayer());
  int _poolIdx = 0;
  bool _bgmPlaying = false;
  DateTime _lastCoinAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> init() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.24);
      for (final p in _sfxPool) {
        await p.setReleaseMode(ReleaseMode.stop);
      }
    } catch (_) {}
  }

  Future<void> startMusic() async {
    if (!musicEnabled || _bgmPlaying) return;
    try {
      _bgmPlaying = true;
      await _bgmPlayer.play(AssetSource('audio/bgm_adventure.wav'));
    } catch (_) {
      _bgmPlaying = false;
    }
  }

  Future<void> stopMusic() async {
    _bgmPlaying = false;
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  Future<void> playSfx(String name, {double volume = 0.58}) async {
    if (!sfxEnabled) return;
    // Slight throttle on rapid coin bursts for smooth crisp audio
    if (name == 'coin') {
      final now = DateTime.now();
      if (now.difference(_lastCoinAt).inMilliseconds < 55) return;
      _lastCoinAt = now;
    }
    try {
      final p = _sfxPool[_poolIdx];
      _poolIdx = (_poolIdx + 1) % _sfxPool.length;
      await p.stop();
      await p.setVolume(volume);
      await p.play(AssetSource('audio/$name.wav'));
    } catch (_) {}
  }

  void dispose() {
    _bgmPlayer.dispose();
    for (final p in _sfxPool) {
      p.dispose();
    }
  }
}
