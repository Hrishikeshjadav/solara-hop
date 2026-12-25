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
  bool sfx;
  bool music;
  int totalScore;

  SaveData({
    this.coins = 0,
    this.unlockedLevel = 1,
    Map<String, int>? stars,
    Set<int>? shards,
    Set<String>? seenStory,
    Set<String>? skins,
    this.activeSkin = 'classic',
    this.sfx = true,
    this.music = true,
    this.totalScore = 0,
  })  : stars = stars ?? {},
        shards = shards ?? {},
        seenStory = seenStory ?? {},
        skins = skins ?? {'classic'};

  static const _kKey = 'solara_hop_native_v1';

  static Future<SaveData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKey);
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
        skins: ((m['skins'] as List?) ?? ['classic']).map((e) => e.toString()).toSet(),
        activeSkin: (m['activeSkin'] as String?) ?? 'classic',
        sfx: (m['sfx'] as bool?) ?? true,
        music: (m['music'] as bool?) ?? true,
        totalScore: (m['totalScore'] as num?)?.toInt() ?? 0,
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
        'sfx': sfx,
        'music': music,
        'totalScore': totalScore,
      }),
    );
  }
}
