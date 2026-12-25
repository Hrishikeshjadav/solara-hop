import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_service.dart';
import 'levels.dart';
import 'save_service.dart';
import 'themes.dart';

class HudSnapshot {
  final int levelNum;
  final int worldIdx;
  final String title;
  final int coins;
  final int levelCoins;
  final int lives;
  final int score;
  final double time;
  final List<bool> stars;
  final int combo;
  final double comboRatio;
  final bool isBoss;

  const HudSnapshot({
    required this.levelNum,
    required this.worldIdx,
    required this.title,
    required this.coins,
    required this.levelCoins,
    required this.lives,
    required this.score,
    required this.time,
    required this.stars,
    required this.combo,
    required this.comboRatio,
    required this.isBoss,
  });
}

class ClearResult {
  final LevelData level;
  final int stars;
  final int coins;
  final double time;
  final int score;
  const ClearResult(this.level, this.stars, this.coins, this.time, this.score);
}

class _Coin {
  double x, y, phase;
  bool collected = false;
  _Coin(this.x, this.y, this.phase);
}

class _PopCoin {
  double x, y, vy, life = 0.65;
  _PopCoin(this.x, this.y) : vy = -380;
}

class _StarItem {
  double x, y, phase;
  int idx;
  bool collected = false;
  _StarItem(this.x, this.y, this.idx, this.phase);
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
  double w = 96, h = 112, sx = 1, sy = 1, phase = 0;
  int hp, maxHp;
  bool grounded = true, alive = true;
  _BossState(this.x, this.y, this.hp, this.speed, this.minX, this.maxX, this.jumpCd)
      : maxHp = hp,
        vx = -speed,
        jumpTimer = jumpCd;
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
      : life = 0.9,
        maxLife = 0.9;
}

class _Ghost {
  double x, y, facing, life;
  _Ghost(this.x, this.y, this.facing) : life = 0.22;
}

class _Crumble {
  double timer = 0.65;
  double respawn = 3.2;
  bool broken = false;
}

class SolaraFlameGame extends FlameGame {
  final SaveData save;
  final AudioService audio;
  final void Function(HudSnapshot) onHud;
  final void Function(ClearResult) onClear;
  final VoidCallback onGameOver;
  final void Function(double progress, String label)? onLoadProgress;
  final VoidCallback? onAssetsReady;

  SolaraFlameGame({
    required this.save,
    required this.audio,
    required this.onHud,
    required this.onClear,
    required this.onGameOver,
    this.onLoadProgress,
    this.onAssetsReady,
  });

  // Preloaded 3D-rendered Flame sprites
  ui.Image? imgSolRun, imgSolJump, imgSolIdle, imgLuma, imgPuff, imgBeetle, imgBat, imgBoss, imgQBlock;
  final Map<int, ui.Image> bgImages = {};

  LevelData level = buildLevel(1);
  WorldTheme theme = kWorldThemes[0];

  bool isPlaying = false;
  bool isDemo = true;
  bool assetsLoaded = false;

  double _time = 0, _runTime = 0, _acc = 0, _hudTick = 0;
  double _camX = 0, _camY = 0, _scale = 1, _viewW = 960, _viewH = 540;
  double _shake = 0, _hitstop = 0, _flash = 0;

  // Player state (calm, crisp, Mario-like mobile platformer tuning!)
  double _px = 0, _py = 0, _pvx = 0, _pvy = 0;
  final double _pw = 34, _ph = 46;
  double _facing = 1, _coyote = 0, _jumpBuf = 0, _dashTimer = 0, _dashCd = 0;
  double _sqX = 1, _sqY = 1, _stridePhase = 0, _stepDustTimer = 0;
  double _invuln = 0, _deathTimer = 0;
  int _jumpsLeft = 1;
  bool _grounded = false, _airDash = true, _slamming = false, _dead = false;
  double _respX = 0, _respY = 0;
  bool _cpLit = false;

  // Companion Luma (follows Sol smoothly in-world!)
  double _lumaX = 0, _lumaY = 0, _lumaJoy = 0;

  // Inputs
  bool inLeft = false, inRight = false, inDown = false, inJumpHeld = false, inJumpPressed = false, inDashPressed = false;

  // Progression state
  int _lives = 5, _score = 0, _lvlCoins = 0, _combo = 0;
  double _comboTimer = 0;
  List<bool> _lvlStars = [false, false, false];
  bool _bossDefeated = false;

  final List<_Coin> _coins = [];
  final List<_PopCoin> _popCoins = [];
  final List<_StarItem> _stars = [];
  final List<_Enemy> _enemies = [];
  final List<_MovingPlat> _lifts = [];
  final Map<String, _Crumble> _crumbles = {};
  final Map<String, double> _bumps = {};
  final List<_Particle> _parts = [];
  final List<_AmbientDot> _ambient = [];
  final List<_Popup> _pops = [];
  final List<_Ghost> _ghosts = [];
  _BossState? _boss;

  final Random _rng = Random();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final steps = <(String, Future<void> Function())>[
      ('Loading Sol 3D hero...', () async {
        imgSolIdle = await images.load('sol_idle.png');
        imgSolRun = await images.load('sol_run.png');
        imgSolJump = await images.load('sol_jump.png');
      }),
      ('Loading Luma companion...', () async {
        imgLuma = await images.load('luma_guide.png');
      }),
      ('Loading enemies & Boss Titan...', () async {
        imgPuff = await images.load('enemy_puff.png');
        imgBeetle = await images.load('enemy_beetle.png');
        imgBat = await images.load('enemy_bat.png');
        imgBoss = await images.load('boss_titan.png');
      }),
      ('Loading golden blocks & worlds...', () async {
        imgQBlock = await images.load('tile_question.png');
        bgImages[0] = await images.load('bg_0.jpg');
      }),
      ('Pre-warming World 2–5 vistas...', () async {
        for (int i = 1; i <= 4; i++) {
          bgImages[i] = await images.load('bg_$i.jpg');
        }
      }),
      ('Preparing 100 story stages...', () async {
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
    onLoadProgress?.call(1.0, 'Ready to play!');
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
    inDashPressed = false;
  }

  void loadLevel(int num, {bool demo = false}) {
    clearInputs();
    level = buildLevel(num);
    theme = kWorldThemes[level.worldIdx];
    _ensureBg(level.worldIdx);
    isDemo = demo;
    isPlaying = !demo;
    _runTime = 0;
    _lvlCoins = 0;
    _lvlStars = [false, false, false];
    _combo = 0;
    _comboTimer = 0;
    _shake = 0;
    _hitstop = 0;
    _flash = 0;
    _cpLit = false;
    _bossDefeated = false;
    _crumbles.clear();
    _bumps.clear();
    _parts.clear();
    _popCoins.clear();
    _pops.clear();
    _ghosts.clear();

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
    _dashCd = 0;
    _invuln = 0;
    _coyote = 0;
    _jumpBuf = 0;
    _sqX = 1;
    _sqY = 1;
    _stridePhase = 0;
    _stepDustTimer = 0;
    _jumpsLeft = 1;
    _airDash = true;

    _coins
      ..clear()
      ..addAll(level.coins.asMap().entries.map((e) => _Coin(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key * 0.45)));
    _stars
      ..clear()
      ..addAll(level.stars.asMap().entries.map((e) => _StarItem(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key, e.key * 1.1)));
    _enemies
      ..clear()
      ..addAll(level.enemies.map((e) {
        // Calm, fair, super-readable enemy speeds!
        final spd = e.type == 'beetle' ? 58.0 : e.type == 'bat' ? 52.0 : 46.0;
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

    if (level.boss != null) {
      final b = level.boss!;
      // Fair, readable boss pace with generous leap reaction window
      _boss = _BossState(
        b.c * kTile,
        (b.r + 1) * kTile,
        b.hp,
        min(96.0, 68.0 + level.worldIdx * 3.0),
        b.minCol * kTile + 52,
        b.maxCol * kTile - 52,
        max(2.6, 3.8 - level.worldIdx * 0.1),
      );
    } else {
      _boss = null;
    }

    // Ambient floating pollen / snow / embers / sparkles
    _ambient
      ..clear()
      ..addAll(List.generate(
        26,
        (_) => _AmbientDot(
          _rng.nextDouble() * level.cols * kTile,
          _rng.nextDouble() * kLevelRows * kTile,
          2.0 + _rng.nextDouble() * 3.5,
          12 + _rng.nextDouble() * 20,
          _rng.nextDouble() * pi * 2,
        ),
      ));

    _camX = max(0, _px - _viewW * 0.35);
    _camY = max(0, kLevelRows * kTile - _viewH);

    if (!demo) {
      _lives = 5;
      _score = 0;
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

  void pressJump() {
    inJumpHeld = true;
    inJumpPressed = true;
  }

  void releaseJump() => inJumpHeld = false;
  void pressDash() => inDashPressed = true;

  bool _isSolid(int c, int r) {
    if (c < 0 || c >= level.cols) return true;
    if (r < 0 || r >= kLevelRows) return false;
    final ch = level.grid[r][c];
    if (ch == 'X' && (_crumbles['$c,$r']?.broken ?? false)) return false;
    return kSolidTiles.contains(ch);
  }

  void _burst(double x, double y, Color col, int n, {double spd = 210, double grav = 420}) {
    for (int i = 0; i < n; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = spd * (0.35 + _rng.nextDouble() * 0.75);
      _parts.add(_Particle(x, y, cos(a) * sp, sin(a) * sp - 80, 2.8 + _rng.nextDouble() * 4.2, 0.32 + _rng.nextDouble() * 0.32, grav, col));
    }
  }

  void _dust(double x, double y, int count, {double dirX = 0}) {
    for (int i = 0; i < count; i++) {
      _parts.add(_Particle(
        x + (_rng.nextDouble() - 0.5) * 14,
        y - 2,
        dirX * (25 + _rng.nextDouble() * 45) + (_rng.nextDouble() - 0.5) * 35,
        -18 - _rng.nextDouble() * 35,
        3.5 + _rng.nextDouble() * 4.0,
        0.28 + _rng.nextDouble() * 0.2,
        -30,
        const Color(0xBBFFFFFF),
      ));
    }
  }

  void _bumpCombo(int pts, double x, double y, String? label) {
    _combo = min(10, _combo + 1);
    _comboTimer = 3.2;
    final mult = _combo >= 5 ? 2 : 1;
    _score += pts * mult * min(5, (_combo / 2).ceil());
    _lumaJoy = 0.45;
    if (label != null) {
      _pops.add(_Popup(x, y, _combo >= 2 ? '$label x$_combo' : label, _combo >= 5 ? const Color(0xFFFDE047) : Colors.white, scale: _combo >= 5 ? 1.2 : 1.0));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final cdt = dt.clamp(0.0, 0.045);
    _time += cdt;

    if (size.y > 0) {
      _scale = size.y / (11.8 * kTile);
      _viewW = size.x / _scale;
      _viewH = size.y / _scale;
    }

    // Drift ambient particles softly even on title screen
    final totalH = kLevelRows * kTile;
    for (final a in _ambient) {
      a.phase += cdt * 1.4;
      if (level.worldIdx == 3) {
        a.y += a.spd * cdt;
        a.x += sin(a.phase) * 16 * cdt;
        if (a.y > totalH) a.y = -10;
      } else {
        a.y -= a.spd * 0.6 * cdt;
        a.x += cos(a.phase) * 14 * cdt;
        if (a.y < -10) a.y = totalH + 10;
      }
    }

    if (isDemo) {
      final maxPan = max(0.0, level.cols * kTile - _viewW);
      _camX = maxPan > 0 ? (sin(_time * 0.09) * 0.5 + 0.5) * min(maxPan, 420.0) : 0;
      _camY = max(0.0, totalH - _viewH);
      return;
    }

    if (!isPlaying) return;
    if (_hitstop > 0) {
      _hitstop -= cdt;
      return;
    }

    _runTime += cdt;
    _shake = max(0, _shake - cdt * 24);
    _flash = max(0, _flash - cdt * 2.4);
    _lumaJoy = max(0, _lumaJoy - cdt);
    if (_comboTimer > 0) {
      _comboTimer -= cdt;
      if (_comboTimer <= 0) _combo = 0;
    }

    _acc += cdt;
    const step = 1 / 120;
    while (_acc >= step) {
      _stepPhysics(step);
      _acc -= step;
    }

    // Luma smooth spring follow beside Sol's shoulder!
    final tx = _px - _facing * 42;
    final ty = _py - 78 + sin(_time * 4.2) * 8;
    _lumaX += (tx - _lumaX) * min(1, cdt * 5.2);
    _lumaY += (ty - _lumaY) * min(1, cdt * 4.8);
    if (_rng.nextDouble() < 0.14) {
      _parts.add(_Particle(_lumaX, _lumaY, (_rng.nextDouble() - 0.5) * 20, -10 - _rng.nextDouble() * 16, 2.2, 0.35, -10, const Color(0xCC7DD3FC)));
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
      pc.vy += 1200 * cdt;
      pc.y += pc.vy * cdt;
      if (pc.life <= 0) _popCoins.removeAt(i);
    }
    for (int i = _pops.length - 1; i >= 0; i--) {
      final pp = _pops[i];
      pp.life -= cdt;
      pp.y -= 42 * cdt;
      if (pp.life <= 0) _pops.removeAt(i);
    }
    for (int i = _ghosts.length - 1; i >= 0; i--) {
      _ghosts[i].life -= cdt;
      if (_ghosts[i].life <= 0) _ghosts.removeAt(i);
    }

    // Gentle smooth lookahead camera so motion never feels jarring
    final targetX = (_px + _facing * 72 + _pvx * 0.18 - _viewW * 0.40).clamp(0.0, max(0.0, level.cols * kTile - _viewW));
    _camX += (targetX - _camX) * min(1, cdt * 5.2);
    final floorY = max(0.0, totalH - _viewH);
    final targetY = (_py - _viewH * 0.62).clamp(0.0, floorY);
    _camY += (targetY - _camY) * min(1, cdt * 4.5);

    _hudTick += cdt;
    if (_hudTick >= 0.08) {
      _hudTick = 0;
      _emitHud();
    }
  }

  void _stepPhysics(double dt) {
    final gScale = theme.gravityScale;
    final fScale = theme.frictionScale;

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

    _bumps.updateAll((k, v) => v - dt * 55);
    _bumps.removeWhere((k, v) => v <= 0);

    if (_dead) {
      _deathTimer -= dt;
      _pvy += 1700 * dt;
      _py += _pvy * dt;
      if (_deathTimer <= 0) {
        _lives--;
        if (_lives <= 0) {
          isPlaying = false;
          audio.stopMusic();
          onGameOver();
        } else {
          _px = _respX; _py = _respY; _pvx = 0; _pvy = 0;
          _lumaX = _px - 38; _lumaY = _py - 72;
          _dead = false; _invuln = 2.0; _combo = 0; _comboTimer = 0;
        }
      }
      return;
    }

    _coyote = max(0, _coyote - dt);
    _jumpBuf = max(0, _jumpBuf - dt);
    _dashCd = max(0, _dashCd - dt);
    _invuln = max(0, _invuln - dt);

    if (inJumpPressed) { _jumpBuf = 0.16; inJumpPressed = false; }

    final dir = (inRight ? 1.0 : 0.0) - (inLeft ? 1.0 : 0.0);
    final fever = _combo >= 5;
    // Calm, smooth, super-controllable Mario-like running pace!
    final maxSpd = 215.0 + (fever ? 35.0 : 0.0);

    if (inDashPressed) {
      inDashPressed = false;
      if (_dashCd <= 0 && (_airDash || _grounded)) {
        _dashTimer = 0.19; _dashCd = 0.68; _airDash = false; _slamming = false;
        _facing = dir != 0 ? dir : _facing;
        _pvx = _facing * 470; _pvy = -30;
        _sqX = 1.24; _sqY = 0.80;
        audio.playSfx('dash', volume: 0.42);
        HapticFeedback.lightImpact();
        _burst(_px, _py - 28, const Color(0xFF5EEAD4), 8, spd: 160, grav: 90);
      }
    }

    if (_dashTimer > 0) {
      _dashTimer -= dt;
      if (_rng.nextDouble() < 0.5) _ghosts.add(_Ghost(_px, _py, _facing));
    } else {
      final accel = _grounded ? 1050.0 * (0.55 + 0.45 * fScale) : 880.0;
      final decel = _grounded ? 1450.0 * fScale : 460.0;
      if (dir != 0) {
        _facing = dir;
        final turning = _pvx != 0 && _pvx.sign != dir;
        if (turning && _grounded && _pvx.abs() > 95 && _rng.nextDouble() < 0.35) {
          _dust(_px - dir * 8, _py, 1, dirX: -dir);
        }
        _pvx += dir * (turning && _grounded ? 2200.0 * fScale : accel) * dt;
        if (_pvx.abs() > maxSpd) _pvx = dir * max(maxSpd, _pvx.abs() - decel * 0.55 * dt);
      } else {
        if (_pvx.abs() <= decel * dt) {
          _pvx = 0;
        } else {
          _pvx -= _pvx.sign * decel * dt;
        }
      }
    }

    // Crisp graceful Mario jump arc (double-jump included!)
    if (_jumpBuf > 0) {
      if (_coyote > 0) {
        _pvy = -655; _grounded = false; _coyote = 0; _jumpBuf = 0; _slamming = false; _jumpsLeft = 1;
        _sqX = 0.84; _sqY = 1.20;
        audio.playSfx('jump', volume: 0.48);
        HapticFeedback.selectionClick();
        _dust(_px, _py, 4);
      } else if (_jumpsLeft > 0) {
        _pvy = -595; _jumpsLeft--; _jumpBuf = 0; _slamming = false;
        _sqX = 0.80; _sqY = 1.24;
        audio.playSfx('djump', volume: 0.48);
        HapticFeedback.lightImpact();
        _burst(_px, _py - 4, const Color(0xFF5EEAD4), 8, spd: 140, grav: 70);
      }
    }

    if (inDown && !_grounded && !_slamming && _pvy > -140 && _dashTimer <= 0) {
      _slamming = true; _pvy = 840; _pvx *= 0.25;
      _sqX = 0.78; _sqY = 1.28;
      audio.playSfx('dash', volume: 0.42);
    }

    if (_dashTimer <= 0 && !_slamming) {
      double g = 1620.0;
      if (_pvy < 0) {
        if (!inJumpHeld && _pvy < -180) _pvy *= 0.90;
        g = _pvy.abs() < 85 ? 880.0 : 1320.0;
      } else if (_pvy.abs() < 85) {
        g = 880.0;
      }
      _pvy = min(760.0, _pvy + g * gScale * dt);
    }

    // Move X
    _px += _pvx * dt;
    final hw = _pw / 2;
    _px = _px.clamp(hw, level.cols * kTile - hw);
    final topR = ((_py - _ph + 5) / kTile).floor();
    final botR = ((_py - 5) / kTile).floor();
    if (_pvx > 0) {
      final rc = ((_px + hw) / kTile).floor();
      for (int r = topR; r <= botR; r++) {
        if (_isSolid(rc, r)) {
          if (_dashTimer > 0 && level.grid[r][rc] == 'C') { _breakCrate(rc, r); continue; }
          _px = rc * kTile - hw - 0.01; _pvx = 0; break;
        }
      }
    } else if (_pvx < 0) {
      final lc = ((_px - hw) / kTile).floor();
      for (int r = topR; r <= botR; r++) {
        if (_isSolid(lc, r)) {
          if (_dashTimer > 0 && level.grid[r][lc] == 'C') { _breakCrate(lc, r); continue; }
          _px = (lc + 1) * kTile + hw + 0.01; _pvx = 0; break;
        }
      }
    }

    // Move Y
    final wasG = _grounded;
    final prevY = _py;
    _grounded = false;
    _py += _pvy * dt;
    final lc = ((_px - hw + 5) / kTile).floor();
    final rc = ((_px + hw - 5) / kTile).floor();

    if (_pvy >= 0) {
      final br = (_py / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, br)) {
          final ch = level.grid[br][c];
          if (_slamming && ch == 'C') { _breakCrate(c, br); _pvy = -260; continue; }
          _py = br * kTile;
          if (!wasG) {
            if (_slamming) {
              _shake = 7.5;
              audio.playSfx('slam', volume: 0.65);
              HapticFeedback.heavyImpact();
              _burst(_px, _py, const Color(0xFFFBBF24), 16, spd: 260, grav: 210);
              _dust(_px, _py, 6);
              for (final e in _enemies) {
                if (e.alive && hypot(e.x - _px, e.y - _py) < 145) _defeatEnemy(e);
              }
            } else if (_pvy > 180) {
              _sqX = 1.18; _sqY = 0.84;
              _dust(_px, _py, 3);
            }
          }
          _pvy = 0; _grounded = true; _coyote = 0.13; _jumpsLeft = 1; _airDash = true; _slamming = false;
          if (ch == 'X') _crumbles.putIfAbsent('$c,$br', () => _Crumble());
          break;
        }
      }
      if (!_grounded) {
        for (final mp in _lifts) {
          if (_px + hw > mp.x && _px - hw < mp.x + mp.w && prevY <= mp.y + 10 && _py >= mp.y - 2) {
            _py = mp.y; _px += mp.dx; _pvy = 0; _grounded = true;
            _coyote = 0.13; _jumpsLeft = 1; _airDash = true; _slamming = false;
            break;
          }
        }
      }
    } else {
      final tr = ((_py - _ph) / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, tr)) {
          // Friendly corner-nudge so jumping near brick edges glides right past!
          final overlapL = _px + hw - c * kTile;
          final overlapR = (c + 1) * kTile - (_px - hw);
          if (overlapL < 12 && !_isSolid(c - 1, tr)) { _px -= overlapL + 1; continue; }
          if (overlapR < 12 && !_isSolid(c + 1, tr)) { _px += overlapR + 1; continue; }

          final ch = level.grid[tr][c];
          if (ch == 'Q') {
            level.grid[tr][c] = 'U';
            _bumps['$c,$tr'] = 12;
            save.coins += 3; _lvlCoins += 3;
            _popCoins.add(_PopCoin(c * kTile + kTile / 2, tr * kTile));
            audio.playSfx('coin', volume: 0.55);
            _burst(c * kTile + kTile / 2, tr * kTile, const Color(0xFFFDE047), 8);
            _bumpCombo(50, c * kTile + kTile / 2, tr * kTile - 24, '+3');
          } else if (ch == 'C') {
            _breakCrate(c, tr);
          } else {
            _bumps['$c,$tr'] = 7;
          }
          _py = (tr + 1) * kTile + _ph; _pvy = 40; break;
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
        _pvy = _slamming ? -1020 : -910; _grounded = false; _slamming = false; _jumpsLeft = 1; _airDash = true;
        _sqX = 0.78; _sqY = 1.28;
        audio.playSfx('spring', volume: 0.62);
        HapticFeedback.mediumImpact();
        _burst(bc * kTile + kTile / 2, br * kTile + 18, const Color(0xFFFEF08A), 10);
        _bumpCombo(50, _px, _py - 56, 'BOING!');
      } else if (ch == '^' && _invuln <= 0) {
        // Only hurt if overlapping the actual inner sharp spike tips
        final localX = _px - bc * kTile;
        final localY = _py - br * kTile;
        if (localX > 10 && localX < kTile - 10 && localY > 22) {
          _killPlayer();
        }
      }
    }

    if (_py > kLevelRows * kTile + 90) _killPlayer();

    // Smooth stride bounce cycle + running footstep dust puffs!
    _sqX += (1 - _sqX) * min(1, dt * 13);
    _sqY += (1 - _sqY) * min(1, dt * 13);
    if (_grounded && _pvx.abs() > 20) {
      _stridePhase += dt * (6.0 + _pvx.abs() * 0.038);
      _stepDustTimer -= dt;
      if (_stepDustTimer <= 0) {
        _stepDustTimer = max(0.18, 0.34 - _pvx.abs() * 0.0006);
        _dust(_px - _facing * 12, _py, 1, dirX: -_facing);
      }
    } else {
      _stridePhase = 0;
    }

    // Checkpoint
    if (level.checkpoint != null && !_cpLit) {
      final cx = level.checkpoint!.c * kTile + kTile / 2;
      final cy = (level.checkpoint!.r + 1) * kTile;
      if ((_px - cx).abs() < 42 && (_py - cy).abs() < 80) {
        _cpLit = true; _respX = cx; _respY = cy - 12;
        audio.playSfx('star', volume: 0.52);
        HapticFeedback.mediumImpact();
        _burst(cx, cy - 48, const Color(0xFF5EEAD4), 16);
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

    // Coins (auto-magnet during Fever!)
    final mag = fever ? 155.0 : 34.0;
    for (final c in _coins) {
      if (c.collected) continue;
      c.phase += dt * 4.0;
      final dx = _px - c.x, dy = (_py - _ph / 2) - c.y;
      final d = hypot(dx, dy);
      if (d < mag && fever) {
        c.x += (dx / max(1, d)) * 420 * dt;
        c.y += (dy / max(1, d)) * 420 * dt;
      }
      if (d < 34) {
        c.collected = true; _lvlCoins++; save.coins++;
        audio.playSfx('coin', volume: 0.38);
        _bumpCombo(10, c.x, c.y - 12, null);
        _burst(c.x, c.y, const Color(0xFFFDE047), 5, spd: 120, grav: 130);
      }
    }

    // Stars
    for (final s in _stars) {
      if (s.collected) continue;
      s.phase += dt * 2.8;
      if (hypot(_px - s.x, (_py - _ph / 2) - s.y) < 42) {
        s.collected = true; _lvlStars[s.idx] = true; _score += 500;
        _flash = 0.20;
        audio.playSfx('star', volume: 0.62);
        HapticFeedback.mediumImpact();
        _burst(s.x, s.y, const Color(0xFFFDE047), 18, spd: 250, grav: 150);
        _pops.add(_Popup(s.x, s.y - 24, 'STAR!', const Color(0xFFFDE047), scale: 1.35));
      }
    }

    // Enemies
    for (final e in _enemies) {
      if (!e.alive) {
        if (e.squish > 0) e.squish -= dt;
        continue;
      }
      e.phase += dt * 3.4;
      if (e.type == 'bat') {
        e.x += e.vx * dt;
        e.y = e.baseY + sin(e.phase * 1.15) * 28;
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
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= e.y - e.h * 0.36;
        if (_dashTimer > 0) {
          _defeatEnemy(e);
        } else if (stomp) {
          _pvy = inJumpHeld ? -680 : -520;
          _airDash = true; _jumpsLeft = 1; _slamming = false;
          _sqX = 1.22; _sqY = 0.80;
          _defeatEnemy(e);
        } else if (_invuln <= 0) {
          _killPlayer();
        }
      }
    }

    // Boss Titan
    if (_boss != null && _boss!.alive) {
      final b = _boss!;
      b.phase += dt * 3.2;
      b.hurtTimer = max(0, b.hurtTimer - dt);
      b.sx += (1 - b.sx) * min(1, dt * 10);
      b.sy += (1 - b.sy) * min(1, dt * 10);
      if (b.telegraph > 0) {
        b.telegraph -= dt;
        if (b.telegraph <= 0) {
          b.vy = -560; b.grounded = false;
          b.vx = (_px < b.x ? -1 : 1) * b.speed * 1.4;
          b.sx = 0.85; b.sy = 1.18;
        }
      } else {
        b.jumpTimer -= dt;
        if (b.grounded && b.jumpTimer <= 0) {
          b.telegraph = 0.72; b.jumpTimer = b.jumpCd; b.vx *= 0.2;
        }
      }
      b.x += b.vx * dt;
      if (b.x < b.minX) { b.x = b.minX; b.vx = b.vx.abs(); }
      if (b.x > b.maxX) { b.x = b.maxX; b.vx = -b.vx.abs(); }
      b.vy += 1280 * dt; b.y += b.vy * dt;
      const floorY = 12 * kTile;
      if (b.y >= floorY) {
        if (!b.grounded) { _shake = 6.5; _dust(b.x, b.y, 6); }
        b.y = floorY; b.vy = 0; b.grounded = true;
      }

      if ((_px - b.x).abs() < (_pw + b.w) * 0.40 && ((_py - _ph / 2) - (b.y - b.h / 2)).abs() < (_ph + b.h) * 0.42) {
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= b.y - b.h * 0.48;
        if (stomp && b.hurtTimer <= 0) {
          b.hp--; b.hurtTimer = 1.05; b.sx = 1.28; b.sy = 0.74;
          _pvy = -700; _airDash = true; _slamming = false;
          _hitstop = 0.05; _shake = 9;
          audio.playSfx('slam', volume: 0.68);
          HapticFeedback.heavyImpact();
          _burst(b.x, b.y - b.h / 2, const Color(0xFFFBBF24), 22, spd: 300, grav: 240);
          _bumpCombo(250, b.x, b.y - b.h - 24, b.hp <= 0 ? 'TITAN KO!' : 'SMASH!');
          if (b.hp <= 0) {
            b.alive = false; _bossDefeated = true; _flash = 0.40; _score += 1500; save.coins += 50;
            audio.playSfx('star', volume: 0.72);
            _pops.add(_Popup(b.x, b.y - 100, 'PORTAL OPEN! +50', const Color(0xFFFDE047), scale: 1.4));
          }
        } else if (_invuln <= 0 && b.hurtTimer <= 0) {
          _killPlayer();
        }
      }
    }
  }

  double hypot(double a, double b) => sqrt(a * a + b * b);

  void _breakCrate(int c, int r) {
    level.grid[r][c] = '.';
    _shake = 4.0; save.coins += 2; _lvlCoins += 2;
    _popCoins.add(_PopCoin(c * kTile + kTile / 2, r * kTile));
    audio.playSfx('stomp', volume: 0.5);
    _burst(c * kTile + kTile / 2, r * kTile + kTile / 2, const Color(0xFFF7C97B), 10);
    _bumpCombo(30, c * kTile + kTile / 2, r * kTile, '+2');
  }

  void _defeatEnemy(_Enemy e) {
    e.alive = false; e.squish = 0.45;
    _hitstop = 0.03; _shake = 4.0;
    audio.playSfx('stomp', volume: 0.58);
    HapticFeedback.mediumImpact();
    _burst(e.x, e.y - 18, const Color(0xFFFDE047), 12, spd: 220, grav: 320);
    _bumpCombo(100, e.x, e.y - 36, 'POW!');
  }

  void _killPlayer() {
    if (_dead) return;
    _dead = true; _deathTimer = 1.05; _pvx = 0; _pvy = -480;
    _shake = 8; _flash = 0.32;
    audio.playSfx('hurt', volume: 0.62);
    HapticFeedback.heavyImpact();
    _burst(_px, _py - 28, const Color(0xFFFB923C), 16);
  }

  void _completeLevel() {
    clearInputs();
    isPlaying = false;
    audio.stopMusic();
    audio.playSfx('clear', volume: 0.7);
    HapticFeedback.heavyImpact();
    final stCount = max(1, _lvlStars.where((e) => e).length);
    final prev = save.stars['${level.levelNum}'] ?? 0;
    if (stCount > prev) save.stars['${level.levelNum}'] = stCount;
    if (level.levelNum >= save.unlockedLevel && level.levelNum < 100) {
      save.unlockedLevel = level.levelNum + 1;
    }
    if (level.isBoss) save.shards.add(level.worldIdx);
    final bonus = stCount * 200 + (_runTime < level.parTime ? 300 : 0);
    _score += bonus;
    save.totalScore += _score;
    save.coins += stCount * 10;
    save.persist();
    onClear(ClearResult(level, stCount, _lvlCoins, _runTime, _score));
  }

  void _emitHud() {
    onHud(HudSnapshot(
      levelNum: level.levelNum, worldIdx: level.worldIdx, title: level.title,
      coins: save.coins, levelCoins: _lvlCoins, lives: _lives, score: _score,
      time: _runTime, stars: List<bool>.from(_lvlStars), combo: _combo,
      comboRatio: (_comboTimer / 3.2).clamp(0.0, 1.0), isBoss: level.isBoss,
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

    // Soft ambient biome particles behind action
    final dotCol = level.worldIdx == 3 ? const Color(0xCCFFFFFF) : level.worldIdx == 8 ? const Color(0xCCFFAA55) : const Color(0xAAFFF6CC);
    for (final a in _ambient) {
      if (a.x < _camX - 30 || a.x > _camX + _viewW + 30) continue;
      canvas.drawCircle(Offset(a.x, a.y), a.r, Paint()..color = dotCol);
    }

    _drawTiles(canvas);
    _drawMovingPlatforms(canvas);
    _drawGoalAndCheckpoint(canvas);
    _drawCoinsAndStars(canvas);
    _drawEnemies(canvas);
    if (_boss != null && _boss!.alive) _drawBoss(canvas);

    // Dash Afterimage ghosts
    for (final g in _ghosts) {
      if (imgSolRun != null) {
        canvas.save();
        canvas.translate(g.x, g.y);
        canvas.scale(g.facing, 1);
        _drawSprite(canvas, imgSolRun!, 80, yOff: 2, paint: Paint()..color = Color.fromRGBO(94, 234, 212, g.life * 2.2));
        canvas.restore();
      }
    }

    // Companion Luma flying alive beside Sol!
    if (!isDemo && imgLuma != null) {
      final lx = _lumaX;
      final ly = _lumaY;
      final glowR = _lumaJoy > 0 ? 44.0 : 30.0;
      canvas.drawCircle(
        Offset(lx, ly),
        glowR,
        Paint()..shader = ui.Gradient.radial(Offset(lx, ly), glowR, [const Color(0x887DD3FC), Colors.transparent]),
      );
      canvas.save();
      canvas.translate(lx, ly);
      canvas.rotate(sin(_time * 3.8) * 0.12 + (_lumaJoy > 0 ? sin(_time * 24) * 0.25 : 0));
      final ls = 1.0 + sin(_time * 5.0) * 0.06 + (_lumaJoy > 0 ? 0.15 : 0);
      canvas.scale(_facing * ls, ls);
      _drawSprite(canvas, imgLuma!, 40, yOff: 20);
      canvas.restore();
    }

    _drawPlayer(canvas);
    _drawParticles(canvas);
    canvas.restore();

    if (_flash > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, sw, sh), Paint()..color = Color.fromRGBO(255, 250, 210, _flash));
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

  void _drawTiles(Canvas canvas) {
    final startC = max(0, (_camX / kTile).floor() - 1);
    final endC = min(level.cols - 1, ((_camX + _viewW) / kTile).ceil() + 1);
    final p = Paint();

    for (int r = 0; r < kLevelRows; r++) {
      for (int c = startC; c <= endC; c++) {
        final ch = level.grid[r][c];
        if (ch == '.') continue;
        if (ch == 'X' && (_crumbles['$c,$r']?.broken ?? false)) continue;

        double x = c * kTile;
        final y = r * kTile - (_bumps['$c,$r'] ?? 0);
        if (ch == 'X' && _crumbles.containsKey('$c,$r')) x += sin(_time * 55) * 3;
        final rect = Rect.fromLTWH(x, y, kTile + 0.5, kTile + 0.5);

        if (ch == 'B' || ch == 'Q' || ch == 'C' || ch == 'F' || ch == 'X' || ch == 'U') {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + 7, kTile, ch == 'F' ? 22 : kTile), const Radius.circular(7)),
            Paint()..color = const Color(0x42000B18),
          );
        }

        if (ch == 'Q' && imgQBlock != null) {
          final pulse = sin(_time * 5 + c) * 1.2;
          canvas.drawImageRect(
            imgQBlock!,
            Rect.fromLTWH(0, 0, imgQBlock!.width.toDouble(), imgQBlock!.height.toDouble()),
            Rect.fromLTWH(x, y + pulse, kTile + 0.5, kTile + 0.5),
            p..filterQuality = FilterQuality.medium,
          );
        } else if (ch == 'U') {
          _drawBevelBox(canvas, rect, const Color(0xFF9C846E), const Color(0xFF6B5542), const Color(0xFF3E2F22));
        } else if (ch == 'G' || ch == 'O') {
          _drawBevelBox(canvas, rect, ch == 'O' ? theme.brickLight : theme.bodyLight, ch == 'O' ? theme.brickDark : theme.bodyMain, theme.bodyDark, r: 0);
          final capRect = Rect.fromLTWH(x, y, kTile + 0.5, 19);
          final capG = ui.Gradient.linear(Offset(x, y), Offset(x, y + 20), [theme.topLight, theme.topMain, theme.topDark], [0, 0.4, 1]);
          canvas.drawRect(Rect.fromLTWH(x, y + 14, kTile + 0.5, 10), Paint()..color = const Color(0x40000000));
          canvas.drawRRect(RRect.fromRectAndRadius(capRect, const Radius.circular(4)), Paint()..shader = capG);
          canvas.drawRect(Rect.fromLTWH(x, y, kTile + 0.5, 4), Paint()..color = const Color(0x66FFFFFF));
        } else if (ch == 'D') {
          _drawBevelBox(canvas, rect, theme.bodyLight, theme.bodyMain, theme.bodyDark, r: 0);
        } else if (ch == 'B') {
          _drawBevelBox(canvas, rect, theme.brickLight, theme.brickMain, theme.brickDark);
          canvas.drawLine(Offset(x + 2, y + kTile / 2), Offset(x + kTile - 2, y + kTile / 2), Paint()..color = theme.brickDark..strokeWidth = 2.5);
          canvas.drawLine(Offset(x + kTile / 2, y + 2), Offset(x + kTile / 2, y + kTile / 2), Paint()..color = theme.brickDark..strokeWidth = 2.5);
        } else if (ch == 'C') {
          _drawBevelBox(canvas, rect, const Color(0xFFFBD185), const Color(0xFFD18E36), const Color(0xFF7A4B14));
          canvas.drawLine(Offset(x + 8, y + 8), Offset(x + kTile - 8, y + kTile - 8), Paint()..color = const Color(0xFF7A4B14)..strokeWidth = 4);
        } else if (ch == 'X') {
          _drawBevelBox(canvas, rect, const Color(0xFFF3C6A0), const Color(0xFFB57250), const Color(0xFF5A311E));
        } else if (ch == 'F') {
          final fr = Rect.fromLTWH(x, y, kTile + 0.5, 22);
          _drawBevelBox(canvas, fr, theme.topLight, theme.topMain, theme.bodyDark, r: 6);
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
      final wave = sin(_time * 7) * 4;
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
      canvas.drawArc(
        Rect.fromCenter(center: Offset(gx, gy - 62), width: 64, height: 82),
        _time * 3.0, pi * 1.35, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Colors.white70,
      );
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
      final glow = ui.Gradient.radial(Offset(s.x, sy), 34, [const Color(0xEEFFF9C4), const Color(0x66FBBF24), Colors.transparent], [0, 0.5, 1]);
      canvas.drawCircle(Offset(s.x, sy), 34, Paint()..shader = glow);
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
      if (!e.alive) {
        if (e.squish > 0) {
          final img = e.type == 'beetle' ? imgBeetle : (e.type == 'bat' ? imgBat : imgPuff);
          if (img != null) {
            canvas.save();
            canvas.translate(e.x, e.y);
            canvas.scale(1.3, 0.25);
            _drawSprite(canvas, img, 56, yOff: 2, paint: Paint()..color = Color.fromRGBO(255, 255, 255, (e.squish / 0.45).clamp(0.0, 1.0)));
            canvas.restore();
          }
        }
        continue;
      }
      if (e.x < _camX - 90 || e.x > _camX + _viewW + 90) continue;
      if (e.type != 'bat') _drawShadow(canvas, e.x, e.y, 48);

      final hop = e.type == 'bat' ? 0.0 : sin(e.phase * 2.4).abs() * -7.0;
      final rock = e.type == 'bat' ? sin(e.phase * 5.0) * 0.08 : sin(e.phase * 2.4) * 0.07;
      final sqY = e.type == 'bat' ? (1.0 + sin(e.phase * 6.0) * 0.14) : (1.0 + sin(e.phase * 2.4) * 0.07);
      final sqX = 1.0 / sqY;

      canvas.save();
      canvas.translate(e.x, e.y + hop);
      canvas.rotate(rock);
      final facingFlip = (e.type == 'beetle') ? (e.vx >= 0 ? 1.0 : -1.0) : (e.vx >= 0 ? -1.0 : 1.0);
      canvas.scale(facingFlip * sqX, sqY);
      final img = e.type == 'beetle' ? imgBeetle : (e.type == 'bat' ? imgBat : imgPuff);
      if (img != null) {
        _drawSprite(canvas, img, e.type == 'bat' ? 54 : e.type == 'beetle' ? 58 : 58, yOff: 2);
      }
      canvas.restore();
    }
  }

  void _drawBoss(Canvas canvas) {
    final b = _boss!;
    _drawShadow(canvas, b.x, b.y, 128);
    if (b.telegraph > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(b.x, b.y - 2), width: 142 + sin(_time * 22) * 18, height: 24),
        Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xCCEF4444),
      );
    }
    final breathe = sin(b.phase * 1.4) * 0.03;
    final stompRock = sin(b.phase * 1.8) * 0.04;
    canvas.save();
    canvas.translate(b.x, b.y + sin(b.phase * 1.8).abs() * -5);
    canvas.rotate(stompRock);
    canvas.scale((b.vx >= 0 ? -1.0 : 1.0) * b.sx, b.sy + breathe);
    if (imgBoss != null) {
      final flash = b.hurtTimer > 0 && (_time * 20).floor().isEven;
      _drawSprite(canvas, imgBoss!, 162, yOff: 4, paint: flash ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop)) : null);
    }
    canvas.restore();

    const bw = 118.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2, b.y - 182, bw, 13), const Radius.circular(6)), Paint()..color = const Color(0xCC0F172A));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2 + 2, b.y - 180, max(0, (bw - 4) * (b.hp / b.maxHp)), 9), const Radius.circular(4)), Paint()..color = const Color(0xFFEF4444));
  }

  void _drawPlayer(Canvas canvas) {
    if (_invuln > 0 && (_time * 16).floor().isEven && !_dead) return;
    _drawShadow(canvas, _px, _py, 50);

    if (_combo >= 5) {
      final g = ui.Gradient.radial(Offset(_px, _py - 40), 54, [const Color(0x88FEF08A), const Color(0x33FB923C), Colors.transparent], [0, 0.55, 1]);
      canvas.drawCircle(Offset(_px, _py - 40), 54, Paint()..shader = g);
    }

    ui.Image? sprite;
    double bob = 0;
    double tilt = 0;
    double dynSqX = _sqX;
    double dynSqY = _sqY;

    if (!_grounded) {
      sprite = imgSolJump;
      tilt = (_pvy / 650.0).clamp(-0.14, 0.16);
    } else if (_pvx.abs() > 18) {
      // Energetic 4-beat animated stride bounce + subtle forward/back rock + push-off hop frame!
      final strideWave = sin(_stridePhase);
      bob = strideWave.abs() * -10.5;
      tilt = 0.08 + sin(_stridePhase) * 0.09 + (_dashTimer > 0 ? 0.18 : 0);
      dynSqY *= 1.0 + strideWave.abs() * 0.06 - (1.0 - strideWave.abs()) * 0.05;
      dynSqX *= 1.0 / (1.0 + strideWave.abs() * 0.04);
      sprite = (_pvx.abs() > 150 && strideWave.abs() > 0.88) ? imgSolJump : imgSolRun;
    } else {
      // Gentle breathing idle animation
      sprite = imgSolIdle;
      final breath = sin(_time * 3.4) * 0.032;
      dynSqY *= 1.0 + breath;
      dynSqX *= 1.0 - breath * 0.6;
      tilt = sin(_time * 1.9) * 0.025;
    }
    if (sprite == null) return;

    final skin = kHeroSkins.firstWhere((s) => s.id == save.activeSkin, orElse: () => kHeroSkins.first);
    final paint = skin.tint != null
        ? (Paint()..colorFilter = ColorFilter.mode(skin.tint!.withAlpha(68), BlendMode.srcATop))
        : null;

    canvas.save();
    canvas.translate(_px, _py + bob);
    canvas.scale(_facing * dynSqX, dynSqY);
    canvas.rotate(tilt);
    _drawSprite(canvas, sprite, 80, yOff: 2, paint: paint);
    canvas.restore();
  }

  void _drawParticles(Canvas canvas) {
    for (final pt in _parts) {
      canvas.drawCircle(Offset(pt.x, pt.y), pt.r, Paint()..color = pt.color.withAlpha((pt.life / pt.maxLife * 255).clamp(0, 255).toInt()));
    }
    for (final pp in _pops) {
      final tp = TextPainter(
        text: TextSpan(
          text: pp.text,
          style: TextStyle(fontSize: 18 * pp.scale, fontWeight: FontWeight.w900, color: pp.color, shadows: const [Shadow(blurRadius: 6, color: Colors.black87, offset: Offset(0, 2))]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pp.x - tp.width / 2, pp.y - tp.height / 2));
    }
  }
}
