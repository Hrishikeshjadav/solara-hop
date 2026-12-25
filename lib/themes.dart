import 'package:flutter/material.dart';

class WorldTheme {
  final int id;
  final String name;
  final String bgAsset;
  final Color topLight;
  final Color topMain;
  final Color topDark;
  final Color bodyLight;
  final Color bodyMain;
  final Color bodyDark;
  final Color brickLight;
  final Color brickMain;
  final Color brickDark;
  final Color pipeLight;
  final Color pipeMain;
  final Color pipeDark;
  final Color accent;
  final Color puffTint;
  final Color beetleTint;
  final Color batTint;
  final Color bossTint;
  final String puffName;
  final String beetleName;
  final String batName;
  final String propType; // 'trees' | 'cactus' | 'crystal' | 'pine' | 'pillar' | 'vine' | 'coral' | 'gear' | 'ember' | 'star'
  final double gravityScale;
  final double frictionScale;

  const WorldTheme({
    required this.id,
    required this.name,
    required this.bgAsset,
    required this.topLight,
    required this.topMain,
    required this.topDark,
    required this.bodyLight,
    required this.bodyMain,
    required this.bodyDark,
    required this.brickLight,
    required this.brickMain,
    required this.brickDark,
    required this.pipeLight,
    required this.pipeMain,
    required this.pipeDark,
    required this.accent,
    required this.puffTint,
    required this.beetleTint,
    required this.batTint,
    required this.bossTint,
    required this.puffName,
    required this.beetleName,
    required this.batName,
    required this.propType,
    this.gravityScale = 1.0,
    this.frictionScale = 1.0,
  });
}

const List<WorldTheme> kWorldThemes = [
  WorldTheme(
    id: 0, name: 'Verdant Meadow', bgAsset: 'bg_0.jpg',
    topLight: Color(0xFF9BF06B), topMain: Color(0xFF4EC244), topDark: Color(0xFF287C2A),
    bodyLight: Color(0xFFCE8A55), bodyMain: Color(0xFFA26137), bodyDark: Color(0xFF69391B),
    brickLight: Color(0xFFF09B67), brickMain: Color(0xFFC76634), brickDark: Color(0xFF7B3314),
    pipeLight: Color(0xFF7EF2A0), pipeMain: Color(0xFF24B359), pipeDark: Color(0xFF105E2C),
    accent: Color(0xFF4ADE80),
    puffTint: Color(0x00000000), beetleTint: Color(0x00000000), batTint: Color(0x00000000), bossTint: Color(0x00000000),
    puffName: 'Bramble Shroom', beetleName: 'Oak Beetle', batName: 'Dusk Wing', propType: 'trees',
  ),
  WorldTheme(
    id: 1, name: 'Amber Canyon', bgAsset: 'bg_1.jpg',
    topLight: Color(0xFFFFE09C), topMain: Color(0xFFEDB150), topDark: Color(0xFFB57124),
    bodyLight: Color(0xFFE58B55), bodyMain: Color(0xFFC46233), bodyDark: Color(0xFF7D3418),
    brickLight: Color(0xFFE57C52), brickMain: Color(0xFFB54E2A), brickDark: Color(0xFF69250E),
    pipeLight: Color(0xFF7CE0CF), pipeMain: Color(0xFF319183), pipeDark: Color(0xFF18524A),
    accent: Color(0xFFFBBF24),
    puffTint: Color(0x66F59E0B), beetleTint: Color(0x55D97706), batTint: Color(0x55B45309), bossTint: Color(0x55F59E0B),
    puffName: 'Dune Hopper', beetleName: 'Sun Scarab', batName: 'Mesa Flyer', propType: 'cactus',
  ),
  WorldTheme(
    id: 2, name: 'Crystal Grotto', bgAsset: 'bg_2.jpg',
    topLight: Color(0xFF9BFCF4), topMain: Color(0xFF2FD0C6), topDark: Color(0xFF167F7D),
    bodyLight: Color(0xFF567A94), bodyMain: Color(0xFF315168), bodyDark: Color(0xFF182C3D),
    brickLight: Color(0xFF6CA9C4), brickMain: Color(0xFF3A6A82), brickDark: Color(0xFF1B3A4A),
    pipeLight: Color(0xFF94F7ED), pipeMain: Color(0xFF26BDB0), pipeDark: Color(0xFF11635C),
    accent: Color(0xFF22D3EE),
    puffTint: Color(0x6622D3EE), beetleTint: Color(0x5506B6D4), batTint: Color(0x6667E8F9), bossTint: Color(0x5522D3EE),
    puffName: 'Quartz Jelly', beetleName: 'Prism Crawler', batName: 'Echo Bat', propType: 'crystal',
    gravityScale: 0.96,
  ),
  WorldTheme(
    id: 3, name: 'Frost Peak', bgAsset: 'bg_3.jpg',
    topLight: Color(0xFFFFFFFF), topMain: Color(0xFFE8F6FF), topDark: Color(0xFF94C8E8),
    bodyLight: Color(0xFF7AB0D6), bodyMain: Color(0xFF4A7B9E), bodyDark: Color(0xFF294D69),
    brickLight: Color(0xFF9BD2F5), brickMain: Color(0xFF5E9AC2), brickDark: Color(0xFF315E80),
    pipeLight: Color(0xFF9EE4FF), pipeMain: Color(0xFF349EC9), pipeDark: Color(0xFF175B78),
    accent: Color(0xFF7DD3FC),
    puffTint: Color(0x66BAE6FD), beetleTint: Color(0x6693C5FD), batTint: Color(0x55E0F2FE), bossTint: Color(0x557DD3FC),
    puffName: 'Frost Cap', beetleName: 'Glacier Scarab', batName: 'Blizzard Wing', propType: 'pine',
    frictionScale: 0.72,
  ),
  WorldTheme(
    id: 4, name: 'Cloud Citadel', bgAsset: 'bg_4.jpg',
    topLight: Color(0xFFFFF8D4), topMain: Color(0xFFFDE084), topDark: Color(0xFFC4942D),
    bodyLight: Color(0xFFFFFFFF), bodyMain: Color(0xFFDCE8F2), bodyDark: Color(0xFF8AA4BA),
    brickLight: Color(0xFFF5FAFF), brickMain: Color(0xFFC4D3E0), brickDark: Color(0xFF768EA3),
    pipeLight: Color(0xFFFFE399), pipeMain: Color(0xFFE0A436), pipeDark: Color(0xFF8F5E0E),
    accent: Color(0xFFFDE047),
    puffTint: Color(0x66FEF9C3), beetleTint: Color(0x55FDE047), batTint: Color(0x55FEF08A), bossTint: Color(0x55FDE047),
    puffName: 'Nimbus Puff', beetleName: 'Gale Knight', batName: 'Zephyr Bat', propType: 'pillar',
    gravityScale: 0.94,
  ),
  WorldTheme(
    id: 5, name: 'Mossy Ruins', bgAsset: 'bg_5.jpg',
    topLight: Color(0xFFBAF279), topMain: Color(0xFF70BE3D), topDark: Color(0xFF3A751E),
    bodyLight: Color(0xFFA6AA96), bodyMain: Color(0xFF757968), bodyDark: Color(0xFF43473C),
    brickLight: Color(0xFFBDBC9F), brickMain: Color(0xFF87856D), brickDark: Color(0xFF4D4C3B),
    pipeLight: Color(0xFF7CD99B), pipeMain: Color(0xFF328751), pipeDark: Color(0xFF184D2B),
    accent: Color(0xFF86EFAC),
    puffTint: Color(0x664ADE80), beetleTint: Color(0x5522C55E), batTint: Color(0x5586EFAC), bossTint: Color(0x554ADE80),
    puffName: 'Vine Lurker', beetleName: 'Relic Beetle', batName: 'Temple Wing', propType: 'vine',
  ),
  WorldTheme(
    id: 6, name: 'Coral Atoll', bgAsset: 'bg_6.jpg',
    topLight: Color(0xFFFFC0B0), topMain: Color(0xFFFF826B), topDark: Color(0xFFB34430),
    bodyLight: Color(0xFFFFDFA8), bodyMain: Color(0xFFE5C080), bodyDark: Color(0xFFA1783D),
    brickLight: Color(0xFFFFC1AD), brickMain: Color(0xFFEB8060), brickDark: Color(0xFF993E22),
    pipeLight: Color(0xFF7AF0DE), pipeMain: Color(0xFF1CA390), pipeDark: Color(0xFF0B574C),
    accent: Color(0xFFFDA4AF),
    puffTint: Color(0x66FB7185), beetleTint: Color(0x55F43F5E), batTint: Color(0x662DD4BF), bossTint: Color(0x55FB7185),
    puffName: 'Reef Spore', beetleName: 'Shell Snapper', batName: 'Lagoon Sting', propType: 'coral',
    gravityScale: 0.88,
  ),
  WorldTheme(
    id: 7, name: 'Clockwork Foundry', bgAsset: 'bg_7.jpg',
    topLight: Color(0xFFFFE08F), topMain: Color(0xFFDDA43B), topDark: Color(0xFF875C13),
    bodyLight: Color(0xFF9C8675), bodyMain: Color(0xFF6B594B), bodyDark: Color(0xFF3B3028),
    brickLight: Color(0xFFDE9D62), brickMain: Color(0xFFA36633), brickDark: Color(0xFF593212),
    pipeLight: Color(0xFFF5CB78), pipeMain: Color(0xFFB37E2C), pipeDark: Color(0xFF63400D),
    accent: Color(0xFFF59E0B),
    puffTint: Color(0x66B45309), beetleTint: Color(0x66D97706), batTint: Color(0x55F59E0B), bossTint: Color(0x66D97706),
    puffName: 'Copper Bot', beetleName: 'Cog Beetle', batName: 'Spark Drone', propType: 'gear',
  ),
  WorldTheme(
    id: 8, name: 'Magma Forge', bgAsset: 'bg_8.jpg',
    topLight: Color(0xFFFFC16E), topMain: Color(0xFFFF682B), topDark: Color(0xFF99260F),
    bodyLight: Color(0xFF73696F), bodyMain: Color(0xFF474044), bodyDark: Color(0xFF211C1F),
    brickLight: Color(0xFF967272), brickMain: Color(0xFF5E4343), brickDark: Color(0xFF301F1F),
    pipeLight: Color(0xFFFF966B), pipeMain: Color(0xFFB33D26), pipeDark: Color(0xFF59160A),
    accent: Color(0xFFFB7185),
    puffTint: Color(0x77EF4444), beetleTint: Color(0x77DC2626), batTint: Color(0x77F97316), bossTint: Color(0x77EF4444),
    puffName: 'Ember Imp', beetleName: 'Obsidian Scarab', batName: 'Cinder Wing', propType: 'ember',
  ),
  WorldTheme(
    id: 9, name: 'Astral Summit', bgAsset: 'bg_9.jpg',
    topLight: Color(0xFFFFF6C2), topMain: Color(0xFFFFD354), topDark: Color(0xFFAD7718),
    bodyLight: Color(0xFF5A81A8), bodyMain: Color(0xFF304E6E), bodyDark: Color(0xFF17293B),
    brickLight: Color(0xFF76AAD9), brickMain: Color(0xFF3B668C), brickDark: Color(0xFF1A344D),
    pipeLight: Color(0xFFFFF0A6), pipeMain: Color(0xFFE3AD34), pipeDark: Color(0xFF825909),
    accent: Color(0xFFFEF08A),
    puffTint: Color(0x66818CF8), beetleTint: Color(0x66A78BFA), batTint: Color(0x66C084FC), bossTint: Color(0x66FDE047),
    puffName: 'Star Fiend', beetleName: 'Nebula Scarab', batName: 'Eclipse Wing', propType: 'star',
    gravityScale: 0.94,
  ),
];

class PlayableHero {
  final String id;
  final String name;
  final String role;
  final String perk;
  final String idleAsset;
  final String runAsset;
  final String jumpAsset;
  final int cost;
  final Color? tint;
  final Color glow;
  final double speedMul;
  final double gravityMul;
  final int startBombs;
  final bool startShield;
  final bool flipDefault; // true if raw 3D sprite naturally faces left

  const PlayableHero({
    required this.id,
    required this.name,
    required this.role,
    required this.perk,
    required this.idleAsset,
    required this.runAsset,
    required this.jumpAsset,
    required this.cost,
    this.tint,
    required this.glow,
    this.speedMul = 1.0,
    this.gravityMul = 1.0,
    this.startBombs = 3,
    this.startShield = false,
    this.flipDefault = false,
  });
}

const List<PlayableHero> kPlayableHeroes = [
  PlayableHero(
    id: 'hari',
    name: 'Hari',
    role: 'Sky Adventurer',
    perk: 'Snappy Mario jump & 3 Bombs',
    idleAsset: 'sol_idle.png',
    runAsset: 'sol_run.png',
    jumpAsset: 'sol_jump.png',
    cost: 0,
    glow: Color(0xFFFBBF24),
    startBombs: 3,
  ),
  PlayableHero(
    id: 'blazefox',
    name: 'Blaze Fox',
    role: 'Ember Runner',
    perk: 'Fast sprint + 5 Solar Bombs',
    idleAsset: 'hero_blaze_fox.png',
    runAsset: 'hero_blaze_fox.png',
    jumpAsset: 'hero_blaze_fox.png',
    cost: 200,
    glow: Color(0xFFFB923C),
    speedMul: 1.08,
    startBombs: 5,
  ),
  PlayableHero(
    id: 'terrafrog',
    name: 'Terra Frog',
    role: 'Forest Explorer',
    perk: 'Super bouncy jump + 4 Bombs',
    idleAsset: 'hero_terra_frog.png',
    runAsset: 'hero_terra_frog.png',
    jumpAsset: 'hero_terra_frog.png',
    cost: 260,
    glow: Color(0xFF4ADE80),
    speedMul: 1.02,
    gravityMul: 0.85,
    startBombs: 4,
  ),
  PlayableHero(
    id: 'voltcat',
    name: 'Volt Cat',
    role: 'Lightning Acrobat',
    perk: 'Top speed + quick air-dash',
    idleAsset: 'hero_volt_cat.png',
    runAsset: 'hero_volt_cat.png',
    jumpAsset: 'hero_volt_cat.png',
    cost: 340,
    glow: Color(0xFFFACC15),
    speedMul: 1.12,
    gravityMul: 0.94,
    startBombs: 4,
  ),
  PlayableHero(
    id: 'frostcub',
    name: 'Frost Cub',
    role: 'Crystal Knight',
    perk: 'Starts with Aether Shield + 4 Bombs',
    idleAsset: 'hero_frost_cub.png',
    runAsset: 'hero_frost_cub.png',
    jumpAsset: 'hero_frost_cub.png',
    cost: 450,
    glow: Color(0xFF38BDF8),
    speedMul: 0.98,
    startBombs: 4,
    startShield: true,
  ),
  PlayableHero(
    id: 'emberdragon',
    name: 'Ember Dragon',
    role: 'Sky Drake',
    perk: 'Floaty wings + 6 Solar Bombs',
    idleAsset: 'hero_ember_dragon.png',
    runAsset: 'hero_ember_dragon.png',
    jumpAsset: 'hero_ember_dragon.png',
    cost: 620,
    glow: Color(0xFFF97316),
    speedMul: 1.05,
    gravityMul: 0.82,
    startBombs: 6,
  ),
  PlayableHero(
    id: 'luma',
    name: 'Luma',
    role: 'Star Guardian',
    perk: 'Floaty glide + quick air-dash',
    idleAsset: 'luma_guide.png',
    runAsset: 'luma_guide.png',
    jumpAsset: 'luma_guide.png',
    cost: 700,
    glow: Color(0xFF7DD3FC),
    speedMul: 1.04,
    gravityMul: 0.78,
    startBombs: 4,
  ),
  PlayableHero(
    id: 'novapaladin',
    name: 'Nova Paladin',
    role: 'Cosmic Champion',
    perk: 'Shield + 6 Bombs + Solar Aura',
    idleAsset: 'hero_nova_paladin.png',
    runAsset: 'hero_nova_paladin.png',
    jumpAsset: 'hero_nova_paladin.png',
    cost: 900,
    glow: Color(0xFFFDE047),
    speedMul: 1.06,
    startBombs: 6,
    startShield: true,
  ),
];
