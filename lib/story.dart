import 'package:flutter/material.dart';

class StoryLine {
  final String speaker; // 'sol' | 'luma' | 'boss'
  final String name;
  final String text;
  const StoryLine(this.speaker, this.name, this.text);

  String get portraitAsset => switch (speaker) {
        'sol' => 'assets/images/sol_idle.png',
        'luma' => 'assets/images/luma_guide.png',
        _ => 'assets/images/boss_titan.png',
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
      StoryLine('luma', 'Luma', 'Sol! The Iron Eclipse shattered the Sky Beacon into 10 Sun Shards across the realms!'),
      StoryLine('sol', 'Sol', 'Then we bring back the light—one jump at a time. Verdant Meadow, here we go!'),
    ],
    bossIntro: StoryLine('boss', 'Grove Titan', 'HALT, spark! The Emerald Shard burns in MY chest. Stomp my crown if you dare!'),
    bossWin: StoryLine('luma', 'Luma', 'You recovered the Emerald Shard! 1 of 10 shines bright again. Next stop: Amber Canyon!'),
  ),
  StoryChapter(
    worldIdx: 1, chapterLabel: 'Chapter 2', title: 'Sands of Memory',
    shardName: 'Topaz Shard', shardColor: Color(0xFFFBBF24), bossName: 'Canyon Titan',
    intro: [StoryLine('luma', 'Luma', 'Sun-baked mesas ahead! Watch out for crumbling stone ledges—keep dashing!')],
    bossIntro: StoryLine('boss', 'Canyon Titan', 'These dunes crush careless runners. Let’s see what your Solar Slam can do!'),
    bossWin: StoryLine('sol', 'Sol', 'Topaz Shard secured! Hear that echo? Straight down into Crystal Grotto!'),
  ),
  StoryChapter(
    worldIdx: 2, chapterLabel: 'Chapter 3', title: 'Echoes Below',
    shardName: 'Aqua Shard', shardColor: Color(0xFF22D3EE), bossName: 'Crystal Warden',
    intro: [StoryLine('luma', 'Luma', 'Glowing quartz lights these deep halls. Mind the swooping bats above!')],
    bossIntro: StoryLine('boss', 'Crystal Warden', 'Trespasser in my prism vault! Feel the tremor of ancient stone!'),
    bossWin: StoryLine('luma', 'Luma', 'The Aqua Shard gleams true! Upward wind lifts us to Frost Peak!'),
  ),
  StoryChapter(
    worldIdx: 3, chapterLabel: 'Chapter 4', title: 'Crown of Winter',
    shardName: 'Frost Shard', shardColor: Color(0xFF7DD3FC), bossName: 'Yeti Sentinel',
    intro: [StoryLine('sol', 'Sol', 'Whoa, slick glacier ice! Time your stops before sliding off the ledges!')],
    bossIntro: StoryLine('boss', 'Yeti Sentinel', 'Nobody leaves my ridge with the Frost Shard!'),
    bossWin: StoryLine('luma', 'Luma', 'Four Sun Shards united! Next, straight into the Cloud Citadel!'),
  ),
  StoryChapter(
    worldIdx: 4, chapterLabel: 'Chapter 5', title: 'Beyond the Gale',
    shardName: 'Nimbus Shard', shardColor: Color(0xFFFDE047), bossName: 'Storm Colossus',
    intro: [StoryLine('luma', 'Luma', 'Halfway! Thin sky air lets you soar higher—chain giant Fever combos!')],
    bossIntro: StoryLine('boss', 'Storm Colossus', 'The sky belongs to thunder! Show me you can fly, tiny hero!'),
    bossWin: StoryLine('sol', 'Sol', 'FIVE shards reclaimed! Half the Sky Beacon burns bright again!'),
  ),
  StoryChapter(
    worldIdx: 5, chapterLabel: 'Chapter 6', title: 'Roots of Time',
    shardName: 'Jade Shard', shardColor: Color(0xFF86EFAC), bossName: 'Ruin Guardian',
    intro: [StoryLine('luma', 'Luma', 'Ancient emerald arches hold hidden Sun Stars high along the upper ledges!')],
    bossIntro: StoryLine('boss', 'Ruin Guardian', 'No runner crosses my moss-covered altar alive!'),
    bossWin: StoryLine('luma', 'Luma', 'The Jade Shard pulses with life! I hear waves—Coral Atoll awaits!'),
  ),
  StoryChapter(
    worldIdx: 6, chapterLabel: 'Chapter 7', title: 'Sunken Harmony',
    shardName: 'Pearl Shard', shardColor: Color(0xFFFDA4AF), bossName: 'Tide Crusher',
    intro: [StoryLine('sol', 'Sol', 'Buoyant ocean breeze makes every jump float! Let’s catch those Stars!')],
    bossIntro: StoryLine('boss', 'Tide Crusher', 'My coral fortress stands unbroken against the storm!'),
    bossWin: StoryLine('luma', 'Luma', 'Seven shards! Clanking brass gears roar ahead—Clockwork Foundry!'),
  ),
  StoryChapter(
    worldIdx: 7, chapterLabel: 'Chapter 8', title: 'Hearts of Brass',
    shardName: 'Bronze Shard', shardColor: Color(0xFFF59E0B), bossName: 'Clockwork Rex',
    intro: [StoryLine('luma', 'Luma', 'Riveted steel lifts move fast here—stay sharp and ride the rhythm!')],
    bossIntro: StoryLine('boss', 'Clockwork Rex', 'TICK. TOCK. Your run ends right on my foundry floor!'),
    bossWin: StoryLine('sol', 'Sol', 'Eight shards down! Ahead glows the scorching Magma Forge!'),
  ),
  StoryChapter(
    worldIdx: 8, chapterLabel: 'Chapter 9', title: 'Trial by Ember',
    shardName: 'Ruby Shard', shardColor: Color(0xFFFB7185), bossName: 'Inferno Lord',
    intro: [StoryLine('luma', 'Luma', 'Obsidian stone and sparks! Use Solar Slam to shatter crates and stun foes!')],
    bossIntro: StoryLine('boss', 'Inferno Lord', 'My forge melts heroes before they reach the summit!'),
    bossWin: StoryLine('luma', 'Luma', 'Nine of ten shards! The bridge to Astral Summit is open!'),
  ),
  StoryChapter(
    worldIdx: 9, chapterLabel: 'Chapter 10', title: 'The Solar Crown',
    shardName: 'Solar Crown', shardColor: Color(0xFFFFF6C2), bossName: 'Eclipse Sovereign',
    intro: [
      StoryLine('sol', 'Sol', 'Astral Summit at last. Every realm’s light glows behind us!'),
      StoryLine('luma', 'Luma', 'One final sprint to Level 100—restore the Solar Crown!'),
    ],
    bossIntro: StoryLine('boss', 'Eclipse Sovereign', 'You carried nine sparks to my throne? Witness the Iron Eclipse!'),
    bossWin: StoryLine('sol', 'Sol', 'ALL 10 SHARDS UNITED! Daylight floods back across all ten realms of Solaria!'),
  ),
];
