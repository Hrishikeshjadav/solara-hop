import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SaveData {
  int coins;
  int unlockedLevel;
  Map<String, int> stars;
  Set<int> shards;
  Set<String> seenStory;
  Set<String> skins;
  String activeSkin;
  int totalScore;
  int chestsOpened;
  int bombsThrown;
  int enemiesDefeated;
  int endlessBest;
  int endlessBestScore;
  int endlessBestKills;
  int timeAttackMedals;

  // Rich customizable settings
  bool sfx;
  double sfxVol;
  bool music;
  double musicVol;
  bool haptics;
  bool screenShake;
  bool showFps;
  bool highParticles;
  double speedScale; // 0.8 (Slow) | 1.0 (Classic) | 1.2 (Brisk)
  double touchScale; // 0.85 | 1.0 | 1.18
  double touchOpacity; // 0.4 .. 1.0
  int difficulty; // 0 Relaxed (7 lives) | 1 Normal (5 lives) | 2 Heroic (3 lives)

  SaveData({
    this.coins = 0,
    this.unlockedLevel = 1,
    Map<String, int>? stars,
    Set<int>? shards,
    Set<String>? seenStory,
    Set<String>? skins,
    this.activeSkin = 'hari',
    this.totalScore = 0,
    this.chestsOpened = 0,
    this.bombsThrown = 0,
    this.enemiesDefeated = 0,
    this.endlessBest = 0,
    this.endlessBestScore = 0,
    this.endlessBestKills = 0,
    this.timeAttackMedals = 0,
    this.sfx = true,
    this.sfxVol = 0.75,
    this.music = true,
    this.musicVol = 0.30,
    this.haptics = true,
    this.screenShake = true,
    this.showFps = false,
    this.highParticles = true,
    this.speedScale = 1.0,
    this.touchScale = 1.0,
    this.touchOpacity = 0.82,
    this.difficulty = 1,
  })  : stars = stars ?? {},
        shards = shards ?? {},
        seenStory = seenStory ?? {},
        skins = skins ?? {'hari'};

  int get startingLives => switch (difficulty) {
        0 => 7,
        2 => 3,
        _ => 5,
      };

  static const _kKey = 'solara_hop_native_v3';

  static Future<SaveData> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Migrate smoothly from v1/v2 save if present
    final raw = prefs.getString(_kKey) ?? prefs.getString('solara_hop_native_v1');
    if (raw == null) return SaveData();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return SaveData(
        coins: (m['coins'] as num?)?.toInt() ?? 0,
        unlockedLevel: ((m['unlockedLevel'] as num?)?.toInt() ?? 1).clamp(1, 100),
        stars: (m['stars'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, (v as num).toInt())) ??
            {},
        shards: ((m['shards'] as List?) ?? []).map((e) => (e as num).toInt()).toSet(),
        seenStory: ((m['seenStory'] as List?) ?? []).map((e) => e.toString()).toSet(),
        skins: ((m['skins'] as List?) ?? ['hari']).map((e) {
          final id = e.toString();
          return switch (id) {
            'classic' => 'hari',
            'shroomie' => 'blazefox',
            'ironbug' => 'frostcub',
            'wingster' => 'luma',
            'titan' => 'frostcub',
            _ => id,
          };
        }).toSet(),
        activeSkin: switch ((m['activeSkin'] as String?) ?? 'hari') {
          'classic' => 'hari',
          'shroomie' => 'blazefox',
          'ironbug' => 'frostcub',
          'wingster' => 'luma',
          'titan' => 'frostcub',
          final v => v,
        },
        totalScore: (m['totalScore'] as num?)?.toInt() ?? 0,
        chestsOpened: (m['chestsOpened'] as num?)?.toInt() ?? 0,
        bombsThrown: (m['bombsThrown'] as num?)?.toInt() ?? 0,
        enemiesDefeated: (m['enemiesDefeated'] as num?)?.toInt() ?? 0,
        endlessBest: (m['endlessBest'] as num?)?.toInt() ?? 0,
        endlessBestScore: (m['endlessBestScore'] as num?)?.toInt() ?? 0,
        endlessBestKills: (m['endlessBestKills'] as num?)?.toInt() ?? 0,
        timeAttackMedals: (m['timeAttackMedals'] as num?)?.toInt() ?? 0,
        sfx: (m['sfx'] as bool?) ?? true,
        sfxVol: ((m['sfxVol'] as num?)?.toDouble() ?? 0.75).clamp(0.0, 1.0),
        music: (m['music'] as bool?) ?? true,
        musicVol: ((m['musicVol'] as num?)?.toDouble() ?? 0.30).clamp(0.0, 1.0),
        haptics: (m['haptics'] as bool?) ?? true,
        screenShake: (m['screenShake'] as bool?) ?? true,
        showFps: (m['showFps'] as bool?) ?? false,
        highParticles: (m['highParticles'] as bool?) ?? true,
        speedScale: ((m['speedScale'] as num?)?.toDouble() ?? 1.0).clamp(0.75, 1.25),
        touchScale: ((m['touchScale'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.2),
        touchOpacity: ((m['touchOpacity'] as num?)?.toDouble() ?? 0.82).clamp(0.4, 1.0),
        difficulty: ((m['difficulty'] as num?)?.toInt() ?? 1).clamp(0, 2),
      );
    } catch (_) {
      return SaveData();
    }
  }

  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kKey,
      jsonEncode({
        'coins': coins,
        'unlockedLevel': unlockedLevel,
        'stars': stars,
        'shards': shards.toList(),
        'seenStory': seenStory.toList(),
        'skins': skins.toList(),
        'activeSkin': activeSkin,
        'totalScore': totalScore,
        'chestsOpened': chestsOpened,
        'bombsThrown': bombsThrown,
        'enemiesDefeated': enemiesDefeated,
        'endlessBest': endlessBest,
        'endlessBestScore': endlessBestScore,
        'endlessBestKills': endlessBestKills,
        'timeAttackMedals': timeAttackMedals,
        'sfx': sfx,
        'sfxVol': sfxVol,
        'music': music,
        'musicVol': musicVol,
        'haptics': haptics,
        'screenShake': screenShake,
        'showFps': showFps,
        'highParticles': highParticles,
        'speedScale': speedScale,
        'touchScale': touchScale,
        'touchOpacity': touchOpacity,
        'difficulty': difficulty,
      }),
    );
  }

  Future<void> resetProgress() async {
    coins = 0;
    unlockedLevel = 1;
    stars.clear();
    shards.clear();
    seenStory.clear();
    skins
      ..clear()
      ..add('hari');
    activeSkin = 'hari';
    totalScore = 0;
    chestsOpened = 0;
    bombsThrown = 0;
    enemiesDefeated = 0;
    endlessBest = 0;
    endlessBestScore = 0;
    endlessBestKills = 0;
    timeAttackMedals = 0;
    await persist();
  }
}
