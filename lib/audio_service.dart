import 'package:audioplayers/audioplayers.dart';

class AudioService {
  bool sfxEnabled = true;
  bool musicEnabled = true;
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmPlaying = false;

  Future<void> init() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.28);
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

  Future<void> playSfx(String name, {double volume = 0.6}) async {
    if (!sfxEnabled) return;
    try {
      final p = AudioPlayer();
      await p.setVolume(volume);
      await p.play(AssetSource('audio/$name.wav'));
      p.onPlayerComplete.listen((_) => p.dispose());
    } catch (_) {}
  }

  void dispose() {
    _bgmPlayer.dispose();
  }
}
