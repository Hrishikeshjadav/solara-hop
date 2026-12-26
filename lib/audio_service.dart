import 'package:audioplayers/audioplayers.dart';

/// Fixed-size pooled audio engine with live SFX/Music volume controls and zero native leaks.
class AudioService {
  bool sfxEnabled = true;
  double sfxVolume = 0.75;
  bool musicEnabled = true;
  double musicVolume = 0.30;

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPool = List.generate(7, (_) => AudioPlayer());
  int _poolIdx = 0;
  bool _bgmPlaying = false;
  String _currentTrack = 'bgm_adventure.wav';
  DateTime _lastCoinAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> init() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(musicVolume);
      for (final p in _sfxPool) {
        await p.setReleaseMode(ReleaseMode.stop);
      }
    } catch (_) {}
  }

  Future<void> applyMusicVolume() async {
    try {
      await _bgmPlayer.setVolume(musicEnabled ? musicVolume : 0.0);
    } catch (_) {}
  }

  Future<void> startMusic({String? track}) async {
    final target = track ?? _currentTrack;
    if (!musicEnabled) {
      _currentTrack = target;
      return;
    }
    if (_bgmPlaying && target == _currentTrack) return;
    try {
      _currentTrack = target;
      _bgmPlaying = true;
      await _bgmPlayer.stop();
      await _bgmPlayer.setVolume(musicVolume);
      await _bgmPlayer.play(AssetSource('audio/$_currentTrack'));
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

  Future<void> playSfx(String name, {double volume = 0.65}) async {
    if (!sfxEnabled || sfxVolume <= 0.01) return;
    if (name == 'coin') {
      final now = DateTime.now();
      if (now.difference(_lastCoinAt).inMilliseconds < 55) return;
      _lastCoinAt = now;
    }
    try {
      final p = _sfxPool[_poolIdx];
      _poolIdx = (_poolIdx + 1) % _sfxPool.length;
      await p.stop();
      await p.setVolume((volume * sfxVolume).clamp(0.0, 1.0));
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
