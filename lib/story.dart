import 'package:flutter/material.dart';

class StoryLine {
  final String speaker; // 'hari' | 'luma' | 'boss'
  final String name;
  final String text;
  final int? bossWorldIdx;
  const StoryLine(this.speaker, this.name, this.text, {this.bossWorldIdx});

  String get portraitAsset => switch (speaker) {
        'hari' => 'assets/images/sol_idle.png',
        'luma' => 'assets/images/luma_guide.png',
        _ => bossWorldIdx != null ? 'assets/images/boss_$bossWorldIdx.png' : 'assets/images/boss_titan.png',
      };
}

class StoryChapter {
  final int worldIdx;
  final String chapterLabel;
  final String title;
  final String shardName;
  final Color shardColor;
  final String bossName;
  final List<StoryLine> intro;
  final StoryLine bossIntro;
  final StoryLine bossWin;

  const StoryChapter({
    required this.worldIdx,
    required this.chapterLabel,
    required this.title,
    required this.shardName,
    required this.shardColor,
    required this.bossName,
    required this.intro,
    required this.bossIntro,
    required this.bossWin,
  });
}

const List<StoryChapter> kStoryChapters = [
  StoryChapter(
    worldIdx: 0, chapterLabel: 'Chapter 1', title: 'The Dawn Breaks',
    shardName: 'Emerald Shard', shardColor: Color(0xFF4ADE80), bossName: 'Grove Titan',
    intro: [
      StoryLine('luma', 'Luma', 'Hari! The Iron Eclipse shattered the Sky Beacon into 10 Sun Shards!'),
      StoryLine('hari', 'Hari', 'Let’s recover every Shard! Open chests for Accelerator Boots, Shields & Solar Bombs!'),
    ],
    bossIntro: StoryLine('boss', 'Grove Titan', 'HALT, spark! The Emerald Shard burns in MY chest. I will hunt you down!', bossWorldIdx: 0),
    bossWin: StoryLine('luma', 'Luma', 'Emerald Shard recovered! 1 of 10 shines bright. Onward to Amber Canyon!'),
  ),
  StoryChapter(
    worldIdx: 1, chapterLabel: 'Chapter 2', title: 'Sands of Memory',
    shardName: 'Topaz Shard', shardColor: Color(0xFFFBBF24), bossName: 'Canyon Titan',
    intro: [StoryLine('luma', 'Luma', 'Dune Hoppers & Sun Scarabs patrol these mesas. Watch for cracked bomb walls!')],
    bossIntro: StoryLine('boss', 'Canyon Titan', 'These dunes crush careless runners. Dodge my charge if you can!', bossWorldIdx: 1),
    bossWin: StoryLine('hari', 'Hari', 'Topaz Shard secured! Hear that echo? Straight down into Crystal Grotto!'),
  ),
  StoryChapter(
    worldIdx: 2, chapterLabel: 'Chapter 3', title: 'Echoes Below',
    shardName: 'Aqua Shard', shardColor: Color(0xFF22D3EE), bossName: 'Crystal Warden',
    intro: [StoryLine('luma', 'Luma', 'Glowing quartz lights these deep halls. Mind the Quartz Jellies & Echo Bats!')],
    bossIntro: StoryLine('boss', 'Crystal Warden', 'No ledge can hide you from my prism beams and spire strikes!', bossWorldIdx: 2),
    bossWin: StoryLine('luma', 'Luma', 'Aqua Shard gleams true! Upward wind lifts us to Frost Peak!'),
  ),
  StoryChapter(
    worldIdx: 3, chapterLabel: 'Chapter 4', title: 'Crown of Winter',
    shardName: 'Frost Shard', shardColor: Color(0xFF7DD3FC), bossName: 'Yeti Sentinel',
    intro: [StoryLine('hari', 'Hari', 'Slick glacier ice ahead! Hunt down Silver & Golden Chests for Accelerator Boots!')],
    bossIntro: StoryLine('boss', 'Yeti Sentinel', 'My glacier slam and frost gale will sweep you off this peak!', bossWorldIdx: 3),
    bossWin: StoryLine('luma', 'Luma', 'Four Sun Shards united! Next, straight into the Cloud Citadel!'),
  ),
  StoryChapter(
    worldIdx: 4, chapterLabel: 'Chapter 5', title: 'Beyond the Gale',
    shardName: 'Nimbus Shard', shardColor: Color(0xFFFDE047), bossName: 'Storm Colossus',
    intro: [StoryLine('luma', 'Luma', 'Halfway! Try Dash + Bomb together to launch a blazing Turbo Bomb!')],
    bossIntro: StoryLine('boss', 'Storm Colossus', 'Wherever you run, my lightning strikes straight down!', bossWorldIdx: 4),
    bossWin: StoryLine('hari', 'Hari', 'FIVE shards reclaimed! Half the Sky Beacon burns bright again!'),
  ),
  StoryChapter(
    worldIdx: 5, chapterLabel: 'Chapter 6', title: 'Roots of Time',
    shardName: 'Jade Shard', shardColor: Color(0xFF86EFAC), bossName: 'Ruin Guardian',
    intro: [StoryLine('luma', 'Luma', 'Vine Lurkers & Relic Beetles guard hidden Royal Gold Chests above!')],
    bossIntro: StoryLine('boss', 'Ruin Guardian', 'My ancient temple darts and twin quakes spare no runner!', bossWorldIdx: 5),
    bossWin: StoryLine('luma', 'Luma', 'Jade Shard pulses with life! I hear ocean waves—Coral Atoll awaits!'),
  ),
  StoryChapter(
    worldIdx: 6, chapterLabel: 'Chapter 7', title: 'Sunken Harmony',
    shardName: 'Pearl Shard', shardColor: Color(0xFFFDA4AF), bossName: 'Tide Crusher',
    intro: [StoryLine('hari', 'Hari', 'Buoyant ocean breeze makes every jump float! Let’s grab those Reef Stars!')],
    bossIntro: StoryLine('boss', 'Tide Crusher', 'Swim faster! My bubble volley and tidal rush track every leap!', bossWorldIdx: 6),
    bossWin: StoryLine('luma', 'Luma', 'Seven shards! Clanking brass gears roar ahead—Clockwork Foundry!'),
  ),
  StoryChapter(
    worldIdx: 7, chapterLabel: 'Chapter 8', title: 'Hearts of Brass',
    shardName: 'Bronze Shard', shardColor: Color(0xFFF59E0B), bossName: 'Clockwork Rex',
    intro: [StoryLine('luma', 'Luma', 'Copper Bots & Cog Beetles patrol these towers—ride the brass rhythm!')],
    bossIntro: StoryLine('boss', 'Clockwork Rex', 'TICK. TOCK. My spinning cogwheels and piston rush lock onto YOU!', bossWorldIdx: 7),
    bossWin: StoryLine('hari', 'Hari', 'Eight shards down! Ahead glows the scorching Magma Forge!'),
  ),
  StoryChapter(
    worldIdx: 8, chapterLabel: 'Chapter 9', title: 'Trial by Ember',
    shardName: 'Ruby Shard', shardColor: Color(0xFFFB7185), bossName: 'Inferno Lord',
    intro: [StoryLine('luma', 'Luma', 'Ember Imps & Obsidian Scarabs! Use Solar Slam & Bombs to blast through!')],
    bossIntro: StoryLine('boss', 'Inferno Lord', 'Stand still and watch magma pillars erupt beneath your boots!', bossWorldIdx: 8),
    bossWin: StoryLine('luma', 'Luma', 'Nine of ten shards! The bridge to Astral Summit is open!'),
  ),
  StoryChapter(
    worldIdx: 9, chapterLabel: 'Chapter 10', title: 'The Solar Crown',
    shardName: 'Solar Crown', shardColor: Color(0xFFFFF6C2), bossName: 'Eclipse Sovereign',
    intro: [
      StoryLine('hari', 'Hari', 'Astral Summit at last. Every realm’s light shines behind us!'),
      StoryLine('luma', 'Luma', 'Final sprint to Level 100—restore the Solar Crown!'),
    ],
    bossIntro: StoryLine('boss', 'Eclipse Sovereign', 'You reached my throne. Survive THREE phases of cosmic fury!', bossWorldIdx: 9),
    bossWin: StoryLine('hari', 'Hari', 'ALL 10 SHARDS UNITED! Daylight floods back across Hari’s Mario!'),
  ),
];
