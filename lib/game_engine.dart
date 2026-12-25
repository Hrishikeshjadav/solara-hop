import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_service.dart';
import 'levels.dart';
import 'save_service.dart';
import 'story.dart';
import 'themes.dart';

enum GameMode { story, timeAttack, endless }

class HudSnapshot {
  final int levelNum;
  final int worldIdx;
  final String title;
  final GameMode mode;
  final int wave;
  final int coins;
  final int levelCoins;
  final int lives;
  final int bombs;
  final int maxBombs;
  final int score;
  final double time;
  final double timeLimit;
  final double accelTime;
  final bool hasShield;
  final double fps;
  final List<bool> stars;
  final int combo;
  final double comboRatio;
  final bool isBoss;
  final int kills;
  final int bestWave;
  final int bestScore;
  final int bestKills;

  const HudSnapshot({
    required this.levelNum,
    required this.worldIdx,
    required this.title,
    required this.mode,
    required this.wave,
    required this.coins,
    required this.levelCoins,
    required this.lives,
    required this.bombs,
    required this.maxBombs,
    required this.score,
    required this.time,
    required this.timeLimit,
    required this.accelTime,
    required this.hasShield,
    required this.fps,
    required this.stars,
    required this.combo,
    required this.comboRatio,
    required this.isBoss,
    this.kills = 0,
    this.bestWave = 0,
    this.bestScore = 0,
    this.bestKills = 0,
  });
}

class ClearResult {
  final LevelData level;
  final GameMode mode;
  final int stars;
  final int coins;
  final int chests;
  final double time;
  final int score;
  final bool medalEarned;
  final int kills;
  const ClearResult(this.level, this.mode, this.stars, this.coins, this.chests, this.time, this.score, this.medalEarned, {this.kills = 0});
}

class _Coin {
  double x, y, phase;
  bool collected = false;
  _Coin(this.x, this.y, this.phase);
}

class _PopCoin {
  double x, y, vy, life = 0.65;
  _PopCoin(this.x, this.y) : vy = -340;
}

class _StarItem {
  double x, y, phase;
  int idx;
  bool collected = false;
  _StarItem(this.x, this.y, this.idx, this.phase);
}

class _Chest {
  String tier; // 'wood' | 'silver' | 'gold'
  double x, y, openAnim = 0;
  bool opened = false;
  _Chest(this.tier, this.x, this.y);
}

class _BombProj {
  double x, y, vx, vy, fuse = 2.4;
  bool turbo;
  _BombProj(this.x, this.y, this.vx, this.vy, {this.turbo = false});
}

class _Enemy {
  String type;
  double x, y, baseY, vx, left, right, w, h, phase, squish = 0;
  bool alive = true;
  _Enemy(this.type, this.x, this.y, this.baseY, this.vx, this.left, this.right, this.w, this.h, this.phase);
}

class _MovingPlat {
  double baseX, baseY, x, y, dx = 0, dy = 0, w, amp, speed, phase;
  bool vertical;
  _MovingPlat(this.baseX, this.baseY, this.w, this.vertical, this.amp, this.speed, this.phase)
      : x = baseX,
        y = baseY;
}

class _BossState {
  double x, y, vx, vy = 0, minX, maxX, speed, jumpCd, jumpTimer, telegraph = 0, hurtTimer = 0;
  double powerTimer = 2.1, chargeTimer = 0;
  double w = 96, h = 112, sx = 1, sy = 1, phase = 0;
  int hp, maxHp;
  bool grounded = true, alive = true;
  _BossState(this.x, this.y, this.hp, this.speed, this.minX, this.maxX, this.jumpCd)
      : maxHp = hp,
        vx = -speed,
        jumpTimer = jumpCd;
}

class _BossProj {
  String kind; // 'wave' | 'shard' | 'bubble' | 'gear' | 'magma' | 'nova'
  double x, y, vx, vy, r, life, spin = 0;
  bool bounce;
  Color color;
  _BossProj(this.kind, this.x, this.y, this.vx, this.vy, this.r, this.life, this.color, {this.bounce = false});
}

class _BossBolt {
  double x, warn = 0.85, active = 0.0;
  _BossBolt(this.x);
}

class _Firebar {
  double cx, cy, speed, phase;
  int orbs;
  _Firebar(this.cx, this.cy, this.orbs, this.speed, this.phase);
}

class _Particle {
  double x, y, vx, vy, r, life, maxLife, grav;
  Color color;
  _Particle(this.x, this.y, this.vx, this.vy, this.r, this.life, this.grav, this.color) : maxLife = life;
}

class _AmbientDot {
  double x, y, r, spd, phase;
  _AmbientDot(this.x, this.y, this.r, this.spd, this.phase);
}

class _Popup {
  double x, y, life, maxLife, scale;
  String text;
  Color color;
  _Popup(this.x, this.y, this.text, this.color, {this.scale = 1.0})
      : life = 0.95,
        maxLife = 0.95;
}

class _Ghost {
  double x, y, facing, life;
  _Ghost(this.x, this.y, this.facing) : life = 0.22;
}

class _Crumble {
  double timer = 0.72;
  double respawn = 3.2;
  bool broken = false;
}

class HarisMarioGame extends FlameGame {
  final SaveData save;
  final AudioService audio;
  final void Function(HudSnapshot) onHud;
  final void Function(ClearResult) onClear;
  final VoidCallback onGameOver;
  final void Function(double progress, String label)? onLoadProgress;
  final VoidCallback? onAssetsReady;
  final void Function(int wave, int worldIdx, String title)? onEndlessWave;

  HarisMarioGame({
    required this.save,
    required this.audio,
    required this.onHud,
    required this.onClear,
    required this.onGameOver,
    this.onLoadProgress,
    this.onAssetsReady,
    this.onEndlessWave,
  });

  // Preloaded real 3D studio sprites mapped by filename
  final Map<String, ui.Image> spriteMap = {};
  final Map<int, ui.Image> bgImages = {};

  LevelData level = buildLevel(1);
  WorldTheme theme = kWorldThemes[0];
  GameMode mode = GameMode.story;
  int endlessWave = 1;

  bool isPlaying = false;
  bool isDemo = true;
  bool assetsLoaded = false;

  double _time = 0, _runTime = 0, _acc = 0, _hudTick = 0;
  double _camX = 0, _camY = 0, _scale = 1, _viewW = 960, _viewH = 540;
  double _shake = 0, _hitstop = 0, _flash = 0;
  double _fpsSmooth = 60.0;

  // Player state — calm, weighty, authentic Super Mario feel (zero runaway spikes!)
  double _px = 0, _py = 0, _pvx = 0, _pvy = 0;
  final double _pw = 34, _ph = 46;
  double _facing = 1, _coyote = 0, _jumpBuf = 0, _dashTimer = 0;
  double _airDashCd = 0;
  bool _airDashReady = true, _prevBoostHeld = false;
  double _sqX = 1, _sqY = 1, _stridePhase = 0, _stepDustTimer = 0;
  double _invuln = 0, _deathTimer = 0;
  int _jumpsLeft = 1;
  bool _grounded = false, _slamming = false, _dead = false;
  double _wallSlideDir = 0;
  bool _skidding = false;
  double _respX = 0, _respY = 0;
  bool _cpLit = false;

  // New v3.0 Hero Skills: Shield, Solar Bombs, & Chest-Unlocked Accelerator Boots!
  bool _shield = false;
  int _bombs = 3;
  int _maxBombs = 6;
  double _bombRegen = 0;
  double _bombCd = 0;
  double _accelTime = 0; // Active seconds of Accelerator Boots skill!
  double _boostRamp = 0; // 0..1 smooth cubic ease-in for Accelerator sprint

  // Companion Luma (follows hero when hero != Luma!)
  double _lumaX = 0, _lumaY = 0, _lumaJoy = 0;

  // Inputs
  bool inLeft = false, inRight = false, inDown = false;
  bool inJumpHeld = false, inJumpPressed = false;
  bool inBoostHeld = false, inBombPressed = false;

  // Progression state
  int _lives = 5, _score = 0, _runKills = 0, _lvlCoins = 0, _lvlChests = 0, _combo = 0;
  double _comboTimer = 0;
  List<bool> _lvlStars = [false, false, false];
  bool _bossDefeated = false;

  final List<_Coin> _coins = [];
  final List<_PopCoin> _popCoins = [];
  final List<_StarItem> _stars = [];
  final List<_Chest> _chests = [];
  final List<_BombProj> _bombsLive = [];
  final List<_Enemy> _enemies = [];
  final List<_MovingPlat> _lifts = [];
  final List<_Firebar> _firebars = [];
  final List<_BossProj> _bossProjs = [];
  final List<_BossBolt> _bossBolts = [];
  _MovingPlat? _ridingLift;
  final Map<String, _Crumble> _crumbles = {};
  final Map<String, double> _bumps = {};
  final List<_Particle> _parts = [];
  final List<_AmbientDot> _ambient = [];
  final List<_Popup> _pops = [];
  final List<_Ghost> _ghosts = [];
  _BossState? _boss;

  final Random _rng = Random();

  PlayableHero get activeHero =>
      kPlayableHeroes.firstWhere((h) => h.id == save.activeSkin, orElse: () => kPlayableHeroes.first);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final steps = <(String, Future<void> Function())>[
      ('Loading 8 original 3D heroes...', () async {
        spriteMap['sol_idle.png'] = await images.load('sol_idle.png');
        spriteMap['sol_run.png'] = await images.load('sol_run.png');
        spriteMap['sol_jump.png'] = await images.load('sol_jump.png');
        spriteMap['hero_blaze_fox.png'] = await images.load('hero_blaze_fox.png');
        spriteMap['hero_terra_frog.png'] = await images.load('hero_terra_frog.png');
        spriteMap['hero_volt_cat.png'] = await images.load('hero_volt_cat.png');
        spriteMap['hero_frost_cub.png'] = await images.load('hero_frost_cub.png');
        spriteMap['hero_ember_dragon.png'] = await images.load('hero_ember_dragon.png');
        spriteMap['hero_nova_paladin.png'] = await images.load('hero_nova_paladin.png');
      }),
      ('Loading Luma star guardian...', () async {
        spriteMap['luma_guide.png'] = await images.load('luma_guide.png');
      }),
      ('Loading 10 biome villain crews...', () async {
        spriteMap['enemy_puff.png'] = await images.load('enemy_puff.png');
        spriteMap['enemy_beetle.png'] = await images.load('enemy_beetle.png');
        spriteMap['enemy_bat.png'] = await images.load('enemy_bat.png');
        spriteMap['boss_titan.png'] = await images.load('boss_titan.png');
      }),
      ('Loading golden blocks & chests...', () async {
        spriteMap['tile_question.png'] = await images.load('tile_question.png');
        bgImages[0] = await images.load('bg_0.jpg');
      }),
      ('Loading all 10 biome worlds...', () async {
        for (int i = 1; i <= 9; i++) {
          bgImages[i] = await images.load('bg_$i.jpg');
        }
      }),
      ('Preparing 100 levels & 3 modes...', () async {
        loadLevel(1, demo: true);
      }),
    ];

    for (int i = 0; i < steps.length; i++) {
      onLoadProgress?.call((i + 0.25) / steps.length, steps[i].$1);
      await steps[i].$2();
      onLoadProgress?.call((i + 1.0) / steps.length, steps[i].$1);
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }

    assetsLoaded = true;
    onLoadProgress?.call(1.0, 'Welcome to Hari\'s Mario!');
    onAssetsReady?.call();
  }

  Future<void> _ensureBg(int worldIdx) async {
    if (bgImages.containsKey(worldIdx)) return;
    try {
      bgImages[worldIdx] = await images.load('bg_$worldIdx.jpg');
    } catch (_) {}
  }

  void clearInputs() {
    inLeft = false;
    inRight = false;
    inDown = false;
    inJumpHeld = false;
    inJumpPressed = false;
    inBoostHeld = false;
    inBombPressed = false;
  }

  void _haptic(String kind) {
    if (!save.haptics) return;
    switch (kind) {
      case 'heavy':
        HapticFeedback.heavyImpact();
        break;
      case 'medium':
        HapticFeedback.mediumImpact();
        break;
      default:
        HapticFeedback.lightImpact();
    }
  }

  void _addShake(double amount) {
    if (save.screenShake) _shake = max(_shake, amount);
  }

  void loadLevel(int num, {bool demo = false, GameMode newMode = GameMode.story, int wave = 1, bool preserveEndlessRun = false}) {
    clearInputs();
    mode = newMode;
    endlessWave = wave;
    final actualNum = newMode == GameMode.endless
        ? (((wave - 1) % 10) * 10 + ((wave * 3) % 9) + 1)
        : num;
    level = buildLevel(actualNum);
    theme = kWorldThemes[level.worldIdx];
    _ensureBg(level.worldIdx);
    isDemo = demo;
    isPlaying = !demo;
    _runTime = 0;
    _lvlCoins = 0;
    _lvlChests = 0;
    _lvlStars = [false, false, false];
    _combo = 0;
    _comboTimer = 0;
    _shake = 0;
    _hitstop = 0;
    _flash = 0;
    _acc = 0;
    _deathTimer = 0;
    _wallSlideDir = 0;
    _skidding = false;
    _ridingLift = null;
    _cpLit = false;
    _bossDefeated = false;
    _crumbles.clear();
    _bumps.clear();
    _parts.clear();
    _popCoins.clear();
    _bombsLive.clear();
    _bossProjs.clear();
    _bossBolts.clear();
    _pops.clear();
    _ghosts.clear();

    final hero = activeHero;
    _maxBombs = max(6, hero.startBombs + 2);
    if (!preserveEndlessRun) {
      _shield = hero.startShield;
      _bombs = hero.startBombs;
      _accelTime = 0;
    } else {
      _bombs = min(_maxBombs, _bombs + 1);
    }
    _bombRegen = 0;
    _bombCd = 0;
    _boostRamp = 0;
    _airDashCd = 0;
    _airDashReady = true;
    _prevBoostHeld = false;

    _px = level.spawnC * kTile;
    _py = level.spawnR * kTile;
    _respX = _px;
    _respY = _py;
    _lumaX = _px - 38;
    _lumaY = _py - 72;
    _lumaJoy = 0;
    _pvx = 0;
    _pvy = 0;
    _facing = 1;
    _grounded = false;
    _dead = false;
    _slamming = false;
    _dashTimer = 0;
    _invuln = 0;
    _coyote = 0;
    _jumpBuf = 0;
    _sqX = 1;
    _sqY = 1;
    _stridePhase = 0;
    _stepDustTimer = 0;
    _jumpsLeft = 1;

    _coins
      ..clear()
      ..addAll(level.coins.asMap().entries.map((e) => _Coin(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key * 0.45)));
    _stars
      ..clear()
      ..addAll(level.stars.asMap().entries.map((e) => _StarItem(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key, e.key * 1.1)));
    _chests
      ..clear()
      ..addAll(level.chests.map((c) => _Chest(c.tier, c.c * kTile + kTile / 2, (c.r + 1) * kTile)));

    // Difficulty scales gently by level + mode + user Difficulty setting!
    final diffMul = 0.85 + level.difficultyFactor * 0.30 + (save.difficulty - 1) * 0.12 + (mode == GameMode.endless ? min(0.35, (wave - 1) * 0.04) : 0);
    _enemies
      ..clear()
      ..addAll(level.enemies.map((e) {
        final baseSpd = e.type == 'beetle' ? 48.0 : e.type == 'bat' ? 46.0 : 38.0;
        final spd = baseSpd * diffMul.clamp(0.75, 1.35);
        return _Enemy(
          e.type,
          e.c * kTile + kTile / 2,
          e.r * kTile + kTile,
          e.r * kTile + kTile / 2,
          e.c.isEven ? spd : -spd,
          e.left * kTile,
          e.right * kTile + kTile,
          e.type == 'beetle' ? 48 : 42,
          e.type == 'bat' ? 32 : 44,
          _rng.nextDouble() * pi * 2,
        );
      }));

    _lifts
      ..clear()
      ..addAll(level.movingPlatforms.asMap().entries.map((e) => _MovingPlat(
            e.value.c * kTile, e.value.r * kTile, e.value.w * kTile, e.value.vertical, e.value.amp * kTile, e.value.speed * 0.65, e.key * 1.4)));

    _firebars
      ..clear()
      ..addAll(level.firebars.map((f) => _Firebar(
            f.c * kTile + kTile / 2,
            f.r * kTile + kTile / 2,
            f.orbs,
            f.speed,
            f.phase,
          )));

    if (level.boss != null) {
      final b = level.boss!;
      _boss = _BossState(
        b.c * kTile,
        (b.r + 1) * kTile,
        b.hp + (save.difficulty == 2 ? 1 : 0),
        (58.0 + level.worldIdx * 2.8) * (save.difficulty == 0 ? 0.88 : 1.0),
        b.minCol * kTile + 52,
        b.maxCol * kTile - 52,
        max(2.5, 3.8 - level.worldIdx * 0.1),
      );
    } else {
      _boss = null;
    }

    final dotCount = save.highParticles ? 26 : 8;
    _ambient
      ..clear()
      ..addAll(List.generate(
        dotCount,
        (_) => _AmbientDot(
          _rng.nextDouble() * level.cols * kTile,
          _rng.nextDouble() * kLevelRows * kTile,
          2.0 + _rng.nextDouble() * 3.5,
          12 + _rng.nextDouble() * 18,
          _rng.nextDouble() * pi * 2,
        ),
      ));

    _camX = max(0, _px - _viewW * 0.35);
    _camY = max(0, kLevelRows * kTile - _viewH);

    if (!demo) {
      if (mode != GameMode.endless || wave == 1) {
        _lives = save.startingLives;
        _score = 0;
        _runKills = 0;
      }
      audio.startMusic();
      _emitHud();
    }
  }

  void resumeGame() {
    if (isDemo) return;
    clearInputs();
    isPlaying = true;
    audio.startMusic();
  }

  void pauseGame() {
    clearInputs();
    isPlaying = false;
    audio.stopMusic();
  }

  void pressJump() { inJumpHeld = true; inJumpPressed = true; }
  void releaseJump() => inJumpHeld = false;
  void pressDash() { inBoostHeld = true; }
  void releaseDash() => inBoostHeld = false;
  void pressBomb() => inBombPressed = true;

  bool _isSolid(int c, int r) {
    if (c < 0 || c >= level.cols) return true;
    if (r < 0 || r >= kLevelRows) return false;
    final ch = level.grid[r][c];
    if (ch == 'X' && (_crumbles['$c,$r']?.broken ?? false)) return false;
    return kSolidTiles.contains(ch);
  }

  void _burst(double x, double y, Color col, int n, {double spd = 200, double grav = 400}) {
    final count = save.highParticles ? n : max(3, n ~/ 2);
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = spd * (0.35 + _rng.nextDouble() * 0.75);
      _parts.add(_Particle(x, y, cos(a) * sp, sin(a) * sp - 75, 2.8 + _rng.nextDouble() * 4.0, 0.30 + _rng.nextDouble() * 0.32, grav, col));
    }
  }

  void _dust(double x, double y, int count, {double dirX = 0}) {
    if (!save.highParticles && count > 2) count = 2;
    for (int i = 0; i < count; i++) {
      _parts.add(_Particle(
        x + (_rng.nextDouble() - 0.5) * 14,
        y - 2,
        dirX * (22 + _rng.nextDouble() * 40) + (_rng.nextDouble() - 0.5) * 30,
        -16 - _rng.nextDouble() * 32,
        3.5 + _rng.nextDouble() * 3.8,
        0.28 + _rng.nextDouble() * 0.2,
        -25,
        const Color(0xBBFFFFFF),
      ));
    }
  }

  void _bumpCombo(int pts, double x, double y, String? label) {
    _combo = min(10, _combo + 1);
    _comboTimer = 3.2;
    final mult = (_combo >= 5 ? 2 : 1) * (save.difficulty == 2 ? 1.5 : 1.0);
    _score += (pts * mult * min(5, (_combo / 2).ceil())).round();
    _lumaJoy = 0.45;
    if (label != null) {
      _pops.add(_Popup(x, y, _combo >= 2 ? '$label x$_combo' : label, _combo >= 5 ? const Color(0xFFFDE047) : Colors.white, scale: _combo >= 5 ? 1.18 : 1.0));
    }
  }

  void _throwBomb() {
    if (_bombs <= 0 || _bombCd > 0) return;
    _bombs--;
    _bombCd = 0.35;
    save.bombsThrown++;
    final turbo = _dashTimer > 0 || _boostRamp > 0.45;
    final vx = _facing * (turbo ? 385.0 : 255.0) + _pvx * 0.35;
    final vy = turbo ? -260.0 : -340.0;
    _bombsLive.add(_BombProj(_px + _facing * 20, _py - 32, vx, vy, turbo: turbo));
    audio.playSfx('bomb_throw', volume: 0.6);
    _haptic('light');
    if (turbo) {
      _pops.add(_Popup(_px, _py - 64, 'TURBO BOMB!', const Color(0xFFFB923C), scale: 1.15));
    }
  }

  void _explodeBomb(double x, double y, bool turbo) {
    final hero = activeHero;
    final perkMul = hero.id == 'blazefox' ? 1.22 : (hero.id == 'novapaladin' ? 1.20 : 1.0);
    final radius = (turbo ? 145.0 : 108.0) * perkMul;
    _addShake(turbo ? 10 : 7.5);
    _flash = max(_flash, turbo ? 0.24 : 0.14);
    audio.playSfx('bomb_boom', volume: 0.72);
    _haptic('heavy');
    _burst(x, y, const Color(0xFFF97316), 20, spd: 260, grav: 240);
    _burst(x, y, const Color(0xFFFDE047), 12, spd: 190, grav: 120);

    // Destroy nearby crates & cracked bomb walls ('K')!
    final c0 = max(0, ((x - radius) / kTile).floor());
    final c1 = min(level.cols - 1, ((x + radius) / kTile).floor());
    final r0 = max(0, ((y - radius) / kTile).floor());
    final r1 = min(kLevelRows - 1, ((y + radius) / kTile).floor());
    for (int r = r0; r <= r1; r++) {
      for (int c = c0; c <= c1; c++) {
        final ch = level.grid[r][c];
        if (ch == 'C' || ch == 'K') {
          _breakCrate(c, r, bonus: ch == 'K' ? 5 : 2);
        }
      }
    }

    // Blast nearby enemies!
    for (final e in _enemies) {
      if (e.alive && hypot(e.x - x, e.y - 20 - y) < radius) {
        _defeatEnemy(e);
      }
    }

    // Open any nearby Treasure Chest!
    for (final ch in _chests) {
      if (!ch.opened && hypot(ch.x - x, ch.y - 18 - y) < radius * 0.8) {
        _openChest(ch);
      }
    }

    // Damage Boss Titan!
    if (_boss != null && _boss!.alive && _boss!.hurtTimer <= 0) {
      final b = _boss!;
      if (hypot(b.x - x, b.y - b.h / 2 - y) < radius + 36) {
        _hitBoss(turbo ? 2 : 1);
      }
    }
  }

  void _openChest(_Chest ch) {
    if (ch.opened) return;
    ch.opened = true;
    _lvlChests++;
    save.chestsOpened++;
    audio.playSfx('chest', volume: 0.72);
    _haptic('medium');
    _flash = max(_flash, 0.22);

    if (ch.tier == 'wood') {
      save.coins += 15; _lvlCoins += 15;
      _bombs = min(_maxBombs, _bombs + 1);
      _burst(ch.x, ch.y - 20, const Color(0xFFFDE047), 16, spd: 220);
      _pops.add(_Popup(ch.x, ch.y - 54, '+15 COINS  +1 BOMB', const Color(0xFFFDE047), scale: 1.05));
    } else if (ch.tier == 'silver') {
      save.coins += 30; _lvlCoins += 30;
      _bombs = min(_maxBombs, _bombs + 2);
      _shield = true;
      _accelTime = max(_accelTime, 14.0);
      audio.playSfx('shield', volume: 0.55);
      _burst(ch.x, ch.y - 20, const Color(0xFF7DD3FC), 24, spd: 250);
      _pops.add(_Popup(ch.x, ch.y - 58, 'ACCELERATOR! +SHIELD', const Color(0xFF7DD3FC), scale: 1.15));
    } else {
      // Royal Golden Chest!
      save.coins += 60; _lvlCoins += 60;
      _bombs = _maxBombs;
      _shield = true;
      _accelTime = max(_accelTime, 22.0);
      _score += 500;
      audio.playSfx('star', volume: 0.72);
      _burst(ch.x, ch.y - 20, const Color(0xFFFDE047), 32, spd: 290);
      _pops.add(_Popup(ch.x, ch.y - 64, 'ROYAL CHEST! +60 & BOOST', const Color(0xFFFEF08A), scale: 1.25));
    }
    _emitHud();
  }

  void _hitBoss(int dmg) {
    final b = _boss!;
    b.hp = max(0, b.hp - dmg);
    b.hurtTimer = 1.05;
    b.sx = 1.28; b.sy = 0.74;
    _hitstop = 0.05;
    _addShake(9);
    audio.playSfx('slam', volume: 0.68);
    _haptic('heavy');
    _burst(b.x, b.y - b.h / 2, const Color(0xFFFBBF24), 22, spd: 280, grav: 240);
    _bumpCombo(250 * dmg, b.x, b.y - b.h - 24, b.hp <= 0 ? 'TITAN KO!' : 'SMASH!');
    if (b.hp <= 0) {
      b.alive = false;
      _bossDefeated = true;
      _bossProjs.clear();
      _bossBolts.clear();
      _runKills++;
      save.enemiesDefeated++;
      _flash = 0.42;
      _score += 1500;
      save.coins += 50;
      if (mode == GameMode.endless) {
        if (_runKills > save.endlessBestKills) save.endlessBestKills = _runKills;
        if (_score > save.endlessBestScore) save.endlessBestScore = _score;
      }
      audio.playSfx('star', volume: 0.75);
      _pops.add(_Popup(b.x, b.y - 102, 'PORTAL OPEN! +50', const Color(0xFFFDE047), scale: 1.4));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final cdt = dt.clamp(0.0, 0.045);
    if (cdt > 0) _fpsSmooth = _fpsSmooth * 0.92 + (1.0 / cdt) * 0.08;
    _time += cdt;

    if (size.y > 0) {
      _scale = size.y / (11.6 * kTile);
      _viewW = size.x / _scale;
      _viewH = size.y / _scale;
    }

    final totalH = kLevelRows * kTile;
    for (final a in _ambient) {
      a.phase += cdt * 1.4;
      if (level.worldIdx == 3) {
        a.y += a.spd * cdt;
        a.x += sin(a.phase) * 14 * cdt;
        if (a.y > totalH) a.y = -10;
      } else {
        a.y -= a.spd * 0.55 * cdt;
        a.x += cos(a.phase) * 12 * cdt;
        if (a.y < -10) a.y = totalH + 10;
      }
    }

    if (isDemo) {
      final maxPan = max(0.0, level.cols * kTile - _viewW);
      _camX = maxPan > 0 ? (sin(_time * 0.08) * 0.5 + 0.5) * min(maxPan, 420.0) : 0;
      _camY = max(0.0, totalH - _viewH);
      return;
    }

    if (!isPlaying) return;
    if (_hitstop > 0) { _hitstop -= cdt; return; }

    _runTime += cdt;
    if (mode == GameMode.timeAttack && _runTime >= level.timeLimit) {
      _killPlayer(ignoreShield: true);
      return;
    }

    _shake = max(0, _shake - cdt * 24);
    _flash = max(0, _flash - cdt * 2.4);
    _lumaJoy = max(0, _lumaJoy - cdt);
    _bombCd = max(0, _bombCd - cdt);
    if (_accelTime > 0) _accelTime = max(0, _accelTime - cdt);
    if (_comboTimer > 0) {
      _comboTimer -= cdt;
      if (_comboTimer <= 0) _combo = 0;
    }

    // Gentle passive bomb regeneration up to 3 so players are never stuck without bombs
    if (_bombs < 3) {
      _bombRegen += cdt;
      if (_bombRegen >= 9.0) {
        _bombRegen = 0;
        _bombs++;
      }
    }

    const step = 1 / 120;
    _acc = min(_acc + cdt, step * 5); // Prevent speed teleport bursts on dropped mobile frames!
    while (_acc >= step) {
      _stepPhysics(step);
      _acc -= step;
    }

    // Lively hero-specific ambient trail particles (zero static sticker feel!)
    final h = activeHero;
    final moving = _pvx.abs() > 35 || !_grounded;
    if (moving && save.highParticles && _rng.nextDouble() < (_boostRamp > 0.35 ? 0.50 : 0.22)) {
      switch (h.id) {
        case 'blazefox':
          _parts.add(_Particle(_px - _facing * 16, _py - 20 - _rng.nextDouble() * 14, -_facing * 26, -18 - _rng.nextDouble() * 20, 3.0, 0.28, -20, const Color(0xCCFB923C)));
          break;
        case 'voltcat':
          _parts.add(_Particle(_px - _facing * 12 + (_rng.nextDouble() - 0.5) * 18, _py - 12 - _rng.nextDouble() * 26, (_rng.nextDouble() - 0.5) * 45, -15, 2.4, 0.20, 0, const Color(0xEEFEF08A)));
          break;
        case 'frostcub':
          _parts.add(_Particle(_px - _facing * 14 + (_rng.nextDouble() - 0.5) * 16, _py - 18 - _rng.nextDouble() * 20, -_facing * 14, 10 + _rng.nextDouble() * 18, 2.6, 0.36, 40, const Color(0xCCBAE6FD)));
          break;
        case 'terrafrog':
          _parts.add(_Particle(_px + _facing * 8, _py - 26 + sin(_time * 8) * 6, (_rng.nextDouble() - 0.5) * 16, -18 - _rng.nextDouble() * 14, 2.6, 0.38, -15, const Color(0xCC86EFAC)));
          break;
        case 'emberdragon':
          _parts.add(_Particle(_px - _facing * 18, _py - 28, -_facing * 32, -10 + (_rng.nextDouble() - 0.5) * 20, 3.2, 0.30, -30, const Color(0xCC2DD4BF)));
          break;
        case 'novapaladin':
          _parts.add(_Particle(_px - _facing * 18, _py - 22 - _rng.nextDouble() * 24, -_facing * 18, -12, 2.6, 0.38, -10, const Color(0xEEFDE047)));
          break;
        case 'luma':
          _parts.add(_Particle(_px - _facing * 10, _py - 26 + (_rng.nextDouble() - 0.5) * 16, (_rng.nextDouble() - 0.5) * 20, -14, 2.2, 0.34, -10, const Color(0xCC7DD3FC)));
          break;
      }
    }

    // Update companion Luma
    if (h.id != 'luma') {
      final tx = _px - _facing * 42;
      final ty = _py - 78 + sin(_time * 4.0) * 8;
      _lumaX += (tx - _lumaX) * min(1, cdt * 5.0);
      _lumaY += (ty - _lumaY) * min(1, cdt * 4.6);
      if (save.highParticles && _rng.nextDouble() < 0.12) {
        _parts.add(_Particle(_lumaX, _lumaY, (_rng.nextDouble() - 0.5) * 18, -10 - _rng.nextDouble() * 14, 2.0, 0.34, -10, const Color(0xCC7DD3FC)));
      }
    }

    // Update Chest opening animation
    for (final ch in _chests) {
      if (ch.opened && ch.openAnim < 1.0) ch.openAnim = min(1.0, ch.openAnim + cdt * 4.5);
    }

    // Update Solar Bomb projectiles (Mario-like bouncing parabolic arc!)
    for (int i = _bombsLive.length - 1; i >= 0; i--) {
      final b = _bombsLive[i];
      b.fuse -= cdt;
      b.vy += 980 * cdt;
      b.x += b.vx * cdt;
      b.y += b.vy * cdt;

      // Floor bounce
      final bc = (b.x / kTile).floor();
      final br = ((b.y + 10) / kTile).floor();
      if (_isSolid(bc, br) && b.vy > 0) {
        b.y = br * kTile - 10;
        b.vy = -b.vy.abs() * 0.52;
        b.vx *= 0.88;
        final ch = br >= 0 && br < kLevelRows && bc >= 0 && bc < level.cols ? level.grid[br][bc] : '.';
        if (ch == 'C' || ch == 'K') {
          _explodeBomb(b.x, b.y, b.turbo);
          _bombsLive.removeAt(i);
          continue;
        }
      }
      // Wall hit explodes instantly!
      final wc = ((b.x + b.vx.sign * 10) / kTile).floor();
      final wr = (b.y / kTile).floor();
      if (_isSolid(wc, wr)) {
        _explodeBomb(b.x, b.y, b.turbo);
        _bombsLive.removeAt(i);
        continue;
      }
      // Enemy or Boss direct hit explodes instantly!
      bool hitTarget = false;
      for (final e in _enemies) {
        if (e.alive && hypot(e.x - b.x, e.y - 20 - b.y) < 34) {
          hitTarget = true;
          break;
        }
      }
      if (!hitTarget && _boss != null && _boss!.alive && hypot(_boss!.x - b.x, _boss!.y - 50 - b.y) < 58) {
        hitTarget = true;
      }
      if (hitTarget || b.fuse <= 0) {
        _explodeBomb(b.x, b.y, b.turbo);
        _bombsLive.removeAt(i);
        continue;
      }
      if (save.highParticles && _rng.nextDouble() < 0.45) {
        _parts.add(_Particle(b.x, b.y - 10, (_rng.nextDouble() - 0.5) * 40, -40 - _rng.nextDouble() * 30, 2.6, 0.22, 60, b.turbo ? const Color(0xFFFB923C) : const Color(0xFFFDE047)));
      }
    }

    for (int i = _parts.length - 1; i >= 0; i--) {
      final pt = _parts[i];
      pt.life -= cdt;
      if (pt.life <= 0) { _parts.removeAt(i); continue; }
      pt.vy += pt.grav * cdt;
      pt.x += pt.vx * cdt;
      pt.y += pt.vy * cdt;
    }
    for (int i = _popCoins.length - 1; i >= 0; i--) {
      final pc = _popCoins[i];
      pc.life -= cdt;
      pc.vy += 1050 * cdt;
      pc.y += pc.vy * cdt;
      if (pc.life <= 0) _popCoins.removeAt(i);
    }
    for (int i = _pops.length - 1; i >= 0; i--) {
      final pp = _pops[i];
      pp.life -= cdt;
      pp.y -= 38 * cdt;
      if (pp.life <= 0) _pops.removeAt(i);
    }
    for (int i = _ghosts.length - 1; i >= 0; i--) {
      _ghosts[i].life -= cdt;
      if (_ghosts[i].life <= 0) _ghosts.removeAt(i);
    }

    // Crisp, responsive Mario camera damping
    final targetX = (_px + _facing * 72 + _pvx * 0.18 - _viewW * 0.38).clamp(0.0, max(0.0, level.cols * kTile - _viewW));
    _camX += (targetX - _camX) * min(1, cdt * 6.5);
    final floorY = max(0.0, totalH - _viewH);
    final targetY = (_py - _viewH * 0.62).clamp(0.0, floorY);
    _camY += (targetY - _camY) * min(1, cdt * 5.4);

    _hudTick += cdt;
    if (_hudTick >= 0.08) {
      _hudTick = 0;
      _emitHud();
    }
  }

  void _stepPhysics(double dt) {
    final hero = activeHero;
    final gScale = theme.gravityScale * hero.gravityMul;
    final fScale = hero.id == 'frostcub' ? max(1.0, theme.frictionScale) : theme.frictionScale;
    final userSpd = save.speedScale;

    for (final mp in _lifts) {
      final ox = mp.x, oy = mp.y;
      mp.phase += dt * mp.speed;
      if (mp.vertical) {
        mp.y = mp.baseY + sin(mp.phase) * mp.amp;
      } else {
        mp.x = mp.baseX + sin(mp.phase) * mp.amp;
      }
      mp.dx = mp.x - ox;
      mp.dy = mp.y - oy;
      if (_ridingLift == mp && _grounded && !_dead) {
        final hw = _pw / 2;
        if (_px + hw > mp.x && _px - hw < mp.x + mp.w) {
          _px += mp.dx;
          _py = mp.y;
        } else {
          _ridingLift = null;
        }
      }
    }

    for (final f in _firebars) {
      f.phase += dt * f.speed;
    }

    _crumbles.removeWhere((k, st) {
      if (!st.broken) {
        st.timer -= dt;
        if (st.timer <= 0) {
          st.broken = true;
          final parts = k.split(',');
          _burst(int.parse(parts[0]) * kTile + kTile / 2, int.parse(parts[1]) * kTile + kTile / 2, const Color(0xFFD69A6C), 10);
        }
      } else {
        st.respawn -= dt;
        if (st.respawn <= 0) return true;
      }
      return false;
    });

    _bumps.updateAll((k, v) => v - dt * 50);
    _bumps.removeWhere((k, v) => v <= 0);

    if (_dead) {
      _deathTimer -= dt;
      _pvy += 1480 * dt;
      _py += _pvy * dt;
      if (_deathTimer <= 0) {
        _lives--;
        if (_lives <= 0) {
          isPlaying = false;
          audio.stopMusic();
          if (mode == GameMode.endless) {
            if (endlessWave > save.endlessBest) save.endlessBest = endlessWave;
            if (_score > save.endlessBestScore) save.endlessBestScore = _score;
            if (_runKills > save.endlessBestKills) save.endlessBestKills = _runKills;
            save.totalScore += _score;
            save.persist();
          }
          onGameOver();
        } else {
          _px = _respX; _py = _respY; _pvx = 0; _pvy = 0;
          _lumaX = _px - 38; _lumaY = _py - 72;
          _dead = false; _invuln = 2.0; _combo = 0; _comboTimer = 0; _boostRamp = 0;
        }
      }
      return;
    }

    _coyote = max(0, _coyote - dt);
    _jumpBuf = max(0, _jumpBuf - dt);
    _invuln = max(0, _invuln - dt);
    _airDashCd = max(0, _airDashCd - dt);

    final boostJustPressed = inBoostHeld && !_prevBoostHeld;
    _prevBoostHeld = inBoostHeld;

    if (inJumpPressed) { _jumpBuf = 0.18; inJumpPressed = false; }
    if (inBombPressed) { inBombPressed = false; _throwBomb(); }

    final dir = (inRight ? 1.0 : 0.0) - (inLeft ? 1.0 : 0.0);
    final hw = _pw / 2;

    // Detect touching solid wall on left or right (for Mario Wall-Slide & Wall-Jump climbing!)
    final midR1 = ((_py - _ph + 8) / kTile).floor();
    final midR2 = ((_py - 8) / kTile).floor();
    final wallLeft = _isSolid(((_px - hw - 3) / kTile).floor(), midR1) || _isSolid(((_px - hw - 3) / kTile).floor(), midR2);
    final wallRight = _isSolid(((_px + hw + 3) / kTile).floor(), midR1) || _isSolid(((_px + hw + 3) / kTile).floor(), midR2);
    final wallDir = (!_grounded && wallRight && !wallLeft)
        ? 1.0
        : (!_grounded && wallLeft && !wallRight)
            ? -1.0
            : 0.0;

    if (_grounded || wallDir != 0) _airDashReady = true;

    // Quick Air-Dash perk ONLY for Volt Cat & Luma (keeps standard Mario sprint calm for everyone else!)
    if (boostJustPressed && !_grounded && _airDashReady && _airDashCd <= 0 && (hero.id == 'voltcat' || hero.id == 'luma')) {
      _dashTimer = 0.16;
      _airDashCd = 1.05;
      _airDashReady = false;
      _slamming = false;
      final d = dir != 0 ? dir : _facing;
      _facing = d;
      _pvx = d * (375.0 * userSpd * hero.speedMul);
      _pvy = min(_pvy, 0.0) * 0.12;
      audio.playSfx('dash', volume: 0.55);
      _haptic('light');
      _burst(_px, _py - 28, hero.glow, 10, spd: 180, grav: 40);
      _pops.add(_Popup(_px, _py - 60, 'AIR DASH!', hero.glow, scale: 1.05));
    }

    // --- PROPER, CALM, CONTROLLED MARIO WALK + SMOOTH SPRINT + CHEST HYPER ---
    // Normal Walk: 148 px/s (~2.7 tiles/s) with gentle progressive accel so quick taps give surgical nudges!
    // Hold RUN / SPRINT anytime: smooth ramp 148 -> 235 px/s (NO explosive rocket launch!).
    // Accelerator Boots from Silver/Gold chests: smooth ramp -> 285 px/s!
    final sprinting = inBoostHeld && dir != 0;
    final hasAccel = _accelTime > 0;
    if (sprinting) {
      final rampRate = (hasAccel ? 2.0 : 1.7) * (hero.id == 'blazefox' ? 1.35 : 1.0);
      _boostRamp = min(1.0, _boostRamp + dt * rampRate);
    } else {
      _boostRamp = max(0.0, _boostRamp - dt * 2.8);
    }
    final easedSprint = _boostRamp * _boostRamp * (3 - 2 * _boostRamp);
    final baseWalk = 148.0 * userSpd * hero.speedMul;
    final sprintTop = (hasAccel ? 285.0 : 235.0) * userSpd * hero.speedMul;
    final targetMaxSpd = baseWalk + (sprintTop - baseWalk) * easedSprint;

    _skidding = false;
    _wallSlideDir = 0;

    if (_dashTimer > 0) {
      _dashTimer -= dt;
      _pvx *= (1.0 - dt * 2.0);
      if (save.highParticles && _rng.nextDouble() < 0.65) _ghosts.add(_Ghost(_px, _py, _facing));
    } else {
      // Progressive, forgiving Mario acceleration (never shoots off instantly!)
      final accel = _grounded ? 460.0 * (0.72 + 0.28 * fScale) : 390.0;
      final decel = _grounded ? 980.0 * fScale : 420.0;
      final turnBrake = _grounded ? 1380.0 * fScale : 820.0;

      if (dir != 0) {
        _facing = dir;
        final turning = _pvx != 0 && _pvx.sign != dir;
        if (turning && _grounded && _pvx.abs() > 75) {
          _skidding = true;
          if (_rng.nextDouble() < 0.36) _dust(_px - dir * 8, _py, 1, dirX: -dir);
        }
        _pvx += dir * (turning ? turnBrake : accel) * dt;
        // Strict speed cap invariant so speed can NEVER spike uncontrollably!
        if (_pvx.abs() > targetMaxSpd) {
          final excess = _pvx.abs() - targetMaxSpd;
          _pvx = _pvx.sign * (targetMaxSpd + max(0.0, excess - decel * dt));
        }
        if (sprinting && _grounded && _pvx.abs() > 165 && save.highParticles && _rng.nextDouble() < 0.28) {
          _dust(_px - dir * 14, _py, 1, dirX: -dir);
        }
      } else {
        if (_pvx.abs() <= decel * dt) {
          _pvx = 0;
        } else {
          _pvx -= _pvx.sign * decel * dt;
        }
      }
    }

    // Crisp Mario variable jump + Sprint Jump bonus + Wall-Jump + Double Jump!
    final frogBoost = hero.id == 'terrafrog' ? 36.0 : 0.0;
    final sprintJumpBonus = _boostRamp * (hasAccel ? 50.0 : 28.0);
    if (_jumpBuf > 0) {
      if (_coyote > 0) {
        _pvy = -(675.0 + sprintJumpBonus + frogBoost);
        _grounded = false; _coyote = 0; _jumpBuf = 0; _slamming = false; _jumpsLeft = 1;
        _sqX = 0.78; _sqY = 1.26;
        audio.playSfx('jump', volume: 0.48);
        _haptic('light');
        _dust(_px, _py, 4);
      } else if (wallDir != 0 && !_grounded) {
        // Smooth Mario Wall-Jump! Pushes cleanly up & away for climbing tall walls/pipes!
        _pvy = -(650.0 + (hero.id == 'terrafrog' ? 28.0 : 0.0));
        _pvx = -wallDir * (195.0 * userSpd);
        _facing = -wallDir;
        _jumpBuf = 0; _slamming = false; _jumpsLeft = 1;
        _sqX = 0.76; _sqY = 1.28;
        audio.playSfx('jump', volume: 0.5);
        _haptic('light');
        _dust(_px + wallDir * hw, _py - 20, 4, dirX: -wallDir);
      } else if (_jumpsLeft > 0) {
        _pvy = -(615.0 + sprintJumpBonus * 0.5 + (hero.id == 'terrafrog' ? 34.0 : 0.0));
        _jumpsLeft--; _jumpBuf = 0; _slamming = false;
        _sqX = 0.76; _sqY = 1.28;
        audio.playSfx('djump', volume: 0.48);
        _haptic('light');
        _burst(_px, _py - 4, hero.glow, 8, spd: 130, grav: 60);
      }
    }

    if (inDown && !_grounded && !_slamming && _pvy > -120 && _dashTimer <= 0) {
      _slamming = true; _pvy = 760; _pvx *= 0.25;
      _sqX = 0.78; _sqY = 1.26;
      audio.playSfx('dash', volume: 0.4);
    }

    if (_dashTimer <= 0 && !_slamming) {
      final wallSliding = wallDir != 0 && dir == wallDir && _pvy > 0;
      if (wallSliding) _wallSlideDir = wallDir;
      double g = 1540.0;
      if (_pvy < 0) {
        if (!inJumpHeld && _pvy < -140) {
          g = 2350.0;
        } else if (_pvy.abs() < 90) {
          g = 740.0;
        } else {
          g = 1100.0;
        }
      } else if (_pvy.abs() < 90) {
        g = 740.0;
      }
      // Floaty wings / starlight glide perk for Ember Dragon & Luma while holding JUMP!
      final gliding = !wallSliding && _pvy > 0 && inJumpHeld && (hero.id == 'emberdragon' || hero.id == 'luma');
      final maxFall = wallSliding
          ? 165.0
          : gliding
              ? (hero.id == 'luma' ? 185.0 : 215.0)
              : 660.0;
      _pvy = min(maxFall, _pvy + g * gScale * dt);
      if (wallSliding && save.highParticles && _rng.nextDouble() < 0.18) {
        _dust(_px + wallDir * hw, _py - 16, 1, dirX: -wallDir);
      }
      if (gliding && save.highParticles && _rng.nextDouble() < 0.16) {
        _parts.add(_Particle(_px + (_rng.nextDouble() - 0.5) * 24, _py - 18, (_rng.nextDouble() - 0.5) * 20, 12, 2.4, 0.28, 10, hero.glow));
      }
    }

    // Move X
    _px += _pvx * dt;
    _px = _px.clamp(hw, level.cols * kTile - hw);
    final topR = ((_py - _ph + 5) / kTile).floor();
    final botR = ((_py - 5) / kTile).floor();
    if (_pvx > 0) {
      final rc = ((_px + hw) / kTile).floor();
      for (int r = topR; r <= botR; r++) {
        if (_isSolid(rc, r)) {
          final inBounds = r >= 0 && r < kLevelRows && rc >= 0 && rc < level.cols;
          final ch = inBounds ? level.grid[r][rc] : 'G';
          if (inBounds && (_dashTimer > 0 || (_boostRamp > 0.65 && hasAccel)) && (ch == 'C' || ch == 'K')) {
            _breakCrate(rc, r, bonus: ch == 'K' ? 4 : 2);
            continue;
          }
          // Generous 20px pipe/ledge/stair lip hop so climbing never snags!
          final penY = _py - r * kTile;
          if (inBounds && penY > 0 && penY <= 20 && !_isSolid(rc, r - 1) && _pvy >= -280) {
            _py = r * kTile;
            _pvy = min(_pvy, 0);
            _grounded = true;
            _coyote = 0.16;
            _jumpsLeft = 1;
                    break;
          }
          _px = rc * kTile - hw - 0.01; _pvx = 0; break;
        }
      }
    } else if (_pvx < 0) {
      final lc = ((_px - hw) / kTile).floor();
      for (int r = topR; r <= botR; r++) {
        if (_isSolid(lc, r)) {
          final inBounds = r >= 0 && r < kLevelRows && lc >= 0 && lc < level.cols;
          final ch = inBounds ? level.grid[r][lc] : 'G';
          if (inBounds && (_dashTimer > 0 || (_boostRamp > 0.65 && hasAccel)) && (ch == 'C' || ch == 'K')) {
            _breakCrate(lc, r, bonus: ch == 'K' ? 4 : 2);
            continue;
          }
          final penY = _py - r * kTile;
          if (inBounds && penY > 0 && penY <= 20 && !_isSolid(lc, r - 1) && _pvy >= -280) {
            _py = r * kTile;
            _pvy = min(_pvy, 0);
            _grounded = true;
            _coyote = 0.16;
            _jumpsLeft = 1;
                    break;
          }
          _px = (lc + 1) * kTile + hw + 0.01; _pvx = 0; break;
        }
      }
    }

    // Move Y
    final wasG = _grounded;
    final prevY = _py;
    final prevRiding = _ridingLift;
    _grounded = false;
    _ridingLift = null;
    _py += _pvy * dt;
    final lc = ((_px - hw + 5) / kTile).floor();
    final rc = ((_px + hw - 5) / kTile).floor();

    if (_pvy >= 0) {
      final br = (_py / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, br)) {
          final inBounds = br >= 0 && br < kLevelRows && c >= 0 && c < level.cols;
          final ch = inBounds ? level.grid[br][c] : 'G';
          if (inBounds && _slamming && (ch == 'C' || ch == 'K')) {
            _breakCrate(c, br, bonus: ch == 'K' ? 4 : 2);
            _pvy = -240;
            continue;
          }
          _py = br * kTile;
          if (!wasG) {
            if (_slamming) {
              _addShake(7);
              audio.playSfx('slam', volume: 0.62);
              _haptic('heavy');
              _burst(_px, _py, const Color(0xFFFBBF24), 14, spd: 230, grav: 200);
              _dust(_px, _py, 5);
              for (final e in _enemies) {
                if (e.alive && hypot(e.x - _px, e.y - _py) < 140) _defeatEnemy(e);
              }
            } else if (_pvy > 160) {
              _sqX = 1.24; _sqY = 0.78;
              _dust(_px, _py, 3);
            }
          }
          _pvy = 0; _grounded = true; _coyote = 0.16; _jumpsLeft = 1; _slamming = false;
          if (ch == 'X') _crumbles.putIfAbsent('$c,$br', () => _Crumble());
          break;
        }
      }
      if (!_grounded) {
        for (final mp in _lifts) {
          if (_px + hw > mp.x && _px - hw < mp.x + mp.w && prevY <= mp.y + 12 && _py >= mp.y - 4) {
            _py = mp.y;
            if (prevRiding != mp) _px += mp.dx;
            _pvy = 0; _grounded = true;
            _ridingLift = mp;
            _coyote = 0.16; _jumpsLeft = 1; _slamming = false;
            break;
          }
        }
      }
    } else {
      final tr = ((_py - _ph) / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, tr)) {
          final inBounds = tr >= 0 && tr < kLevelRows && c >= 0 && c < level.cols;
          final overlapL = _px + hw - c * kTile;
          final overlapR = (c + 1) * kTile - (_px - hw);
          // Classic Mario 16px ceiling corner-correction so jumps glide past block edges!
          if (overlapL < 16 && !_isSolid(c - 1, tr)) { _px -= overlapL + 1; continue; }
          if (overlapR < 16 && !_isSolid(c + 1, tr)) { _px += overlapR + 1; continue; }

          final ch = inBounds ? level.grid[tr][c] : 'G';
          if (ch == 'Q') {
            level.grid[tr][c] = 'U';
            _bumps['$c,$tr'] = 11;
            save.coins += 3; _lvlCoins += 3;
            _popCoins.add(_PopCoin(c * kTile + kTile / 2, tr * kTile));
            audio.playSfx('coin', volume: 0.55);
            _burst(c * kTile + kTile / 2, tr * kTile, const Color(0xFFFDE047), 7);
            _bumpCombo(50, c * kTile + kTile / 2, tr * kTile - 24, '+3');
          } else if (ch == 'P') {
            level.grid[tr][c] = 'U';
            _bumps['$c,$tr'] = 11;
            if (!_shield) {
              _shield = true;
              audio.playSfx('shield', volume: 0.6);
              _pops.add(_Popup(c * kTile + kTile / 2, tr * kTile - 24, 'SHIELD!', const Color(0xFF4ADE80), scale: 1.2));
            } else {
              _bombs = min(_maxBombs, _bombs + 2);
              audio.playSfx('star', volume: 0.5);
              _pops.add(_Popup(c * kTile + kTile / 2, tr * kTile - 24, '+2 BOMBS!', const Color(0xFFFB923C), scale: 1.2));
            }
          } else if (ch == 'C' || ch == 'K') {
            _breakCrate(c, tr, bonus: ch == 'K' ? 4 : 2);
          } else if (inBounds) {
            _bumps['$c,$tr'] = 7;
          }
          _py = (tr + 1) * kTile + _ph; _pvy = 35; break;
        }
      }
      if (_py - _ph < 0) { _py = _ph; _pvy = 0; }
    }

    // Spring & Fair Inset Spikes
    final bc = (_px / kTile).floor();
    final br = ((_py - 10) / kTile).floor();
    if (br >= 0 && br < kLevelRows && bc >= 0 && bc < level.cols) {
      final ch = level.grid[br][bc];
      if (ch == 'S' && _pvy >= -40) {
        final frogSpring = hero.id == 'terrafrog' ? 85.0 : 0.0;
        _pvy = (_slamming ? -920 : -830) - frogSpring; _grounded = false; _slamming = false; _jumpsLeft = 1;
        _sqX = 0.8; _sqY = 1.24;
        audio.playSfx('spring', volume: 0.6);
        _haptic('medium');
        _burst(bc * kTile + kTile / 2, br * kTile + 18, const Color(0xFFFEF08A), 10);
        _bumpCombo(50, _px, _py - 56, 'BOING!');
      } else if (ch == '^' && _invuln <= 0) {
        final localX = _px - bc * kTile;
        final localY = _py - br * kTile;
        if (localX > 10 && localX < kTile - 10 && localY > 22) {
          _killPlayer();
        }
      }
    }

    if (level.hasLavaPits && _py > 14.05 * kTile) {
      _burst(_px, 13.7 * kTile, const Color(0xFFF97316), 18, spd: 260, grav: 320);
      _killPlayer(ignoreShield: true);
    } else if (_py > kLevelRows * kTile + 90) {
      _killPlayer(ignoreShield: true);
    }

    // Smooth stride bounce cycle + dust puffs
    _sqX += (1 - _sqX) * min(1, dt * 13);
    _sqY += (1 - _sqY) * min(1, dt * 13);
    if (_grounded && _pvx.abs() > 16) {
      _stridePhase += dt * (5.2 + _pvx.abs() * 0.036);
      _stepDustTimer -= dt;
      if (_stepDustTimer <= 0) {
        _stepDustTimer = max(0.18, 0.38 - _pvx.abs() * 0.0007);
        _dust(_px - _facing * 12, _py, 1, dirX: -_facing);
      }
    } else {
      _stridePhase = 0;
    }

    // Treasure Chest touch check!
    for (final ch in _chests) {
      if (!ch.opened && (_px - ch.x).abs() < 36 && (_py - ch.y).abs() < 52) {
        _openChest(ch);
      }
    }

    // Checkpoint
    if (level.checkpoint != null && !_cpLit) {
      final cx = level.checkpoint!.c * kTile + kTile / 2;
      final cy = (level.checkpoint!.r + 1) * kTile;
      if ((_px - cx).abs() < 42 && (_py - cy).abs() < 80) {
        _cpLit = true; _respX = cx; _respY = cy - 12;
        audio.playSfx('star', volume: 0.52);
        _haptic('medium');
        _burst(cx, cy - 48, const Color(0xFF5EEAD4), 14);
        _pops.add(_Popup(cx, cy - 80, 'CHECKPOINT!', const Color(0xFF5EEAD4), scale: 1.2));
      }
    }

    // Goal Portal
    if (!level.isBoss || _bossDefeated) {
      final gx = level.goalC * kTile;
      final gy = (level.goalR + 1) * kTile;
      if ((_px - gx).abs() < 48 && (_py - (gy - 48)).abs() < 84) {
        _completeLevel();
        return;
      }
    }

    // Coins (auto-magnet during Fever, Accelerator Boost, or Nova Paladin's Solar Aura!)
    final fever = _combo >= 5 || _boostRamp > 0.5 || hero.id == 'novapaladin';
    final mag = fever ? 150.0 : 34.0;
    for (final c in _coins) {
      if (c.collected) continue;
      c.phase += dt * 3.8;
      final dx = _px - c.x, dy = (_py - _ph / 2) - c.y;
      final d = hypot(dx, dy);
      if (d < mag && fever) {
        c.x += (dx / max(1, d)) * 380 * dt;
        c.y += (dy / max(1, d)) * 380 * dt;
      }
      if (d < 34) {
        c.collected = true; _lvlCoins++; save.coins++;
        audio.playSfx('coin', volume: 0.36);
        _bumpCombo(10, c.x, c.y - 12, null);
        _burst(c.x, c.y, const Color(0xFFFDE047), 4, spd: 110, grav: 120);
      }
    }

    // Stars
    for (final s in _stars) {
      if (s.collected) continue;
      s.phase += dt * 2.6;
      if (hypot(_px - s.x, (_py - _ph / 2) - s.y) < 42) {
        s.collected = true; _lvlStars[s.idx] = true; _score += 500;
        _flash = 0.2;
        audio.playSfx('star', volume: 0.62);
        _haptic('medium');
        _burst(s.x, s.y, const Color(0xFFFDE047), 16, spd: 230, grav: 140);
        _pops.add(_Popup(s.x, s.y - 24, 'SUN STAR!', const Color(0xFFFDE047), scale: 1.3));
      }
    }

    // Enemies
    for (final e in _enemies) {
      if (!e.alive) {
        if (e.squish > 0) e.squish -= dt;
        continue;
      }
      e.phase += dt * 3.0;
      if (e.type == 'bat') {
        e.x += e.vx * dt;
        e.y = e.baseY + sin(e.phase * 1.1) * 26;
        if (e.x < e.left || e.x > e.right) e.vx *= -1;
      } else {
        e.x += e.vx * dt;
        final aheadC = ((e.x + e.vx.sign * 18) / kTile).floor();
        final midR = ((e.y - 18) / kTile).floor();
        final floorR = ((e.y + 4) / kTile).floor();
        if (e.x < e.left || e.x > e.right || _isSolid(aheadC, midR) || !_isSolid(aheadC, floorR)) {
          e.vx *= -1;
        }
      }

      if ((_px - e.x).abs() < (_pw + e.w) * 0.42 && ((_py - _ph / 2) - (e.y - e.h / 2)).abs() < (_ph + e.h) * 0.42) {
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= e.y - e.h * 0.34;
        if (_dashTimer > 0 || _boostRamp > 0.72) {
          _defeatEnemy(e);
        } else if (stomp) {
          _pvy = inJumpHeld ? -620 : -490;
          _jumpsLeft = 1; _slamming = false;
          _sqX = 1.2; _sqY = 0.82;
          _defeatEnemy(e);
        } else if (_invuln <= 0) {
          _killPlayer();
        }
      }
    }

    // 10 Unique Biome Boss Titans & Signature Attack Powers!
    if (_boss != null && _boss!.alive) {
      final b = _boss!;
      final wi = level.worldIdx;
      b.phase += dt * 2.9;
      b.hurtTimer = max(0, b.hurtTimer - dt);
      b.sx += (1 - b.sx) * min(1, dt * 10);
      b.sy += (1 - b.sy) * min(1, dt * 10);
      if (b.chargeTimer > 0) {
        b.chargeTimer -= dt;
        if (save.highParticles && _rng.nextDouble() < 0.45) _dust(b.x, b.y, 1);
      }

      if (b.telegraph > 0) {
        b.telegraph -= dt;
        if (b.telegraph <= 0) {
          final aimDir = _px < b.x ? -1.0 : 1.0;
          if (wi == 1) {
            // W2 Canyon Titan: fast horizontal Dune Charge!
            b.vx = aimDir * (b.speed * 3.1);
            b.chargeTimer = 0.72;
            b.sx = 1.22; b.sy = 0.84;
            _pops.add(_Popup(b.x, b.y - 128, 'DUNE CHARGE!', const Color(0xFFFBBF24), scale: 1.0));
          } else {
            b.vy = wi == 3 || wi == 5 ? -590 : -520;
            b.grounded = false;
            b.vx = aimDir * b.speed * (wi == 9 ? 1.85 : 1.35);
            b.sx = 0.86; b.sy = 1.16;
          }
          if (wi == 2) {
            // W3 Crystal Warden: twin horizontal Prism Shards!
            _bossProjs.add(_BossProj('shard', b.x, b.y - 46, -210, 0, 12, 3.2, const Color(0xFF22D3EE)));
            _bossProjs.add(_BossProj('shard', b.x, b.y - 46, 210, 0, 12, 3.2, const Color(0xFF22D3EE)));
          } else if (wi == 4) {
            // W5 Storm Colossus: telegraphed Sky Bolt lightning strike!
            _bossBolts.add(_BossBolt(_px.clamp(3 * kTile, (level.cols - 3) * kTile)));
            _pops.add(_Popup(b.x, b.y - 128, 'SKY BOLT!', const Color(0xFFFDE047), scale: 1.0));
          } else if (wi == 6) {
            // W7 Tide Crusher: 2 bouncing coral Bubble Volley orbs!
            _bossProjs.add(_BossProj('bubble', b.x, b.y - 60, aimDir * 170, -290, 14, 3.6, const Color(0xFFFDA4AF), bounce: true));
            _bossProjs.add(_BossProj('bubble', b.x, b.y - 60, aimDir * 245, -360, 14, 3.6, const Color(0xFF2DD4BF), bounce: true));
          } else if (wi == 7) {
            // W8 Clockwork Rex: rolling brass Cogwheel!
            _bossProjs.add(_BossProj('gear', b.x, 12 * kTile - 18, aimDir * 225, 0, 16, 4.0, const Color(0xFFF59E0B)));
          } else if (wi == 8) {
            // W9 Inferno Lord: 2 bouncing Magma Fireballs!
            _bossProjs.add(_BossProj('magma', b.x, b.y - 64, aimDir * 190, -320, 13, 3.8, const Color(0xFFFB7185), bounce: true));
            _bossProjs.add(_BossProj('magma', b.x, b.y - 64, -aimDir * 150, -300, 13, 3.8, const Color(0xFFF97316), bounce: true));
          } else if (wi == 9) {
            // W10 Eclipse Sovereign: starlight Nova spread!
            _bossProjs.add(_BossProj('nova', b.x, b.y - 54, -225, -40, 13, 3.2, const Color(0xFFFEF08A)));
            _bossProjs.add(_BossProj('nova', b.x, b.y - 54, 225, -40, 13, 3.2, const Color(0xFFC084FC)));
            _bossBolts.add(_BossBolt(_px.clamp(3 * kTile, (level.cols - 3) * kTile)));
          }
        }
      } else {
        b.jumpTimer -= dt;
        if (b.grounded && b.jumpTimer <= 0) {
          b.telegraph = 0.72;
          b.jumpTimer = max(1.8, b.jumpCd - (b.hp <= 2 ? 0.45 : 0.0));
          b.vx *= 0.2;
        }
      }
      b.x += b.vx * dt;
      if (b.x < b.minX) { b.x = b.minX; b.vx = b.vx.abs(); }
      if (b.x > b.maxX) { b.x = b.maxX; b.vx = -b.vx.abs(); }
      b.vy += 1200 * dt; b.y += b.vy * dt;
      const floorY = 12 * kTile;
      if (b.y >= floorY) {
        if (!b.grounded) {
          _addShake(wi == 5 || wi == 8 ? 8 : 6);
          _dust(b.x, b.y, 6);
          // Landing ground shockwaves for W1 Grove, W4 Yeti, W6 Ruin, and W10 Eclipse!
          if (wi == 0 || wi == 3 || wi == 5 || wi == 9) {
            final spd = wi == 5 ? 235.0 : (wi == 3 ? 210.0 : 185.0);
            final col = wi == 3 ? const Color(0xFF7DD3FC) : (wi == 9 ? const Color(0xFFFDE047) : const Color(0xFF4ADE80));
            _bossProjs.add(_BossProj('wave', b.x - 24, floorY - 14, -spd, 0, 14, 2.8, col));
            _bossProjs.add(_BossProj('wave', b.x + 24, floorY - 14, spd, 0, 14, 2.8, col));
          }
        }
        b.y = floorY; b.vy = 0; b.grounded = true;
      }

      if ((_px - b.x).abs() < (_pw + b.w) * 0.40 && ((_py - _ph / 2) - (b.y - b.h / 2)).abs() < (_ph + b.h) * 0.42) {
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= b.y - b.h * 0.48;
        if (stomp && b.hurtTimer <= 0) {
          _pvy = -640; _slamming = false;
          _hitBoss(1);
        } else if (_invuln <= 0 && b.hurtTimer <= 0) {
          _killPlayer();
        }
      }
    }

    // Update & collide Biome Boss projectiles!
    const arenaFloorY = 12 * kTile;
    for (int i = _bossProjs.length - 1; i >= 0; i--) {
      final pr = _bossProjs[i];
      pr.life -= dt;
      pr.spin += dt * 7.5;
      if (pr.bounce) {
        pr.vy += 680 * dt;
      }
      pr.x += pr.vx * dt;
      pr.y += pr.vy * dt;
      if (pr.bounce && pr.y + pr.r >= arenaFloorY) {
        pr.y = arenaFloorY - pr.r;
        pr.vy = -340;
      }
      if (pr.life <= 0 || pr.x < 0 || pr.x > level.cols * kTile) {
        _bossProjs.removeAt(i);
        continue;
      }
      if (_invuln <= 0 && !_dead && hypot(_px - pr.x, (_py - _ph / 2) - pr.y) < pr.r + 12) {
        _bossProjs.removeAt(i);
        _killPlayer();
        return;
      }
    }

    // Update & collide Storm/Eclipse Sky Bolts!
    for (int i = _bossBolts.length - 1; i >= 0; i--) {
      final bl = _bossBolts[i];
      if (bl.warn > 0) {
        bl.warn -= dt;
        if (bl.warn <= 0) {
          bl.active = 0.28;
          _addShake(5);
          audio.playSfx('slam', volume: 0.45);
        }
      } else {
        bl.active -= dt;
        if (_invuln <= 0 && !_dead && (_px - bl.x).abs() < 20 && _py > 2 * kTile) {
          _killPlayer();
          return;
        }
        if (bl.active <= 0) _bossBolts.removeAt(i);
      }
    }

    // Classic Spinning Mario Firebar Hazards!
    if (_invuln <= 0 && !_dead) {
      for (final f in _firebars) {
        if ((f.cx - _px).abs() > f.orbs * 34 + 32) continue;
        for (int k = 1; k <= f.orbs; k++) {
          final dist = k * 30.0;
          final ox = f.cx + cos(f.phase) * dist;
          final oy = f.cy + sin(f.phase) * dist;
          if (hypot(_px - ox, (_py - _ph / 2) - oy) < 22) {
            _killPlayer();
            return;
          }
        }
      }
    }
  }

  double hypot(double a, double b) => sqrt(a * a + b * b);

  void _breakCrate(int c, int r, {int bonus = 2}) {
    level.grid[r][c] = '.';
    _addShake(3.8);
    save.coins += bonus;
    _lvlCoins += bonus;
    _popCoins.add(_PopCoin(c * kTile + kTile / 2, r * kTile));
    audio.playSfx('stomp', volume: 0.48);
    _burst(c * kTile + kTile / 2, r * kTile + kTile / 2, const Color(0xFFF7C97B), 9);
    _bumpCombo(30, c * kTile + kTile / 2, r * kTile, '+$bonus');
  }

  void _defeatEnemy(_Enemy e) {
    e.alive = false;
    e.squish = 0.45;
    _runKills++;
    save.enemiesDefeated++;
    _hitstop = 0.03;
    _addShake(3.8);
    audio.playSfx('stomp', volume: 0.56);
    _haptic('medium');
    _burst(e.x, e.y - 18, theme.accent, 12, spd: 210, grav: 300);
    _bumpCombo(100, e.x, e.y - 36, 'POW!');
    if (mode == GameMode.endless) {
      if (_runKills > save.endlessBestKills) save.endlessBestKills = _runKills;
      if (_score > save.endlessBestScore) save.endlessBestScore = _score;
    }
  }

  void _killPlayer({bool ignoreShield = false}) {
    if (_dead) return;
    if (_shield && !ignoreShield) {
      _shield = false;
      _invuln = 2.0;
      _pvy = -360;
      _addShake(6);
      audio.playSfx('hurt', volume: 0.5);
      _haptic('medium');
      _burst(_px, _py - 28, const Color(0xFF4ADE80), 16, spd: 220, grav: 150);
      _pops.add(_Popup(_px, _py - 60, 'SHIELD SAVED!', const Color(0xFF4ADE80), scale: 1.2));
      return;
    }
    _dead = true; _deathTimer = 1.05; _pvx = 0; _pvy = -460;
    _addShake(8); _flash = 0.30;
    audio.playSfx('hurt', volume: 0.62);
    _haptic('heavy');
    _burst(_px, _py - 28, const Color(0xFFFB923C), 16);
  }

  void _completeLevel() {
    clearInputs();
    final stCount = max(1, _lvlStars.where((e) => e).length);
    final bonus = stCount * 200 + (_runTime < level.parTime ? 300 : 0);

    // True non-stop Endless Sky Run: award wave bonus, save records, and roll right into Wave + 1!
    if (mode == GameMode.endless) {
      audio.playSfx('star', volume: 0.72);
      _haptic('medium');
      _score += bonus + 1000 + endlessWave * 200;
      save.coins += stCount * 10 + 15;
      final nextWave = endlessWave + 1;
      if (nextWave > save.endlessBest) save.endlessBest = nextWave;
      if (_score > save.endlessBestScore) save.endlessBestScore = _score;
      if (_runKills > save.endlessBestKills) save.endlessBestKills = _runKills;
      save.persist();
      loadLevel(1, newMode: GameMode.endless, wave: nextWave, preserveEndlessRun: true);
      _pops.add(_Popup(_px, _py - 68, 'WAVE $nextWave! +${1000 + (nextWave - 1) * 200}', const Color(0xFFFEF08A), scale: 1.3));
      onEndlessWave?.call(nextWave, level.worldIdx, level.title);
      return;
    }

    isPlaying = false;
    audio.stopMusic();
    audio.playSfx('clear', volume: 0.7);
    _haptic('heavy');
    bool medal = false;

    if (mode == GameMode.story) {
      final prev = save.stars['${level.levelNum}'] ?? 0;
      if (stCount > prev) save.stars['${level.levelNum}'] = stCount;
      if (level.levelNum >= save.unlockedLevel && level.levelNum < 100) {
        save.unlockedLevel = level.levelNum + 1;
      }
      if (level.isBoss) save.shards.add(level.worldIdx);
    } else if (mode == GameMode.timeAttack && _runTime <= level.timeLimit) {
      medal = true;
      save.timeAttackMedals++;
      save.coins += 25;
    }

    _score += bonus;
    save.totalScore += _score;
    save.coins += stCount * 10;
    save.persist();
    onClear(ClearResult(level, mode, stCount, _lvlCoins, _lvlChests, _runTime, _score, medal, kills: _runKills));
  }

  void _emitHud() {
    onHud(HudSnapshot(
      levelNum: level.levelNum, worldIdx: level.worldIdx, title: level.title,
      mode: mode, wave: endlessWave,
      coins: save.coins, levelCoins: _lvlCoins, lives: _lives,
      bombs: _bombs, maxBombs: _maxBombs,
      score: _score, time: _runTime, timeLimit: level.timeLimit,
      accelTime: _accelTime, hasShield: _shield, fps: _fpsSmooth,
      stars: List<bool>.from(_lvlStars), combo: _combo,
      comboRatio: (_comboTimer / 3.2).clamp(0.0, 1.0), isBoss: level.isBoss,
      kills: _runKills,
      bestWave: max(save.endlessBest, mode == GameMode.endless ? endlessWave : 0),
      bestScore: max(save.endlessBestScore, mode == GameMode.endless ? _score : 0),
      bestKills: max(save.endlessBestKills, mode == GameMode.endless ? _runKills : 0),
    ));
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final sw = size.x, sh = size.y;
    if (sw <= 0 || sh <= 0) return;

    // 1. HD 3D Floating-Castle Parallax Backdrop
    final bg = bgImages[level.worldIdx] ?? bgImages[0];
    if (bg != null) {
      final imgAspect = bg.width / bg.height;
      final drawH = sh;
      final drawW = max(sw * 1.25, drawH * imgAspect);
      final maxOff = drawW - sw;
      final progress = ((_camX / max(1.0, level.cols * kTile - _viewW)) * 0.6).clamp(0.0, 1.0);
      canvas.drawImageRect(
        bg,
        Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()),
        Rect.fromLTWH(-maxOff * progress, 0, drawW, drawH),
        Paint()..filterQuality = FilterQuality.medium,
      );
      // Subtle atmospheric separation veil so foreground tiles, chests & villains always pop vividly!
      final veilAlpha = (level.worldIdx == 8 || level.worldIdx == 9) ? 58 : 30;
      canvas.drawRect(
        Rect.fromLTWH(0, 0, sw, sh),
        Paint()..color = Color.fromARGB(veilAlpha, 6, 12, 26),
      );
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, sw, sh),
        Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, sh), [const Color(0xFF0D2C54), const Color(0xFF1D6FB8)]),
      );
    }

    canvas.save();
    final sx = _shake > 0 ? (_rng.nextDouble() - 0.5) * _shake * 1.5 : 0.0;
    final sy = _shake > 0 ? (_rng.nextDouble() - 0.5) * _shake * 1.5 : 0.0;
    canvas.scale(_scale, _scale);
    canvas.translate(-_camX + sx, -_camY + sy);

    // Ambient floating biome particles
    final dotCol = level.worldIdx == 3 ? const Color(0xCCFFFFFF) : level.worldIdx == 8 ? const Color(0xCCFFAA55) : const Color(0xAAFFF6CC);
    for (final a in _ambient) {
      if (a.x < _camX - 30 || a.x > _camX + _viewW + 30) continue;
      canvas.drawCircle(Offset(a.x, a.y), a.r, Paint()..color = dotCol);
    }

    _drawEnvProps(canvas);
    if (level.hasLavaPits) _drawLavaPits(canvas);
    _drawTiles(canvas);
    _drawMovingPlatforms(canvas);
    _drawGoalAndCheckpoint(canvas);
    _drawChests(canvas);
    _drawCoinsAndStars(canvas);
    _drawEnemies(canvas);
    if (_boss != null && _boss!.alive) _drawBoss(canvas);
    if (_bossProjs.isNotEmpty || _bossBolts.isNotEmpty) _drawBossAttacks(canvas);
    if (_firebars.isNotEmpty) _drawFirebars(canvas);
    _drawBombs(canvas);

    // Dash / Accelerator afterimages
    final hero = activeHero;
    final heroRunImg = spriteMap[hero.runAsset];
    for (final g in _ghosts) {
      if (heroRunImg != null) {
        canvas.save();
        canvas.translate(g.x, g.y);
        canvas.scale(g.facing * (hero.flipDefault ? -1 : 1), 1);
        _drawSprite(canvas, heroRunImg, 78, yOff: 2, paint: Paint()..color = hero.glow.withAlpha((g.life * 280).clamp(0, 180).toInt()));
        canvas.restore();
      }
    }

    // Companion Luma (only when not playing AS Luma!)
    final lumaImg = spriteMap['luma_guide.png'];
    if (!isDemo && hero.id != 'luma' && lumaImg != null) {
      final glowR = _lumaJoy > 0 ? 44.0 : 30.0;
      canvas.drawCircle(
        Offset(_lumaX, _lumaY), glowR,
        Paint()..shader = ui.Gradient.radial(Offset(_lumaX, _lumaY), glowR, [const Color(0x887DD3FC), Colors.transparent]),
      );
      canvas.save();
      canvas.translate(_lumaX, _lumaY);
      canvas.rotate(sin(_time * 3.8) * 0.12 + (_lumaJoy > 0 ? sin(_time * 24) * 0.25 : 0));
      final ls = 1.0 + sin(_time * 5.0) * 0.06 + (_lumaJoy > 0 ? 0.14 : 0);
      canvas.scale(_facing * ls, ls);
      _drawSprite(canvas, lumaImg, 40, yOff: 20);
      canvas.restore();
    }

    _drawPlayer(canvas);
    _drawParticles(canvas);
    canvas.restore();

    if (_flash > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, sw, sh), Paint()..color = Color.fromRGBO(255, 250, 210, _flash));
    }
  }

  void _drawEnvProps(Canvas canvas) {
    final pt = theme.propType;
    for (final pr in level.props) {
      final x = pr.c * kTile + kTile / 2;
      final y = (pr.r + 1) * kTile;
      if (x < _camX - 100 || x > _camX + _viewW + 100) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(pr.scale, pr.scale);
      switch (pt) {
        case 'trees':
          canvas.drawRect(const Rect.fromLTWH(-7, -42, 14, 42), Paint()..color = const Color(0xFF7C4A26));
          canvas.drawCircle(const Offset(0, -54), 26, Paint()..color = const Color(0xFF287C2A));
          canvas.drawCircle(const Offset(-14, -46), 18, Paint()..color = const Color(0xFF3E9C3A));
          canvas.drawCircle(const Offset(14, -46), 18, Paint()..color = const Color(0xFF4EC244));
          canvas.drawCircle(const Offset(-6, -62), 14, Paint()..color = const Color(0xFF7CE65A));
          break;
        case 'cactus':
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -62, 18, 62), const Radius.circular(9)), Paint()..color = const Color(0xFF2E8B57));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -44, 16, 10), const Radius.circular(5)), Paint()..color = const Color(0xFF3CB371));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -56, 10, 18), const Radius.circular(5)), Paint()..color = const Color(0xFF3CB371));
          break;
        case 'crystal':
          final p = Path()..moveTo(-14, 0)..lineTo(-6, -54)..lineTo(8, -68)..lineTo(16, -24)..lineTo(12, 0)..close();
          canvas.drawPath(p, Paint()..color = const Color(0xCC22D3EE));
          canvas.drawCircle(const Offset(2, -46), 28, Paint()..shader = ui.Gradient.radial(const Offset(2, -46), 28, [const Color(0x559BFCF4), Colors.transparent]));
          break;
        case 'pine':
          canvas.drawRect(const Rect.fromLTWH(-6, -26, 12, 26), Paint()..color = const Color(0xFF5C4033));
          for (int k = 0; k < 3; k++) {
            final topY = -88.0 + k * 20;
            final w = 18.0 + k * 9;
            final tri = Path()..moveTo(0, topY)..lineTo(-w, topY + 28)..lineTo(w, topY + 28)..close();
            canvas.drawPath(tri, Paint()..color = k == 0 ? const Color(0xFFE0F2FE) : const Color(0xFF2F6F8F));
          }
          break;
        case 'gear':
          canvas.save();
          canvas.translate(0, -34);
          canvas.rotate(_time * (pr.variant.isEven ? 0.9 : -0.9));
          canvas.drawCircle(Offset.zero, 22, Paint()..color = const Color(0xFFB45309));
          for (int k = 0; k < 8; k++) {
            canvas.save();
            canvas.rotate(k * pi / 4);
            canvas.drawRect(const Rect.fromLTWH(-5, -28, 10, 10), Paint()..color = const Color(0xFFF59E0B));
            canvas.restore();
          }
          canvas.drawCircle(Offset.zero, 8, Paint()..color = const Color(0xFF3E2723));
          canvas.restore();
          break;
        case 'ember':
          canvas.drawPath(Path()..moveTo(-16, 0)..lineTo(-6, -26)..lineTo(6, -26)..lineTo(16, 0)..close(), Paint()..color = const Color(0xFF3B3033));
          canvas.drawCircle(const Offset(0, -34), 16 + sin(_time * 8 + pr.c) * 4, Paint()..shader = ui.Gradient.radial(const Offset(0, -34), 20, const [Color(0xCCFEF08A), Color(0x99EF4444), Colors.transparent], const [0.0, 0.5, 1.0]));
          break;
        case 'pillar':
          canvas.drawRect(const Rect.fromLTWH(-12, -62, 24, 62), Paint()..color = const Color(0xFFE2E8F0));
          canvas.drawRect(const Rect.fromLTWH(-16, -68, 32, 8), Paint()..color = const Color(0xFFFDE047));
          canvas.drawRect(const Rect.fromLTWH(-15, -8, 30, 8), Paint()..color = const Color(0xFFCBD5E1));
          canvas.drawLine(const Offset(-5, -58), const Offset(-5, -10), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 2);
          canvas.drawLine(const Offset(5, -58), const Offset(5, -10), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 2);
          break;
        case 'vine':
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -56, 20, 56), const Radius.circular(5)), Paint()..color = const Color(0xFF6B705C));
          final vineP = Path()..moveTo(-12, -48)..quadraticBezierTo(4, -36, -6, -22)..quadraticBezierTo(-14, -10, 6, -2);
          canvas.drawPath(vineP, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = const Color(0xFF4ADE80));
          canvas.drawCircle(const Offset(-6, -42), 6, Paint()..color = const Color(0xFF86EFAC));
          canvas.drawCircle(const Offset(6, -18), 5, Paint()..color = const Color(0xFF22C55E));
          break;
        case 'coral':
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -46, 12, 46), const Radius.circular(6)), Paint()..color = const Color(0xFFFB7185));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -34, 16, 8), const Radius.circular(4)), Paint()..color = const Color(0xFFFDA4AF));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -50, 8, 22), const Radius.circular(4)), Paint()..color = const Color(0xFFFDA4AF));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, -28, 16, 8), const Radius.circular(4)), Paint()..color = const Color(0xFFF43F5E));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, -44, 8, 20), const Radius.circular(4)), Paint()..color = const Color(0xFFF43F5E));
          break;
        case 'star':
          canvas.drawRect(const Rect.fromLTWH(-3, -44, 6, 44), Paint()..color = const Color(0xFFCBD5E1));
          canvas.drawCircle(const Offset(0, -50), 22 + sin(_time * 4 + pr.c) * 3, Paint()..shader = ui.Gradient.radial(const Offset(0, -50), 24, const [Color(0xCCFEF08A), Color(0x55818CF8), Colors.transparent], const [0.0, 0.5, 1.0]));
          final st = Path();
          for (int k = 0; k < 10; k++) {
            final rad = k.isEven ? 13.0 : 6.0;
            final ang = -pi / 2 + k * pi / 5 + _time * 0.4;
            if (k == 0) { st.moveTo(cos(ang) * rad, -50 + sin(ang) * rad); } else { st.lineTo(cos(ang) * rad, -50 + sin(ang) * rad); }
          }
          st.close();
          canvas.drawPath(st, Paint()..color = const Color(0xFFFEF08A));
          break;
        default:
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -56, 22, 56), const Radius.circular(6)), Paint()..color = theme.brickMain.withAlpha(185));
          canvas.drawCircle(const Offset(0, -64), 10, Paint()..color = theme.accent.withAlpha(180));
      }
      canvas.restore();
    }
  }

  void _drawChests(Canvas canvas) {
    for (final ch in _chests) {
      if (ch.x < _camX - 60 || ch.x > _camX + _viewW + 60) continue;
      final baseCol = ch.tier == 'gold' ? const Color(0xFFF59E0B) : ch.tier == 'silver' ? const Color(0xFF60A5FA) : const Color(0xFF92400E);
      final trimCol = ch.tier == 'gold' ? const Color(0xFFFEF08A) : ch.tier == 'silver' ? const Color(0xFFE0F2FE) : const Color(0xFFFBBF24);

      if (!ch.opened && ch.tier != 'wood') {
        canvas.drawCircle(
          Offset(ch.x, ch.y - 18), 32,
          Paint()..shader = ui.Gradient.radial(Offset(ch.x, ch.y - 18), 32, [trimCol.withAlpha(110), Colors.transparent]),
        );
      }

      final x = ch.x - 20;
      final y = ch.y - 30;
      // Chest base box
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y + 10, 40, 20), const Radius.circular(4)), Paint()..color = baseCol);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y + 10, 40, 20), const Radius.circular(4)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.6..color = trimCol);
      // Lid (pops open!)
      canvas.save();
      canvas.translate(x, y + 10);
      canvas.rotate(-ch.openAnim * 1.15);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -10, 40, 12), const Radius.circular(5)), Paint()..color = baseCol);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -10, 40, 12), const Radius.circular(5)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = trimCol);
      canvas.restore();
      // Center lock clasp
      canvas.drawRect(Rect.fromLTWH(ch.x - 4, y + 12, 8, 9), Paint()..color = trimCol);
    }
  }

  void _drawBombs(Canvas canvas) {
    for (final b in _bombsLive) {
      final glow = ui.Gradient.radial(Offset(b.x, b.y), b.turbo ? 28 : 18, [b.turbo ? const Color(0xCCFB923C) : const Color(0x99FDE047), Colors.transparent]);
      canvas.drawCircle(Offset(b.x, b.y), b.turbo ? 28 : 18, Paint()..shader = glow);
      final bg = ui.Gradient.radial(Offset(b.x - 4, b.y - 4), 12, [const Color(0xFF64748B), const Color(0xFF0F172A)]);
      canvas.drawCircle(Offset(b.x, b.y), 11, Paint()..shader = bg);
      canvas.drawCircle(Offset(b.x, b.y), 11, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = b.turbo ? const Color(0xFFFB923C) : const Color(0xFFFDE047));
      // Glowing fuse spark
      canvas.drawCircle(Offset(b.x + 4, b.y - 13), 4 + sin(_time * 40) * 1.5, Paint()..color = const Color(0xFFFEF08A));
    }
  }

  void _drawSprite(Canvas canvas, ui.Image img, double targetH, {double yOff = 0, Paint? paint}) {
    final asp = img.width / img.height;
    final w = targetH * asp;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-w / 2, -targetH + yOff, w, targetH),
      (paint ?? Paint())..filterQuality = FilterQuality.medium,
    );
  }

  void _drawShadow(Canvas canvas, double x, double y, double w) {
    final col = (x / kTile).floor().clamp(0, level.cols - 1);
    double sy = kLevelRows * kTile;
    for (int r = max(0, (y / kTile).floor()); r < kLevelRows; r++) {
      if (_isSolid(col, r)) { sy = r * kTile; break; }
    }
    final dist = max(0.0, sy - y);
    if (dist > 260) return;
    final f = 1.0 - dist / 260.0;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, sy - 1), width: w * f, height: 11 * f),
      Paint()..color = Color.fromRGBO(0, 12, 24, 0.36 * f),
    );
  }

  void _drawLavaPits(Canvas canvas) {
    final startX = max(0.0, _camX - 60);
    final endX = min(level.cols * kTile, _camX + _viewW + 60);
    const lavaTop = 13.7 * kTile;
    final h = (kLevelRows * kTile) - lavaTop + 120;
    final g = ui.Gradient.linear(
      Offset(0, lavaTop),
      Offset(0, lavaTop + 90),
      const [Color(0xFFFEF08A), Color(0xFFF97316), Color(0xFFDC2626), Color(0xFF7F1D1D)],
      const [0, 0.2, 0.6, 1],
    );
    final path = Path()..moveTo(startX, lavaTop + h);
    for (double x = startX; x <= endX + 24; x += 24) {
      path.lineTo(x, lavaTop + sin(x * 0.04 + _time * 4.5) * 6);
    }
    path.lineTo(endX + 24, lavaTop + h);
    path.close();
    canvas.drawPath(path, Paint()..shader = g);
    canvas.drawRect(
      Rect.fromLTWH(startX, lavaTop - 36, endX - startX, 42),
      Paint()..shader = ui.Gradient.linear(
        const Offset(0, lavaTop - 36),
        const Offset(0, lavaTop + 6),
        const [Colors.transparent, Color(0x55FB923C)],
      ),
    );
  }

  void _drawFirebars(Canvas canvas) {
    for (final f in _firebars) {
      if (f.cx < _camX - 180 || f.cx > _camX + _viewW + 180) continue;
      // Central iron hub
      canvas.drawCircle(Offset(f.cx, f.cy), 14, Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(Offset(f.cx, f.cy), 14, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFFF59E0B));
      // Orbiting flame chain orbs
      for (int k = 1; k <= f.orbs; k++) {
        final dist = k * 30.0;
        final ox = f.cx + cos(f.phase) * dist;
        final oy = f.cy + sin(f.phase) * dist;
        canvas.drawCircle(
          Offset(ox, oy), 18 + sin(_time * 24 + k) * 2,
          Paint()..shader = ui.Gradient.radial(Offset(ox, oy), 18, const [Color(0xEEFEF08A), Color(0xAAF97316), Colors.transparent], const [0.0, 0.5, 1.0]),
        );
        canvas.drawCircle(Offset(ox, oy), 9.5, Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(Offset(ox - 2, oy - 2), 4.5, Paint()..color = const Color(0xFFFEF9C3));
      }
    }
  }

  void _drawTiles(Canvas canvas) {
    final startC = max(0, (_camX / kTile).floor() - 1);
    final endC = min(level.cols - 1, ((_camX + _viewW) / kTile).ceil() + 1);
    final qImg = spriteMap['tile_question.png'];
    final p = Paint();
    final wi = level.worldIdx;

    for (int r = 0; r < kLevelRows; r++) {
      for (int c = startC; c <= endC; c++) {
        final ch = level.grid[r][c];
        if (ch == '.') continue;
        if (ch == 'X' && (_crumbles['$c,$r']?.broken ?? false)) continue;

        double x = c * kTile;
        final y = r * kTile - (_bumps['$c,$r'] ?? 0);
        final crumb = ch == 'X' ? _crumbles['$c,$r'] : null;
        if (crumb != null) x += sin(_time * 65) * 3.8;
        final rect = Rect.fromLTWH(x, y, kTile + 0.5, kTile + 0.5);

        if (ch == 'B' || ch == 'Q' || ch == 'P' || ch == 'C' || ch == 'K' || ch == 'F' || ch == 'X' || ch == 'U') {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + 7, kTile, ch == 'F' ? 22 : kTile), const Radius.circular(7)),
            Paint()..color = const Color(0x46000B18),
          );
        }

        if ((ch == 'Q' || ch == 'P') && qImg != null) {
          final pulse = sin(_time * 5 + c) * 1.2;
          final pnt = ch == 'P' ? (Paint()..colorFilter = const ColorFilter.mode(Color(0x552DD4BF), BlendMode.srcATop)) : p;
          canvas.drawImageRect(qImg, Rect.fromLTWH(0, 0, qImg.width.toDouble(), qImg.height.toDouble()), Rect.fromLTWH(x, y + pulse, kTile + 0.5, kTile + 0.5), pnt..filterQuality = FilterQuality.medium);
        } else if (ch == 'U') {
          _drawBevelBox(canvas, rect, const Color(0xFF9C846E), const Color(0xFF6B5542), const Color(0xFF3E2F22));
        } else if (ch == 'G' || ch == 'O') {
          _drawBevelBox(canvas, rect, ch == 'O' ? theme.brickLight : theme.bodyLight, ch == 'O' ? theme.brickDark : theme.bodyMain, theme.bodyDark, r: 0);
          final capRect = Rect.fromLTWH(x, y, kTile + 0.5, 19);
          final capG = ui.Gradient.linear(Offset(x, y), Offset(x, y + 20), [theme.topLight, theme.topMain, theme.topDark], [0, 0.4, 1]);
          canvas.drawRect(Rect.fromLTWH(x, y + 14, kTile + 0.5, 10), Paint()..color = const Color(0x40000000));
          canvas.drawRRect(RRect.fromRectAndRadius(capRect, const Radius.circular(4)), Paint()..shader = capG);
          canvas.drawRect(Rect.fromLTWH(x, y, kTile + 0.5, 4), Paint()..color = const Color(0x66FFFFFF));
          // Biome-specific surface details!
          if (wi == 0 || wi == 5) {
            // Rounded grass tufts hanging over soil edge
            canvas.drawCircle(Offset(x + 12, y + 19), 5, Paint()..color = theme.topDark);
            canvas.drawCircle(Offset(x + 28, y + 20), 6, Paint()..color = theme.topMain);
            canvas.drawCircle(Offset(x + 44, y + 19), 4.5, Paint()..color = theme.topDark);
          } else if (wi == 1) {
            // Layered desert sandstone stripes
            canvas.drawRect(Rect.fromLTWH(x, y + 30, kTile, 3), Paint()..color = const Color(0x33FDE047));
            canvas.drawRect(Rect.fromLTWH(x, y + 42, kTile, 3), Paint()..color = const Color(0x337D3418));
          } else if (wi == 3) {
            // Crisp diagonal ice sheen
            canvas.drawLine(Offset(x + 8, y + 2), Offset(x + 20, y + 16), Paint()..color = const Color(0x88FFFFFF)..strokeWidth = 3);
            canvas.drawLine(Offset(x + 28, y + 2), Offset(x + 36, y + 12), Paint()..color = const Color(0x66FFFFFF)..strokeWidth = 2);
          } else if (wi == 7) {
            // Bolted brass corner rivets
            for (final o in [const Offset(7, 7), const Offset(47, 7), const Offset(7, 47), const Offset(47, 47)]) {
              canvas.drawCircle(Offset(x + o.dx, y + o.dy), 2.5, Paint()..color = const Color(0xFFFEF08A));
            }
          } else if (wi == 8) {
            // Subtle molten ember vein on dark basalt
            canvas.drawLine(Offset(x + 10, y + 34), Offset(x + 28, y + 42), Paint()..color = const Color(0x88F97316)..strokeWidth = 2);
          } else if (wi == 9) {
            // Starlight gold bevel shimmer
            canvas.drawRect(Rect.fromLTWH(x, y, kTile, 2.5), Paint()..color = const Color(0xCCFEF08A));
          }
        } else if (ch == 'D') {
          _drawBevelBox(canvas, rect, theme.bodyLight, theme.bodyMain, theme.bodyDark, r: 0);
          if (wi == 0) {
            canvas.drawCircle(Offset(x + 16, y + 20), 4, Paint()..color = const Color(0x334E2914));
            canvas.drawCircle(Offset(x + 38, y + 36), 5, Paint()..color = const Color(0x334E2914));
          } else if (wi == 8) {
            canvas.drawLine(Offset(x + 8, y + 18), Offset(x + 34, y + 30), Paint()..color = const Color(0x55FB923C)..strokeWidth = 2);
          }
        } else if (ch == 'B') {
          _drawBevelBox(canvas, rect, theme.brickLight, theme.brickMain, theme.brickDark);
          canvas.drawLine(Offset(x + 2, y + kTile / 2), Offset(x + kTile - 2, y + kTile / 2), Paint()..color = theme.brickDark..strokeWidth = 2.5);
          canvas.drawLine(Offset(x + kTile / 2, y + 2), Offset(x + kTile / 2, y + kTile / 2), Paint()..color = theme.brickDark..strokeWidth = 2.5);
        } else if (ch == 'K') {
          // Cracked Bombable Stone Wall!
          _drawBevelBox(canvas, rect, const Color(0xFF94A3B8), const Color(0xFF475569), const Color(0xFF1E293B));
          final cr = Path()..moveTo(x + 12, y + 6)..lineTo(x + 26, y + 26)..lineTo(x + 18, y + 48)..moveTo(x + 26, y + 26)..lineTo(x + 44, y + 32);
          canvas.drawPath(cr, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFFFB923C));
        } else if (ch == 'C') {
          _drawBevelBox(canvas, rect, const Color(0xFFFBD185), const Color(0xFFD18E36), const Color(0xFF7A4B14));
          canvas.drawLine(Offset(x + 8, y + 8), Offset(x + kTile - 8, y + kTile - 8), Paint()..color = const Color(0xFF7A4B14)..strokeWidth = 4);
        } else if (ch == 'X') {
          final warn = crumb != null && (_time * 18).floor().isEven;
          _drawBevelBox(
            canvas, rect,
            warn ? const Color(0xFFFCA5A5) : const Color(0xFFF3C6A0),
            warn ? const Color(0xFFEF4444) : const Color(0xFFB57250),
            const Color(0xFF5A311E),
          );
          canvas.drawLine(Offset(x + 10, y + 12), Offset(x + 30, y + 36), Paint()..color = const Color(0x661E1B18)..strokeWidth = 2.5);
        } else if (ch == 'F') {
          _drawBevelBox(canvas, Rect.fromLTWH(x, y, kTile + 0.5, 22), theme.topLight, theme.topMain, theme.bodyDark, r: 6);
        } else if (ch == 'H' || ch == 'T') {
          final pg = ui.Gradient.linear(
            Offset(x, y), Offset(x + kTile, y),
            [theme.pipeDark, theme.pipeMain, theme.pipeLight, Colors.white, theme.pipeMain, theme.pipeDark],
            [0, 0.2, 0.35, 0.48, 0.62, 1],
          );
          canvas.drawRect(Rect.fromLTWH(x + 3, y, kTile - 6, kTile + 0.5), Paint()..shader = pg);
          if (ch == 'T') {
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, y, kTile + 4, 22), const Radius.circular(6)), Paint()..shader = pg);
          }
        } else if (ch == 'S') {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + kTile - 10, kTile - 12, 10), const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
          canvas.drawLine(Offset(x + 12, y + kTile - 10), Offset(x + kTile - 12, y + kTile - 24), Paint()..color = const Color(0xFFE2E8F0)..strokeWidth = 5);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, y + kTile - 34, kTile - 4, 14), const Radius.circular(7)), Paint()..color = const Color(0xFFEF4444));
        } else if (ch == '^') {
          for (int i = 0; i < 3; i++) {
            final bx = x + i * (kTile / 3);
            final path = Path()
              ..moveTo(bx + 1, y + kTile)
              ..lineTo(bx + kTile / 6, y + 14)
              ..lineTo(bx + kTile / 3 - 1, y + kTile)
              ..close();
            canvas.drawPath(path, Paint()..color = const Color(0xFFEF4444));
          }
        }
      }
    }
  }

  void _drawBevelBox(Canvas canvas, Rect rect, Color light, Color mid, Color dark, {double r = 7}) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(r));
    final g = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [light, mid, dark], [0, 0.4, 1]);
    canvas.drawRRect(rr, Paint()..shader = g);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(2), Radius.circular(max(0, r - 2))),
      Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0x28FFFFFF),
    );
  }

  void _drawMovingPlatforms(Canvas canvas) {
    for (final mp in _lifts) {
      final rect = Rect.fromLTWH(mp.x, mp.y, mp.w, 22);
      canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(5, 7)), const Radius.circular(8)), Paint()..color = const Color(0x45000000));
      _drawBevelBox(canvas, rect, theme.topLight, theme.topMain, theme.bodyDark, r: 8);
    }
  }

  void _drawGoalAndCheckpoint(Canvas canvas) {
    if (level.checkpoint != null) {
      final cx = level.checkpoint!.c * kTile + kTile / 2;
      final cy = (level.checkpoint!.r + 1) * kTile;
      canvas.drawRect(Rect.fromLTWH(cx - 4, cy - 82, 8, 82), Paint()..color = const Color(0xFF475569));
      final wave = sin(_time * 6) * 4;
      final flag = Path()
        ..moveTo(cx + 4, cy - 80)
        ..quadraticBezierTo(cx + 26, cy - 72 + wave, cx + 48, cy - 64 - wave * 0.6)
        ..lineTo(cx + 4, cy - 46)
        ..close();
      canvas.drawPath(flag, Paint()..color = _cpLit ? const Color(0xFF2DD4BF) : const Color(0xFF94A3B8));
    }
    final gx = level.goalC * kTile;
    final gy = (level.goalR + 1) * kTile;
    final locked = level.isBoss && !_bossDefeated;
    canvas.drawRect(Rect.fromLTWH(gx - 42, gy - 118, 16, 118), Paint()..color = locked ? const Color(0xFF475569) : const Color(0xFFF59E0B));
    canvas.drawRect(Rect.fromLTWH(gx + 26, gy - 118, 16, 118), Paint()..color = locked ? const Color(0xFF475569) : const Color(0xFFF59E0B));
    canvas.drawRect(Rect.fromLTWH(gx - 48, gy - 128, 96, 18), Paint()..color = locked ? const Color(0xFF94A3B8) : const Color(0xFFFEF08A));
    if (!locked) {
      final g = ui.Gradient.radial(Offset(gx, gy - 62), 58, [Colors.white, const Color(0xFFFDE047), const Color(0x8814B8A6), Colors.transparent], [0, 0.42, 0.78, 1]);
      canvas.drawCircle(Offset(gx, gy - 62), 58, Paint()..shader = g);
      canvas.drawArc(Rect.fromCenter(center: Offset(gx, gy - 62), width: 64, height: 82), _time * 3.0, pi * 1.35, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.white70);
    }
  }

  void _drawCoinsAndStars(Canvas canvas) {
    for (final c in _coins) {
      if (c.collected || c.x < _camX - 30 || c.x > _camX + _viewW + 30) continue;
      final bob = sin(c.phase) * 4.5;
      final rx = max(3.5, 13 * cos(c.phase * 0.9).abs());
      canvas.drawOval(Rect.fromCenter(center: Offset(c.x + 2, c.y + bob), width: rx * 2, height: 28), Paint()..color = const Color(0xFFB45309));
      final g = ui.Gradient.linear(Offset(c.x - rx, c.y - 14 + bob), Offset(c.x + rx, c.y + 14 + bob), [const Color(0xFFFFF9C4), const Color(0xFFFACC15), const Color(0xFFD97706)], [0, 0.45, 1]);
      canvas.drawOval(Rect.fromCenter(center: Offset(c.x, c.y + bob), width: rx * 2, height: 28), Paint()..shader = g);
    }
    for (final pc in _popCoins) {
      final rx = max(3.0, 12 * cos(pc.life * 22).abs());
      canvas.drawOval(Rect.fromCenter(center: Offset(pc.x, pc.y), width: rx * 2, height: 24), Paint()..color = const Color(0xFFFDE047));
    }
    for (final s in _stars) {
      if (s.collected) continue;
      final sy = s.y + sin(s.phase) * 6;
      canvas.drawCircle(Offset(s.x, sy), 34, Paint()..shader = ui.Gradient.radial(Offset(s.x, sy), 34, [const Color(0xEEFFF9C4), const Color(0x66FBBF24), Colors.transparent], [0, 0.5, 1]));
      final path = Path();
      for (int i = 0; i < 10; i++) {
        final r = i.isEven ? 21.0 : 9.5;
        final a = -pi / 2 + i * pi / 5 + sin(s.phase * 0.5) * 0.14;
        if (i == 0) path.moveTo(s.x + cos(a) * r, sy + sin(a) * r); else path.lineTo(s.x + cos(a) * r, sy + sin(a) * r);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFFDE047));
      canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.6..color = const Color(0xFFB45309));
    }
  }

  void _drawEnemies(Canvas canvas) {
    for (final e in _enemies) {
      final imgName = e.type == 'beetle' ? 'enemy_beetle.png' : (e.type == 'bat' ? 'enemy_bat.png' : 'enemy_puff.png');
      final img = spriteMap[imgName];
      if (img == null) continue;
      final tint = e.type == 'beetle' ? theme.beetleTint : (e.type == 'bat' ? theme.batTint : theme.puffTint);
      final paint = tint.a > 0 ? (Paint()..colorFilter = ColorFilter.mode(tint, BlendMode.srcATop)) : null;

      if (!e.alive) {
        if (e.squish > 0) {
          canvas.save();
          canvas.translate(e.x, e.y);
          canvas.scale(1.3, 0.25);
          _drawSprite(canvas, img, 56, yOff: 2, paint: Paint()..color = Color.fromRGBO(255, 255, 255, (e.squish / 0.45).clamp(0.0, 1.0)));
          canvas.restore();
        }
        continue;
      }
      if (e.x < _camX - 90 || e.x > _camX + _viewW + 90) continue;
      if (e.type != 'bat') _drawShadow(canvas, e.x, e.y, 48);

      // Biome glow aura on W3/W9/W10 villains so each realm's creatures look genuinely unique!
      if (level.worldIdx >= 2 && (level.worldIdx == 2 || level.worldIdx == 8 || level.worldIdx == 9)) {
        canvas.drawCircle(Offset(e.x, e.y - 26), 34, Paint()..shader = ui.Gradient.radial(Offset(e.x, e.y - 26), 34, [theme.accent.withAlpha(85), Colors.transparent]));
      }

      final hop = e.type == 'bat' ? 0.0 : sin(e.phase * 2.4).abs() * -6.5;
      final rock = e.type == 'bat' ? sin(e.phase * 4.5) * 0.08 : sin(e.phase * 2.4) * 0.06;
      final sqY = e.type == 'bat' ? (1.0 + sin(e.phase * 5.2) * 0.12) : (1.0 + sin(e.phase * 2.4) * 0.06);
      final sqX = 1.0 / sqY;

      canvas.save();
      canvas.translate(e.x, e.y + hop);
      canvas.rotate(rock);
      final facingFlip = (e.type == 'beetle') ? (e.vx >= 0 ? 1.0 : -1.0) : (e.vx >= 0 ? -1.0 : 1.0);
      canvas.scale(facingFlip * sqX, sqY);
      _drawSprite(canvas, img, e.type == 'bat' ? 54 : e.type == 'beetle' ? 58 : 58, yOff: 2, paint: paint);
      canvas.restore();
    }
  }

  void _drawBoss(Canvas canvas) {
    final b = _boss!;
    final wi = level.worldIdx;
    final ch = kStoryChapters[wi];
    final img = spriteMap['boss_titan.png'];
    _drawShadow(canvas, b.x, b.y, 128);
    if (b.telegraph > 0) {
      canvas.drawOval(Rect.fromCenter(center: Offset(b.x, b.y - 2), width: 142 + sin(_time * 22) * 18, height: 24), Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xCCEF4444));
    }
    canvas.drawCircle(Offset(b.x, b.y - 76), 96, Paint()..shader = ui.Gradient.radial(Offset(b.x, b.y - 76), 96, [theme.accent.withAlpha(90), Colors.transparent]));

    // Unique Biome Boss back-silhouette (spinning gear halo, thunder wings, eclipse rings, prism spikes, etc.)!
    canvas.save();
    canvas.translate(b.x, b.y - 84);
    if (wi == 7) {
      // W8 Clockwork Rex: giant spinning brass gear halo!
      canvas.rotate(_time * 1.4);
      canvas.drawCircle(Offset.zero, 66, Paint()..style = PaintingStyle.stroke..strokeWidth = 10..color = const Color(0xCCB45309));
      for (int k = 0; k < 8; k++) {
        canvas.save();
        canvas.rotate(k * pi / 4);
        canvas.drawRect(const Rect.fromLTWH(-7, -78, 14, 16), Paint()..color = const Color(0xFFF59E0B));
        canvas.restore();
      }
    } else if (wi == 9) {
      // W10 Eclipse Sovereign: golden-violet cosmic eclipse ring & twin energy wings!
      canvas.drawCircle(Offset.zero, 72 + sin(_time * 4) * 4, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xCCFDE047));
      canvas.drawCircle(Offset.zero, 82, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = const Color(0xAAC084FC));
      final flap = sin(_time * 6) * 0.16;
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, 1);
        canvas.rotate(flap);
        final wing = Path()..moveTo(28, -12)..lineTo(96, -48)..lineTo(82, 8)..lineTo(34, 16)..close();
        canvas.drawPath(wing, Paint()..color = const Color(0x99818CF8));
        canvas.restore();
      }
    } else if (wi == 4) {
      // W5 Storm Colossus: lightning halo!
      canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: 74), -pi * 0.9, pi * 0.8, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xCCFDE047));
    } else if (wi == 2) {
      // W3 Crystal Warden: 4 orbiting cyan prism shards!
      for (int k = 0; k < 4; k++) {
        final a = _time * 1.9 + k * pi / 2;
        final cx = cos(a) * 68;
        final cy = sin(a) * 42;
        canvas.drawPath(
          Path()..moveTo(cx, cy - 12)..lineTo(cx + 8, cy)..lineTo(cx, cy + 12)..lineTo(cx - 8, cy)..close(),
          Paint()..color = const Color(0xDD22D3EE),
        );
      }
    } else if (wi == 8) {
      // W9 Inferno Lord: blazing ember ring!
      canvas.drawCircle(Offset.zero, 70 + sin(_time * 7) * 5, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xCCF97316));
    }
    canvas.restore();

    final breathe = sin(b.phase * 1.4) * 0.03;
    final stompRock = sin(b.phase * 1.8) * 0.04;
    canvas.save();
    canvas.translate(b.x, b.y + sin(b.phase * 1.8).abs() * -5);
    canvas.rotate(stompRock);
    canvas.scale((b.vx >= 0 ? -1.0 : 1.0) * b.sx, b.sy + breathe);
    if (img != null) {
      final flash = b.hurtTimer > 0 && (_time * 20).floor().isEven;
      final paint = flash
          ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop))
          : (theme.bossTint.a > 0 ? (Paint()..colorFilter = ColorFilter.mode(theme.bossTint, BlendMode.srcATop)) : null);
      _drawSprite(canvas, img, 162, yOff: 4, paint: paint);
    }
    // Unique head crown / horns / crest per biome so every boss looks distinct!
    switch (wi) {
      case 0: // Grove emerald crown
        canvas.drawPath(Path()..moveTo(-26, -138)..lineTo(-14, -164)..lineTo(0, -148)..lineTo(14, -166)..lineTo(26, -138)..close(), Paint()..color = const Color(0xFF4ADE80));
        break;
      case 1: // Canyon golden horns
        canvas.drawPath(Path()..moveTo(-24, -132)..lineTo(-42, -162)..lineTo(-10, -142)..close(), Paint()..color = const Color(0xFFFBBF24));
        canvas.drawPath(Path()..moveTo(24, -132)..lineTo(42, -162)..lineTo(10, -142)..close(), Paint()..color = const Color(0xFFFBBF24));
        break;
      case 3: // Yeti frost glacier crown
        canvas.drawPath(Path()..moveTo(-28, -138)..lineTo(-18, -168)..lineTo(-4, -144)..lineTo(8, -172)..lineTo(26, -138)..close(), Paint()..color = const Color(0xFF7DD3FC));
        break;
      case 5: // Ruin ancient jade crest
        canvas.drawRect(const Rect.fromLTWH(-20, -164, 40, 14), Paint()..color = const Color(0xFF86EFAC));
        canvas.drawCircle(const Offset(0, -157), 6, Paint()..color = const Color(0xFFFDE047));
        break;
      case 6: // Tide coral crest
        canvas.drawCircle(const Offset(-16, -152), 10, Paint()..color = const Color(0xFFFDA4AF));
        canvas.drawCircle(const Offset(0, -162), 12, Paint()..color = const Color(0xFFFB7185));
        canvas.drawCircle(const Offset(16, -152), 10, Paint()..color = const Color(0xFFFDA4AF));
        break;
      case 8: // Inferno fiery horns
        canvas.drawPath(Path()..moveTo(-22, -136)..lineTo(-40, -172)..lineTo(-6, -142)..close(), Paint()..color = const Color(0xFFEF4444));
        canvas.drawPath(Path()..moveTo(22, -136)..lineTo(40, -172)..lineTo(6, -142)..close(), Paint()..color = const Color(0xFFEF4444));
        break;
      case 9: // Eclipse Sovereign golden crown
        canvas.drawPath(Path()..moveTo(-30, -138)..lineTo(-22, -172)..lineTo(-6, -148)..lineTo(0, -178)..lineTo(6, -148)..lineTo(22, -172)..lineTo(30, -138)..close(), Paint()..color = const Color(0xFFFEF08A));
        break;
    }
    canvas.restore();

    const powerNames = [
      'STOMP QUAKE', 'DUNE CHARGE', 'PRISM SHARDS', 'FROST WAVE', 'SKY BOLT',
      'VINE QUAKE', 'BUBBLE VOLLEY', 'GEAR TOSS', 'MAGMA ORBS', 'ECLIPSE NOVA',
    ];
    const bw = 126.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2, b.y - 186, bw, 13), const Radius.circular(6)), Paint()..color = const Color(0xCC0F172A));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2 + 2, b.y - 184, max(0, (bw - 4) * (b.hp / b.maxHp)), 9), const Radius.circular(4)), Paint()..color = const Color(0xFFEF4444));
    final bossTp = TextPainter(
      text: TextSpan(
        text: '${ch.bossName.toUpperCase()}  ·  ${powerNames[wi]}',
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A), shadows: [Shadow(blurRadius: 5, color: Colors.black)]),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    bossTp.paint(canvas, Offset(b.x - bossTp.width / 2, b.y - 204));
  }

  void _drawBossAttacks(Canvas canvas) {
    for (final pr in _bossProjs) {
      canvas.drawCircle(
        Offset(pr.x, pr.y), pr.r * 1.7,
        Paint()..shader = ui.Gradient.radial(Offset(pr.x, pr.y), pr.r * 1.7, [pr.color.withAlpha(200), Colors.transparent]),
      );
      if (pr.kind == 'gear') {
        canvas.save();
        canvas.translate(pr.x, pr.y);
        canvas.rotate(pr.spin);
        canvas.drawCircle(Offset.zero, pr.r, Paint()..color = const Color(0xFFB45309));
        for (int k = 0; k < 6; k++) {
          canvas.save();
          canvas.rotate(k * pi / 3);
          canvas.drawRect(Rect.fromLTWH(-3, -pr.r - 4, 6, 7), Paint()..color = const Color(0xFFF59E0B));
          canvas.restore();
        }
        canvas.drawCircle(Offset.zero, 5, Paint()..color = const Color(0xFF1E293B));
        canvas.restore();
      } else if (pr.kind == 'shard') {
        canvas.save();
        canvas.translate(pr.x, pr.y);
        canvas.rotate(pr.vx >= 0 ? 0 : pi);
        canvas.drawPath(
          Path()..moveTo(-14, 0)..lineTo(0, -10)..lineTo(18, 0)..lineTo(0, 10)..close(),
          Paint()..color = pr.color,
        );
        canvas.restore();
      } else if (pr.kind == 'wave') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pr.x, pr.y), width: pr.r * 1.8, height: pr.r * 2.0), const Radius.circular(8)),
          Paint()..color = pr.color,
        );
      } else {
        canvas.drawCircle(Offset(pr.x, pr.y), pr.r, Paint()..color = pr.color);
        canvas.drawCircle(Offset(pr.x - 3, pr.y - 3), pr.r * 0.35, Paint()..color = Colors.white);
      }
    }

    for (final bl in _bossBolts) {
      if (bl.warn > 0) {
        final alpha = ((sin(_time * 36) * 0.5 + 0.5) * 180).toInt();
        canvas.drawRect(
          Rect.fromLTWH(bl.x - 16, 0, 32, 12 * kTile),
          Paint()..color = Color.fromARGB(alpha, 253, 224, 71),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(bl.x, 12 * kTile - 4), width: 48, height: 14),
          Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xEEEF4444),
        );
      } else if (bl.active > 0) {
        canvas.drawRect(
          Rect.fromLTWH(bl.x - 22, 0, 44, 12 * kTile),
          Paint()..color = const Color(0xAAFEF08A),
        );
        canvas.drawRect(
          Rect.fromLTWH(bl.x - 8, 0, 16, 12 * kTile),
          Paint()..color = Colors.white,
        );
      }
    }
  }

  void _drawPlayer(Canvas canvas) {
    if (_invuln > 0 && (_time * 16).floor().isEven && !_dead) return;
    final hero = activeHero;
    _drawShadow(canvas, _px, _py, 50);

    // Active Accelerator Boots lightning aura!
    if (_accelTime > 0) {
      canvas.drawCircle(
        Offset(_px, _py - 36), 52 + sin(_time * 18) * 5,
        Paint()..shader = ui.Gradient.radial(Offset(_px, _py - 36), 58, [const Color(0x7738BDF8), const Color(0x33FDE047), Colors.transparent], [0, 0.5, 1]),
      );
    } else if (_combo >= 5) {
      canvas.drawCircle(Offset(_px, _py - 38), 52, Paint()..shader = ui.Gradient.radial(Offset(_px, _py - 38), 52, [const Color(0x77FEF08A), Colors.transparent]));
    }

    ui.Image? sprite;
    double bob = 0, tilt = 0, shearX = 0, dynSqX = _sqX, dynSqY = _sqY;
    final runImg = spriteMap[hero.runAsset];
    final jumpImg = spriteMap[hero.jumpAsset];
    final idleImg = spriteMap[hero.idleAsset];

    if (_dead) {
      sprite = jumpImg;
      tilt = _time * 12.0;
      dynSqX = 0.94;
      dynSqY = 0.94;
    } else if (_wallSlideDir != 0) {
      sprite = idleImg;
      tilt = -_wallSlideDir * 0.22;
      shearX = _wallSlideDir * 0.14;
      dynSqY *= 1.06;
      dynSqX *= 0.92;
    } else if (!_grounded) {
      sprite = jumpImg;
      // Expressive jump rise / apex hang / fall stretch
      final vNorm = (_pvy / 680.0).clamp(-1.0, 1.0);
      tilt = (vNorm * 0.16) + (_pvx / 320.0) * 0.08;
      shearX = (-_pvx / 300.0) * 0.14;
      if (_pvy < -120) {
        dynSqY *= 1.12;
        dynSqX *= 0.90;
      } else if (_pvy > 180) {
        dynSqY *= 1.08;
        dynSqX *= 0.93;
      } else {
        dynSqY *= 0.96;
        dynSqX *= 1.05;
      }
      if (hero.id == 'luma' || hero.id == 'emberdragon') {
        bob = sin(_time * 16) * 4;
      }
    } else if (_skidding) {
      sprite = runImg;
      tilt = -0.22;
      shearX = 0.22;
      dynSqX *= 1.14;
      dynSqY *= 0.88;
    } else if (_pvx.abs() > 12) {
      final spdR = (_pvx.abs() / 150.0).clamp(0.25, 1.8);
      final strideWave = sin(_stridePhase * 1.18);
      final hopAmp = hero.id == 'terrafrog' ? -15.0 : hero.id == 'luma' ? -13.0 : -10.5;
      bob = strideWave.abs() * hopAmp * min(1.2, spdR);
      // Forward sprint lean + rhythmic sway so EVERY hero visibly runs instead of sliding like a sticker!
      tilt = 0.075 * spdR + strideWave * 0.085 + (_boostRamp * 0.10);
      shearX = -0.09 * spdR - (_boostRamp * 0.09);
      dynSqY *= 1.0 + strideWave.abs() * 0.09 - (1.0 - strideWave.abs()) * 0.07;
      dynSqX *= 1.0 - strideWave.abs() * 0.05 + (1.0 - strideWave.abs()) * 0.05;
      sprite = (hero.id == 'hari' && _pvx.abs() > 140 && strideWave.abs() > 0.82) ? jumpImg : runImg;
    } else {
      sprite = idleImg;
      final breath = sin(_time * 3.6) * 0.042;
      dynSqY *= 1.0 + breath;
      dynSqX *= 1.0 - breath * 0.55;
      tilt = sin(_time * 2.1) * 0.032;
      bob = sin(_time * 3.6) * -1.8;
    }
    if (sprite == null) return;

    final paint = hero.tint != null
        ? (Paint()..colorFilter = ColorFilter.mode(hero.tint!, BlendMode.srcATop))
        : null;

    final targetH = switch (hero.id) {
      'blazefox' => 76.0,
      'terrafrog' => 70.0,
      'voltcat' => 76.0,
      'frostcub' => 72.0,
      'emberdragon' => 78.0,
      'luma' => 62.0,
      'novapaladin' => 82.0,
      _ => 80.0,
    };

    // Animated hero-specific secondary visual behind sprite!
    if (hero.id == 'emberdragon') {
      final flap = sin(_time * (_grounded ? 9.0 : 22.0)) * 0.45;
      canvas.save();
      canvas.translate(_px - _facing * 12, _py - 42 + bob);
      canvas.rotate(-_facing * (0.25 + flap));
      canvas.drawOval(const Rect.fromLTWH(-20, -10, 26, 16), Paint()..color = const Color(0x882DD4BF));
      canvas.restore();
    } else if (hero.id == 'novapaladin' && (_pvx.abs() > 25 || !_grounded)) {
      final wave = sin(_time * 16) * 8;
      final cape = Path()
        ..moveTo(_px - _facing * 8, _py - 50 + bob)
        ..quadraticBezierTo(_px - _facing * 30, _py - 34 + wave, _px - _facing * 42, _py - 18 + wave * 0.6)
        ..lineTo(_px - _facing * 24, _py - 16)
        ..close();
      canvas.drawPath(cape, Paint()..color = const Color(0x77FDE047));
    } else if (hero.id == 'blazefox' && _pvx.abs() > 25) {
      final wave = sin(_time * 18) * 6;
      canvas.drawCircle(Offset(_px - _facing * 26, _py - 36 + wave), 14, Paint()..shader = ui.Gradient.radial(Offset(_px - _facing * 26, _py - 36 + wave), 14, [const Color(0x88FB923C), Colors.transparent]));
    }

    // Nova Paladin's active Solar Aura golden pulse ring!
    if (hero.id == 'novapaladin') {
      final pulse = 44.0 + sin(_time * 4.5) * 6.0;
      canvas.drawCircle(
        Offset(_px, _py - 34), pulse,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 2.0..color = const Color(0x66FDE047),
      );
    }

    canvas.save();
    canvas.translate(_px, _py + bob);
    canvas.scale(_facing * (hero.flipDefault ? -1 : 1) * dynSqX, dynSqY);
    if (shearX != 0) {
      canvas.transform(Float64List.fromList([
        1, 0, 0, 0,
        shearX, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
      ]));
    }
    canvas.rotate(tilt);
    _drawArticulatedHero(canvas, hero.id, sprite, targetH, yOff: 2, paint: paint);
    canvas.restore();

    // Animated hero-specific secondary visual in front of sprite!
    if (hero.id == 'terrafrog') {
      final lx = _px + _facing * 22 + sin(_time * 4.5) * 4;
      final ly = _py - 32 + cos(_time * 5.2) * 5 + bob;
      canvas.drawCircle(Offset(lx, ly), 14, Paint()..shader = ui.Gradient.radial(Offset(lx, ly), 14, const [Color(0xCCFEF08A), Color(0x444ADE80), Colors.transparent], const [0.0, 0.5, 1.0]));
      canvas.drawCircle(Offset(lx, ly), 3.5, Paint()..color = const Color(0xFFFEF9C3));
    } else if (hero.id == 'voltcat' && (_pvx.abs() > 40 || _boostRamp > 0.2)) {
      final zap = Path()
        ..moveTo(_px - _facing * 12, _py - 28 + sin(_time * 30) * 6)
        ..lineTo(_px - _facing * 24, _py - 20 + cos(_time * 34) * 5)
        ..lineTo(_px - _facing * 16, _py - 12);
      canvas.drawPath(zap, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = const Color(0xEEFDE047));
    } else if (hero.id == 'frostcub') {
      for (int k = 0; k < 2; k++) {
        final ang = _time * 2.8 + k * pi;
        final fx = _px + cos(ang) * 32;
        final fy = _py - 36 + sin(ang * 1.4) * 14 + bob;
        canvas.drawCircle(Offset(fx, fy), 3.2, Paint()..color = const Color(0xDDE0F2FE));
      }
    } else if (hero.id == 'luma') {
      for (int k = 0; k < 2; k++) {
        final ang = _time * 3.6 + k * pi;
        final fx = _px + cos(ang) * 30;
        final fy = _py - 34 + sin(ang) * 12 + bob;
        canvas.drawCircle(Offset(fx, fy), 3.0, Paint()..color = const Color(0xEEFEF08A));
      }
    }

    // Active Shield Bubble Aura!
    if (_shield) {
      canvas.drawCircle(
        Offset(_px, _py - 36), 44 + sin(_time * 8) * 2,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 3.2..color = const Color(0xCC4ADE80),
      );
    }
  }

  /// Pixel-accurate articulated leg rig for all 6 bipedal single-PNG 3D heroes
  /// (keeps original 3D artwork 100% crisp while giving real alternating leg strides!).
  void _drawArticulatedHero(
    Canvas canvas,
    String heroId,
    ui.Image img,
    double targetH, {
    double yOff = 0,
    Paint? paint,
  }) {
    // Pixel-verified (hipY, splitX, leftHipX, rightHipX) measured at zero-alpha troughs
    final cfg = switch (heroId) {
      'blazefox' => (0.87, 0.62, 0.52, 0.74),
      'terrafrog' => (0.77, 0.57, 0.34, 0.72),
      'voltcat' => (0.74, 0.56, 0.38, 0.70),
      'frostcub' => (0.86, 0.51, 0.36, 0.66),
      'emberdragon' => (0.86, 0.55, 0.42, 0.74),
      'novapaladin' => (0.84, 0.64, 0.51, 0.79),
      _ => null,
    };

    // Hari (3 native 3D poses), Luma (floating star guardian), or idle stand: draw seamlessly!
    if (cfg == null || (_grounded && !_skidding && _pvx.abs() <= 14 && !_dead)) {
      _drawSprite(canvas, img, targetH, yOff: yOff, paint: paint);
      return;
    }

    final (hipY, splitX, lHipX, rHipX) = cfg;
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final asp = iw / ih;
    final w = targetH * asp;
    final leftX = -w / 2;
    final topY = -targetH + yOff;
    final pnt = (paint ?? Paint())..filterQuality = FilterQuality.medium;

    // Compute per-leg swing angle, lift, and horizontal stride offset
    double lRot = 0, rRot = 0, lDx = 0, rDx = 0, lDy = 0, rDy = 0;
    if (_wallSlideDir != 0) {
      lRot = -0.35; rRot = 0.25; lDy = -3.0; rDy = 1.0;
    } else if (!_grounded) {
      // Dynamic mid-air kick pose!
      if (_pvy < -60) {
        lRot = -0.52; rRot = 0.42; lDx = -2.5; rDx = 3.5; lDy = 1.5; rDy = -4.5;
      } else {
        lRot = -0.36; rRot = 0.38; lDx = -2.0; rDx = 2.5; lDy = -1.5; rDy = -2.5;
      }
    } else if (_skidding) {
      lRot = -0.30; rRot = 0.36; lDx = -2.0; rDx = 4.0;
    } else {
      // Smooth alternating running/sprinting leg cycle synced to _stridePhase!
      final spd = (_pvx.abs() / 160.0).clamp(0.45, 1.45);
      final s = sin(_stridePhase * 1.45);
      lRot = -s * 0.46 * spd;
      rRot = s * 0.46 * spd;
      lDx = s * 4.8 * spd;
      rDx = -s * 4.8 * spd;
      lDy = -max(0.0, s) * 6.0 * spd;
      rDy = -max(0.0, -s) * 6.0 * spd;
    }

    void drawLeg(double srcX0, double srcX1, double pivotFracX, double rot, double dx, double dy) {
      final src = Rect.fromLTRB(srcX0 * iw, (hipY - 0.025) * ih, srcX1 * iw, ih);
      final dst = Rect.fromLTRB(leftX + srcX0 * w, topY + (hipY - 0.025) * targetH, leftX + srcX1 * w, topY + targetH);
      final pivX = leftX + pivotFracX * w;
      final pivY = topY + hipY * targetH;
      canvas.save();
      canvas.translate(pivX + dx, pivY + dy);
      canvas.rotate(rot);
      canvas.translate(-pivX, -pivY);
      canvas.drawImageRect(img, src, dst, pnt);
      canvas.restore();
    }

    // Back leg behind, then front leg, then seamless upper body on top (zero seam gap!)
    drawLeg(0.0, splitX, lHipX, lRot, lDx, lDy);
    drawLeg(splitX, 1.0, rHipX, rRot, rDx, rDy);

    final bodySrc = Rect.fromLTRB(0, 0, iw, (hipY + 0.028) * ih);
    final bodyDst = Rect.fromLTRB(leftX, topY, leftX + w, topY + (hipY + 0.028) * targetH);
    canvas.drawImageRect(img, bodySrc, bodyDst, pnt);
  }

  void _drawParticles(Canvas canvas) {
    for (final pt in _parts) {
      canvas.drawCircle(Offset(pt.x, pt.y), pt.r, Paint()..color = pt.color.withAlpha((pt.life / pt.maxLife * 255).clamp(0, 255).toInt()));
    }
    for (final pp in _pops) {
      final tp = TextPainter(
        text: TextSpan(
          text: pp.text,
          style: TextStyle(fontSize: 17 * pp.scale, fontWeight: FontWeight.w900, color: pp.color, shadows: const [Shadow(blurRadius: 6, color: Colors.black87, offset: Offset(0, 2))]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pp.x - tp.width / 2, pp.y - tp.height / 2));
    }
  }
}
