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
  ),
  WorldTheme(
    id: 1, name: 'Amber Canyon', bgAsset: 'bg_1.jpg',
    topLight: Color(0xFFFFE09C), topMain: Color(0xFFEDB150), topDark: Color(0xFFB57124),
    bodyLight: Color(0xFFE58B55), bodyMain: Color(0xFFC46233), bodyDark: Color(0xFF7D3418),
    brickLight: Color(0xFFE57C52), brickMain: Color(0xFFB54E2A), brickDark: Color(0xFF69250E),
    pipeLight: Color(0xFF7CE0CF), pipeMain: Color(0xFF319183), pipeDark: Color(0xFF18524A),
    accent: Color(0xFFFBBF24),
  ),
  WorldTheme(
    id: 2, name: 'Crystal Grotto', bgAsset: 'bg_2.jpg',
    topLight: Color(0xFF9BFCF4), topMain: Color(0xFF2FD0C6), topDark: Color(0xFF167F7D),
    bodyLight: Color(0xFF567A94), bodyMain: Color(0xFF315168), bodyDark: Color(0xFF182C3D),
    brickLight: Color(0xFF6CA9C4), brickMain: Color(0xFF3A6A82), brickDark: Color(0xFF1B3A4A),
    pipeLight: Color(0xFF94F7ED), pipeMain: Color(0xFF26BDB0), pipeDark: Color(0xFF11635C),
    accent: Color(0xFF22D3EE), gravityScale: 0.96,
  ),
  WorldTheme(
    id: 3, name: 'Frost Peak', bgAsset: 'bg_3.jpg',
    topLight: Color(0xFFFFFFFF), topMain: Color(0xFFE8F6FF), topDark: Color(0xFF94C8E8),
    bodyLight: Color(0xFF7AB0D6), bodyMain: Color(0xFF4A7B9E), bodyDark: Color(0xFF294D69),
    brickLight: Color(0xFF9BD2F5), brickMain: Color(0xFF5E9AC2), brickDark: Color(0xFF315E80),
    pipeLight: Color(0xFF9EE4FF), pipeMain: Color(0xFF349EC9), pipeDark: Color(0xFF175B78),
    accent: Color(0xFF7DD3FC), frictionScale: 0.62,
  ),
  WorldTheme(
    id: 4, name: 'Cloud Citadel', bgAsset: 'bg_4.jpg',
    topLight: Color(0xFFFFF8D4), topMain: Color(0xFFFDE084), topDark: Color(0xFFC4942D),
    bodyLight: Color(0xFFFFFFFF), bodyMain: Color(0xFFDCE8F2), bodyDark: Color(0xFF8AA4BA),
    brickLight: Color(0xFFF5FAFF), brickMain: Color(0xFFC4D3E0), brickDark: Color(0xFF768EA3),
    pipeLight: Color(0xFFFFE399), pipeMain: Color(0xFFE0A436), pipeDark: Color(0xFF8F5E0E),
    accent: Color(0xFFFDE047), gravityScale: 0.92,
  ),
  WorldTheme(
    id: 5, name: 'Mossy Ruins', bgAsset: 'bg_5.jpg',
    topLight: Color(0xFFBAF279), topMain: Color(0xFF70BE3D), topDark: Color(0xFF3A751E),
    bodyLight: Color(0xFFA6AA96), bodyMain: Color(0xFF757968), bodyDark: Color(0xFF43473C),
    brickLight: Color(0xFFBDBC9F), brickMain: Color(0xFF87856D), brickDark: Color(0xFF4D4C3B),
    pipeLight: Color(0xFF7CD99B), pipeMain: Color(0xFF328751), pipeDark: Color(0xFF184D2B),
    accent: Color(0xFF86EFAC),
  ),
  WorldTheme(
    id: 6, name: 'Coral Atoll', bgAsset: 'bg_6.jpg',
    topLight: Color(0xFFFFC0B0), topMain: Color(0xFFFF826B), topDark: Color(0xFFB34430),
    bodyLight: Color(0xFFFFDFA8), bodyMain: Color(0xFFE5C080), bodyDark: Color(0xFFA1783D),
    brickLight: Color(0xFFFFC1AD), brickMain: Color(0xFFEB8060), brickDark: Color(0xFF993E22),
    pipeLight: Color(0xFF7AF0DE), pipeMain: Color(0xFF1CA390), pipeDark: Color(0xFF0B574C),
    accent: Color(0xFFFDA4AF), gravityScale: 0.85,
  ),
  WorldTheme(
    id: 7, name: 'Clockwork Foundry', bgAsset: 'bg_7.jpg',
    topLight: Color(0xFFFFE08F), topMain: Color(0xFFDDA43B), topDark: Color(0xFF875C13),
    bodyLight: Color(0xFF9C8675), bodyMain: Color(0xFF6B594B), bodyDark: Color(0xFF3B3028),
    brickLight: Color(0xFFDE9D62), brickMain: Color(0xFFA36633), brickDark: Color(0xFF593212),
    pipeLight: Color(0xFFF5CB78), pipeMain: Color(0xFFB37E2C), pipeDark: Color(0xFF63400D),
    accent: Color(0xFFF59E0B),
  ),
  WorldTheme(
    id: 8, name: 'Magma Forge', bgAsset: 'bg_8.jpg',
    topLight: Color(0xFFFFC16E), topMain: Color(0xFFFF682B), topDark: Color(0xFF99260F),
    bodyLight: Color(0xFF73696F), bodyMain: Color(0xFF474044), bodyDark: Color(0xFF211C1F),
    brickLight: Color(0xFF967272), brickMain: Color(0xFF5E4343), brickDark: Color(0xFF301F1F),
    pipeLight: Color(0xFFFF966B), pipeMain: Color(0xFFB33D26), pipeDark: Color(0xFF59160A),
    accent: Color(0xFFFB7185),
  ),
  WorldTheme(
    id: 9, name: 'Astral Summit', bgAsset: 'bg_9.jpg',
    topLight: Color(0xFFFFF6C2), topMain: Color(0xFFFFD354), topDark: Color(0xFFAD7718),
    bodyLight: Color(0xFF5A81A8), bodyMain: Color(0xFF304E6E), bodyDark: Color(0xFF17293B),
    brickLight: Color(0xFF76AAD9), brickMain: Color(0xFF3B668C), brickDark: Color(0xFF1A344D),
    pipeLight: Color(0xFFFFF0A6), pipeMain: Color(0xFFE3AD34), pipeDark: Color(0xFF825909),
    accent: Color(0xFFFEF08A), gravityScale: 0.94,
  ),
];

class HeroSkin {
  final String id;
  final String name;
  final int cost;
  final Color? tint;
  final Color glow;

  const HeroSkin({
    required this.id,
    required this.name,
    required this.cost,
    this.tint,
    required this.glow,
  });
}

const List<HeroSkin> kHeroSkins = [
  HeroSkin(id: 'classic', name: 'Solar Explorer', cost: 0, glow: Color(0xFFFBBF24)),
  HeroSkin(id: 'emerald', name: 'Emerald Dash', cost: 150, tint: Color(0xFF4ADE80), glow: Color(0xFF22C55E)),
  HeroSkin(id: 'cobalt', name: 'Sky Comet', cost: 320, tint: Color(0xFF38BDF8), glow: Color(0xFF0EA5E9)),
  HeroSkin(id: 'crimson', name: 'Blaze Flare', cost: 520, tint: Color(0xFFFB7185), glow: Color(0xFFF43F5E)),
  HeroSkin(id: 'gold', name: 'Astral Crown', cost: 900, tint: Color(0xFFFDE047), glow: Color(0xFFEAB308)),
];
