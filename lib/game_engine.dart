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

class _Popup {
  double x, y, life, maxLife, scale;
  String text;
  Color color;
  _Popup(this.x, this.y, this.text, this.color, {this.scale = 1.0})
      : life = 0.85,
        maxLife = 0.85;
}

class _Ghost {
  double x, y, facing, life;
  _Ghost(this.x, this.y, this.facing) : life = 0.2;
}

class _Crumble {
  double timer = 0.5;
  double respawn = 3.2;
  bool broken = false;
}

class SolaraFlameGame extends FlameGame {
  final SaveData save;
  final AudioService audio;
  final void Function(HudSnapshot) onHud;
  final void Function(ClearResult) onClear;
  final VoidCallback onGameOver;

  SolaraFlameGame({
    required this.save,
    required this.audio,
    required this.onHud,
    required this.onClear,
    required this.onGameOver,
  });

  // Preloaded real 3D-rendered Flame sprites
  ui.Image? imgSolRun, imgSolJump, imgSolIdle, imgPuff, imgBeetle, imgBat, imgBoss, imgQBlock;
  final Map<int, ui.Image> bgImages = {};

  LevelData level = buildLevel(1);
  WorldTheme theme = kWorldThemes[0];

  bool isPlaying = false;
  bool isDemo = true;
  double _time = 0, _runTime = 0, _acc = 0, _hudTick = 0;
  double _camX = 0, _camY = 0, _scale = 1, _viewW = 960, _viewH = 540;
  double _shake = 0, _hitstop = 0, _flash = 0;

  // Player state
  double _px = 0, _py = 0, _pvx = 0, _pvy = 0;
  final double _pw = 36, _ph = 48;
  double _facing = 1, _coyote = 0, _jumpBuf = 0, _dashTimer = 0, _dashCd = 0;
  double _sqX = 1, _sqY = 1, _animT = 0, _invuln = 0, _deathTimer = 0;
  int _jumpsLeft = 1;
  bool _grounded = false, _airDash = true, _slamming = false, _dead = false;
  double _respX = 0, _respY = 0;
  bool _cpLit = false;

  // Input
  bool inLeft = false, inRight = false, inDown = false, inJumpHeld = false, inJumpPressed = false, inDashPressed = false;

  // Game progression state
  int _lives = 5, _score = 0, _lvlCoins = 0, _combo = 0;
  double _comboTimer = 0;
  List<bool> _lvlStars = [false, false, false];
  bool _bossDefeated = false;

  final List<_Coin> _coins = [];
  final List<_StarItem> _stars = [];
  final List<_Enemy> _enemies = [];
  final List<_MovingPlat> _lifts = [];
  final Map<String, _Crumble> _crumbles = {};
  final Map<String, double> _bumps = {};
  final List<_Particle> _parts = [];
  final List<_Popup> _pops = [];
  final List<_Ghost> _ghosts = [];
  _BossState? _boss;

  final Random _rng = Random();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    imgSolRun = await images.load('sol_run.png');
    imgSolJump = await images.load('sol_jump.png');
    imgSolIdle = await images.load('sol_idle.png');
    imgPuff = await images.load('enemy_puff.png');
    imgBeetle = await images.load('enemy_beetle.png');
    imgBat = await images.load('enemy_bat.png');
    imgBoss = await images.load('boss_titan.png');
    imgQBlock = await images.load('tile_question.png');
    bgImages[0] = await images.load('bg_0.jpg');
    loadLevel(1, demo: true);
  }

  Future<void> _ensureBg(int worldIdx) async {
    if (bgImages.containsKey(worldIdx)) return;
    try {
      bgImages[worldIdx] = await images.load('bg_$worldIdx.jpg');
    } catch (_) {}
  }

  void loadLevel(int num, {bool demo = false}) {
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
    _pops.clear();
    _ghosts.clear();

    _px = level.spawnC * kTile;
    _py = level.spawnR * kTile;
    _respX = _px;
    _respY = _py;
    _pvx = 0; _pvy = 0; _facing = 1;
    _grounded = false; _dead = false; _slamming = false;
    _dashTimer = 0; _dashCd = 0; _invuln = 0; _coyote = 0; _jumpBuf = 0;
    _sqX = 1; _sqY = 1; _jumpsLeft = 1; _airDash = true;

    _coins
      ..clear()
      ..addAll(level.coins.asMap().entries.map((e) => _Coin(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key * 0.45)));
    _stars
      ..clear()
      ..addAll(level.stars.asMap().entries.map((e) => _StarItem(e.value.c * kTile + kTile / 2, e.value.r * kTile + kTile / 2, e.key, e.key * 1.1)));
    _enemies
      ..clear()
      ..addAll(level.enemies.map((e) {
        final spd = e.type == 'beetle' ? 105.0 : e.type == 'bat' ? 98.0 : 72.0;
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
            e.value.c * kTile, e.value.r * kTile, e.value.w * kTile, e.value.vertical, e.value.amp * kTile, e.value.speed, e.key * 1.4)));

    if (level.boss != null) {
      final b = level.boss!;
      _boss = _BossState(b.c * kTile, (b.r + 1) * kTile, b.hp, b.speed, b.minCol * kTile + 48, b.maxCol * kTile - 48, b.jumpCooldown);
    } else {
      _boss = null;
    }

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
    isPlaying = true;
    audio.startMusic();
  }

  void pauseGame() {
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

  void _burst(double x, double y, Color col, int n, {double spd = 240, double grav = 480}) {
    for (int i = 0; i < n; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = spd * (0.35 + _rng.nextDouble() * 0.8);
      _parts.add(_Particle(x, y, cos(a) * sp, sin(a) * sp - 95, 3 + _rng.nextDouble() * 4.5, 0.34 + _rng.nextDouble() * 0.32, grav, col));
    }
  }

  void _bumpCombo(int pts, double x, double y, String? label) {
    _combo = min(10, _combo + 1);
    _comboTimer = 3.0;
    final mult = _combo >= 5 ? 2 : 1;
    _score += pts * mult * min(5, (_combo / 2).ceil());
    if (label != null) {
      _pops.add(_Popup(x, y, _combo >= 2 ? '$label x$_combo' : label, _combo >= 5 ? const Color(0xFFFDE047) : Colors.white, scale: _combo >= 5 ? 1.25 : 1.0));
    }
  }

  @override
  void update(double dtRaw) {
    super.update(dtRaw);
    final dt = dtRaw.clamp(0.0, 0.05);
    _time += dt;

    if (size.y > 0) {
      _scale = size.y / (12.0 * kTile);
      _viewW = size.x / _scale;
      _viewH = size.y / _scale;
    }

    if (isDemo) {
      final maxPan = max(0.0, level.cols * kTile - _viewW);
      _camX = maxPan > 0 ? (sin(_time * 0.14) * 0.5 + 0.5) * min(maxPan, 520.0) : 0;
      _camY = max(0.0, kLevelRows * kTile - _viewH);
      return;
    }

    if (!isPlaying) return;
    if (_hitstop > 0) {
      _hitstop -= dt;
      return;
    }

    _runTime += dt;
    _shake = max(0, _shake - dt * 28);
    _flash = max(0, _flash - dt * 2.5);
    if (_comboTimer > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) _combo = 0;
    }

    _acc += dt;
    const step = 1 / 120;
    while (_acc >= step) {
      _stepPhysics(step);
      _acc -= step;
    }

    for (int i = _parts.length - 1; i >= 0; i--) {
      final pt = _parts[i];
      pt.life -= dt;
      if (pt.life <= 0) { _parts.removeAt(i); continue; }
      pt.vy += pt.grav * dt;
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
    }
    for (int i = _pops.length - 1; i >= 0; i--) {
      final pp = _pops[i];
      pp.life -= dt;
      pp.y -= 52 * dt;
      if (pp.life <= 0) _pops.removeAt(i);
    }
    for (int i = _ghosts.length - 1; i >= 0; i--) {
      _ghosts[i].life -= dt;
      if (_ghosts[i].life <= 0) _ghosts.removeAt(i);
    }

    final targetX = (_px + _facing * 105 + _pvx * 0.16 - _viewW * 0.42).clamp(0.0, max(0.0, level.cols * kTile - _viewW));
    _camX += (targetX - _camX) * min(1, dt * 8.5);
    final floorY = max(0.0, kLevelRows * kTile - _viewH);
    final targetY = (_py - _viewH * 0.58).clamp(0.0, floorY);
    _camY += (targetY - _camY) * min(1, dt * 6.0);

    _hudTick += dt;
    if (_hudTick >= 0.065) {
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

    _bumps.updateAll((k, v) => v - dt * 65);
    _bumps.removeWhere((k, v) => v <= 0);

    if (_dead) {
      _deathTimer -= dt;
      _pvy += 2400 * dt;
      _py += _pvy * dt;
      if (_deathTimer <= 0) {
        _lives--;
        if (_lives <= 0) {
          isPlaying = false;
          audio.stopMusic();
          onGameOver();
        } else {
          _px = _respX; _py = _respY; _pvx = 0; _pvy = 0;
          _dead = false; _invuln = 1.6; _combo = 0; _comboTimer = 0;
        }
      }
      return;
    }

    _coyote = max(0, _coyote - dt);
    _jumpBuf = max(0, _jumpBuf - dt);
    _dashCd = max(0, _dashCd - dt);
    _invuln = max(0, _invuln - dt);

    if (inJumpPressed) { _jumpBuf = 0.145; inJumpPressed = false; }

    final dir = (inRight ? 1.0 : 0.0) - (inLeft ? 1.0 : 0.0);
    final fever = _combo >= 5;
    final maxSpd = 355.0 + (fever ? 55.0 : 0.0);

    if (inDashPressed) {
      inDashPressed = false;
      if (_dashCd <= 0 && (_airDash || _grounded)) {
        _dashTimer = 0.17; _dashCd = 0.55; _airDash = false; _slamming = false;
        _facing = dir != 0 ? dir : _facing;
        _pvx = _facing * 720; _pvy = -40;
        _sqX = 1.32; _sqY = 0.76;
        audio.playSfx('dash', volume: 0.45);
        HapticFeedback.lightImpact();
        _burst(_px, _py - 28, const Color(0xFF5EEAD4), 10, spd: 200, grav: 120);
      }
    }

    if (_dashTimer > 0) {
      _dashTimer -= dt;
      if (_rng.nextDouble() < 0.7) _ghosts.add(_Ghost(_px, _py, _facing));
    } else {
      final accel = _grounded ? 2600.0 * (0.5 + 0.5 * fScale) : 2000.0;
      final decel = _grounded ? 2900.0 * fScale : 950.0;
      if (dir != 0) {
        _facing = dir;
        final turning = _pvx != 0 && _pvx.sign != dir;
        _pvx += dir * (turning && _grounded ? 4300.0 * fScale : accel) * dt;
        if (_pvx.abs() > maxSpd) _pvx = dir * max(maxSpd, _pvx.abs() - decel * 0.6 * dt);
      } else {
        if (_pvx.abs() <= decel * dt) _pvx = 0; else _pvx -= _pvx.sign * decel * dt;
      }
    }

    if (_jumpBuf > 0) {
      if (_coyote > 0) {
        _pvy = -825; _grounded = false; _coyote = 0; _jumpBuf = 0; _slamming = false; _jumpsLeft = 1;
        _sqX = 0.80; _sqY = 1.24;
        audio.playSfx('jump', volume: 0.5);
        HapticFeedback.selectionClick();
        _burst(_px, _py - 2, Colors.white70, 6, spd: 120, grav: 80);
      } else if (_jumpsLeft > 0) {
        _pvy = -745; _jumpsLeft--; _jumpBuf = 0; _slamming = false;
        _sqX = 0.76; _sqY = 1.28;
        audio.playSfx('djump', volume: 0.52);
        HapticFeedback.lightImpact();
        _burst(_px, _py - 4, const Color(0xFF5EEAD4), 10, spd: 170, grav: 80);
      }
    }

    if (inDown && !_grounded && !_slamming && _pvy > -180 && _dashTimer <= 0) {
      _slamming = true; _pvy = 1120; _pvx *= 0.25;
      _sqX = 0.72; _sqY = 1.35;
      audio.playSfx('dash', volume: 0.45);
    }

    if (_dashTimer <= 0 && !_slamming) {
      double g = 2500.0;
      if (_pvy < 0) {
        if (!inJumpHeld && _pvy < -240) _pvy *= 0.88;
        g = _pvy.abs() < 100 ? 1250.0 : 1850.0;
      } else if (_pvy.abs() < 100) {
        g = 1250.0;
      }
      _pvy = min(1080.0, _pvy + g * gScale * dt);
    }

    // Move X
    _px += _pvx * dt;
    final hw = _pw / 2;
    _px = _px.clamp(hw, level.cols * kTile - hw);
    final topR = ((_py - _ph + 4) / kTile).floor();
    final botR = ((_py - 4) / kTile).floor();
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
    final lc = ((_px - hw + 4) / kTile).floor();
    final rc = ((_px + hw - 4) / kTile).floor();

    if (_pvy >= 0) {
      final br = (_py / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, br)) {
          final ch = level.grid[br][c];
          if (_slamming && ch == 'C') { _breakCrate(c, br); _pvy = -280; continue; }
          _py = br * kTile;
          if (!wasG) {
            if (_slamming) {
              _shake = 9;
              audio.playSfx('slam', volume: 0.7);
              HapticFeedback.heavyImpact();
              _burst(_px, _py, const Color(0xFFFBBF24), 18, spd: 320, grav: 240);
              for (final e in _enemies) {
                if (e.alive && hypot(e.x - _px, e.y - _py) < 145) _defeatEnemy(e);
              }
            } else if (_pvy > 220) {
              _sqX = 1.24; _sqY = 0.78;
            }
          }
          _pvy = 0; _grounded = true; _coyote = 0.115; _jumpsLeft = 1; _airDash = true; _slamming = false;
          if (ch == 'X') _crumbles.putIfAbsent('$c,$br', () => _Crumble());
          break;
        }
      }
      if (!_grounded) {
        for (final mp in _lifts) {
          if (_px + hw > mp.x && _px - hw < mp.x + mp.w && prevY <= mp.y + 10 && _py >= mp.y - 2) {
            _py = mp.y; _px += mp.dx; _pvy = 0; _grounded = true;
            _coyote = 0.115; _jumpsLeft = 1; _airDash = true; _slamming = false;
            break;
          }
        }
      }
    } else {
      final tr = ((_py - _ph) / kTile).floor();
      for (int c = lc; c <= rc; c++) {
        if (_isSolid(c, tr)) {
          final ch = level.grid[tr][c];
          if (ch == 'Q') {
            level.grid[tr][c] = 'U';
            _bumps['$c,$tr'] = 12;
            save.coins += 3; _lvlCoins += 3;
            audio.playSfx('coin', volume: 0.55);
            _burst(c * kTile + kTile / 2, tr * kTile, const Color(0xFFFDE047), 10);
            _bumpCombo(50, c * kTile + kTile / 2, tr * kTile - 16, '+3');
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

    // Spring / Spikes
    final bc = (_px / kTile).floor();
    final br = ((_py - 12) / kTile).floor();
    if (br >= 0 && br < kLevelRows && bc >= 0 && bc < level.cols) {
      final ch = level.grid[br][bc];
      if (ch == 'S' && _pvy >= -40) {
        _pvy = _slamming ? -1220 : -1080; _grounded = false; _slamming = false; _jumpsLeft = 1; _airDash = true;
        _sqX = 0.72; _sqY = 1.36;
        audio.playSfx('spring', volume: 0.65);
        HapticFeedback.mediumImpact();
        _burst(bc * kTile + kTile / 2, br * kTile + 18, const Color(0xFFFEF08A), 12);
        _bumpCombo(50, _px, _py - 56, 'BOING!');
      } else if (ch == '^' && _invuln <= 0) {
        _killPlayer();
      }
    }

    if (_py > kLevelRows * kTile + 90) _killPlayer();

    _sqX += (1 - _sqX) * min(1, dt * 16);
    _sqY += (1 - _sqY) * min(1, dt * 16);
    _animT += dt * (_grounded ? max(2.0, _pvx.abs() * 0.045) : 4.0);

    // Checkpoint
    if (level.checkpoint != null && !_cpLit) {
      final cx = level.checkpoint!.c * kTile + kTile / 2;
      final cy = (level.checkpoint!.r + 1) * kTile;
      if ((_px - cx).abs() < 42 && (_py - cy).abs() < 80) {
        _cpLit = true; _respX = cx; _respY = cy - 12;
        audio.playSfx('star', volume: 0.55);
        HapticFeedback.mediumImpact();
        _burst(cx, cy - 48, const Color(0xFF5EEAD4), 18);
        _pops.add(_Popup(cx, cy - 78, 'CHECKPOINT!', const Color(0xFF5EEAD4), scale: 1.2));
      }
    }

    // Goal Portal
    if (!level.isBoss || _bossDefeated) {
      final gx = level.goalC * kTile;
      final gy = (level.goalR + 1) * kTile;
      if ((_px - gx).abs() < 48 && (_py - (gy - 48)).abs() < 80) {
        _completeLevel();
        return;
      }
    }

    // Coins (auto-magnet during Fever!)
    final mag = fever ? 165.0 : 32.0;
    for (final c in _coins) {
      if (c.collected) continue;
      c.phase += dt * 4.5;
      final dx = _px - c.x, dy = (_py - _ph / 2) - c.y;
      final d = hypot(dx, dy);
      if (d < mag && fever) {
        c.x += (dx / max(1, d)) * 520 * dt;
        c.y += (dy / max(1, d)) * 520 * dt;
      }
      if (d < 34) {
        c.collected = true; _lvlCoins++; save.coins++;
        audio.playSfx('coin', volume: 0.42);
        _bumpCombo(10, c.x, c.y - 12, null);
        _burst(c.x, c.y, const Color(0xFFFDE047), 5, spd: 140, grav: 150);
      }
    }

    // Stars
    for (final s in _stars) {
      if (s.collected) continue;
      s.phase += dt * 3.0;
      if (hypot(_px - s.x, (_py - _ph / 2) - s.y) < 42) {
        s.collected = true; _lvlStars[s.idx] = true; _score += 500;
        _flash = 0.22;
        audio.playSfx('star', volume: 0.65);
        HapticFeedback.mediumImpact();
        _burst(s.x, s.y, const Color(0xFFFDE047), 20, spd: 280, grav: 180);
        _pops.add(_Popup(s.x, s.y - 24, 'STAR!', const Color(0xFFFDE047), scale: 1.4));
      }
    }

    // Enemies
    for (final e in _enemies) {
      if (!e.alive) {
        if (e.squish > 0) e.squish -= dt;
        continue;
      }
      e.phase += dt * 4.2;
      if (e.type == 'bat') {
        e.x += e.vx * dt;
        e.y = e.baseY + sin(e.phase * 1.3) * 34;
        if (e.x < e.left || e.x > e.right) e.vx *= -1;
      } else {
        e.x += e.vx * dt;
        final aheadC = ((e.x + e.vx.sign * 20) / kTile).floor();
        final midR = ((e.y - 18) / kTile).floor();
        final floorR = ((e.y + 4) / kTile).floor();
        if (e.x < e.left || e.x > e.right || _isSolid(aheadC, midR) || !_isSolid(aheadC, floorR)) {
          e.vx *= -1;
        }
      }

      if ((_px - e.x).abs() < (_pw + e.w) * 0.44 && ((_py - _ph / 2) - (e.y - e.h / 2)).abs() < (_ph + e.h) * 0.44) {
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= e.y - e.h * 0.42;
        if (_dashTimer > 0) {
          _defeatEnemy(e);
        } else if (stomp) {
          _pvy = inJumpHeld ? -860 : -680;
          _airDash = true; _jumpsLeft = 1; _slamming = false;
          _sqX = 1.26; _sqY = 0.76;
          _defeatEnemy(e);
        } else if (_invuln <= 0) {
          _killPlayer();
        }
      }
    }

    // Boss Titan
    if (_boss != null && _boss!.alive) {
      final b = _boss!;
      b.phase += dt * 4.2;
      b.hurtTimer = max(0, b.hurtTimer - dt);
      b.sx += (1 - b.sx) * min(1, dt * 12);
      b.sy += (1 - b.sy) * min(1, dt * 12);
      if (b.telegraph > 0) {
        b.telegraph -= dt;
        if (b.telegraph <= 0) {
          b.vy = -720; b.grounded = false;
          b.vx = (_px < b.x ? -1 : 1) * b.speed * 1.45;
          b.sx = 0.8; b.sy = 1.25;
        }
      } else {
        b.jumpTimer -= dt;
        if (b.grounded && b.jumpTimer <= 0) {
          b.telegraph = 0.5; b.jumpTimer = b.jumpCd; b.vx *= 0.2;
        }
      }
      b.x += b.vx * dt;
      if (b.x < b.minX) { b.x = b.minX; b.vx = b.vx.abs(); }
      if (b.x > b.maxX) { b.x = b.maxX; b.vx = -b.vx.abs(); }
      b.vy += 1780 * dt; b.y += b.vy * dt;
      const floorY = 12 * kTile;
      if (b.y >= floorY) {
        if (!b.grounded) { _shake = 8; _burst(b.x, b.y, theme.accent, 14, spd: 250, grav: 280); }
        b.y = floorY; b.vy = 0; b.grounded = true;
      }

      if ((_px - b.x).abs() < (_pw + b.w) * 0.42 && ((_py - _ph / 2) - (b.y - b.h / 2)).abs() < (_ph + b.h) * 0.44) {
        final stomp = _pvy > 0 && (_py - _pvy * dt) <= b.y - b.h * 0.52;
        if (stomp && b.hurtTimer <= 0) {
          b.hp--; b.hurtTimer = 0.85; b.sx = 1.32; b.sy = 0.68;
          _pvy = -860; _airDash = true; _slamming = false;
          _hitstop = 0.06; _shake = 11;
          audio.playSfx('slam', volume: 0.72);
          HapticFeedback.heavyImpact();
          _burst(b.x, b.y - b.h / 2, const Color(0xFFFBBF24), 24, spd: 340, grav: 280);
          _bumpCombo(250, b.x, b.y - b.h - 24, b.hp <= 0 ? 'TITAN KO!' : 'SMASH!');
          if (b.hp <= 0) {
            b.alive = false; _bossDefeated = true; _flash = 0.42; _score += 1500; save.coins += 50;
            audio.playSfx('star', volume: 0.75);
            _pops.add(_Popup(b.x, b.y - 100, 'PORTAL OPEN! +50', const Color(0xFFFDE047), scale: 1.45));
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
    _shake = 4.5; save.coins += 2; _lvlCoins += 2;
    audio.playSfx('stomp', volume: 0.55);
    _burst(c * kTile + kTile / 2, r * kTile + kTile / 2, const Color(0xFFF7C97B), 12);
    _bumpCombo(30, c * kTile + kTile / 2, r * kTile, '+2');
  }

  void _defeatEnemy(_Enemy e) {
    e.alive = false; e.squish = 0.35;
    _hitstop = 0.032; _shake = 4.5;
    audio.playSfx('stomp', volume: 0.6);
    HapticFeedback.mediumImpact();
    _burst(e.x, e.y - 18, const Color(0xFFFDE047), 14, spd: 250, grav: 340);
    _bumpCombo(100, e.x, e.y - 36, 'POW!');
  }

  void _killPlayer() {
    if (_dead) return;
    _dead = true; _deathTimer = 1.0; _pvx = 0; _pvy = -620;
    _shake = 9; _flash = 0.35;
    audio.playSfx('hurt', volume: 0.65);
    HapticFeedback.heavyImpact();
    _burst(_px, _py - 28, const Color(0xFFFB923C), 20);
  }

  void _completeLevel() {
    isPlaying = false;
    audio.stopMusic();
    audio.playSfx('clear', volume: 0.72);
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
      comboRatio: (_comboTimer / 3.0).clamp(0.0, 1.0), isBoss: level.isBoss,
    ));
  }

  // --- NATIVE FLAME RENDERER (HD 3D PANORAMAS + 3D SPRITES + BEVELED TILES) ---
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final sw = size.x, sh = size.y;
    if (sw <= 0 || sh <= 0) return;

    // 1. HD 3D Floating-Castle Parallax Backdrop!
    final bg = bgImages[level.worldIdx] ?? bgImages[0];
    if (bg != null) {
      final imgAspect = bg.width / bg.height;
      final drawH = sh;
      final drawW = max(sw * 1.25, drawH * imgAspect);
      final maxOff = drawW - sw;
      final progress = ((_camX / max(1.0, level.cols * kTile - _viewW)) * 0.65).clamp(0.0, 1.0);
      canvas.drawImageRect(
        bg,
        Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()),
        Rect.fromLTWH(-maxOff * progress, 0, drawW, drawH),
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, sw, sh), Paint()..color = const Color(0xFF1D6FB8));
    }

    canvas.save();
    final sx = _shake > 0 ? (_rng.nextDouble() - 0.5) * _shake * 1.6 : 0.0;
    final sy = _shake > 0 ? (_rng.nextDouble() - 0.5) * _shake * 1.6 : 0.0;
    canvas.scale(_scale, _scale);
    canvas.translate(-_camX + sx, -_camY + sy);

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
        _drawSprite(canvas, imgSolRun!, 76, paint: Paint()..color = Color.fromRGBO(94, 234, 212, g.life * 2.5));
        canvas.restore();
      }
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

        // Soft 2.5D depth shadow behind floating blocks
        if (ch == 'B' || ch == 'Q' || ch == 'C' || ch == 'F' || ch == 'X' || ch == 'U') {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + 7, kTile, ch == 'F' ? 22 : kTile), const Radius.circular(7)),
            Paint()..color = const Color(0x42000B18),
          );
        }

        if (ch == 'Q' && imgQBlock != null) {
          canvas.drawImageRect(imgQBlock!, Rect.fromLTWH(0, 0, imgQBlock!.width.toDouble(), imgQBlock!.height.toDouble()), rect, p..filterQuality = FilterQuality.medium);
        } else if (ch == 'U') {
          _drawBevelBox(canvas, rect, const Color(0xFF9C846E), const Color(0xFF6B5542), const Color(0xFF3E2F22));
        } else if (ch == 'G' || ch == 'O') {
          // Body earth/stone
          _drawBevelBox(canvas, rect, ch == 'O' ? theme.brickLight : theme.bodyLight, ch == 'O' ? theme.brickDark : theme.bodyMain, theme.bodyDark, r: 0);
          // Lush overhanging 3D top grass/gold cap!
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
          // 3D bouncy spring pad
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 6, y + kTile - 10, kTile - 12, 10), const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
          canvas.drawLine(Offset(x + 12, y + kTile - 10), Offset(x + kTile - 12, y + kTile - 24), Paint()..color = const Color(0xFFE2E8F0)..strokeWidth = 5);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, y + kTile - 34, kTile - 4, 14), const Radius.circular(7)), Paint()..color = const Color(0xFFEF4444));
        } else if (ch == '^') {
          for (int i = 0; i < 3; i++) {
            final bx = x + i * (kTile / 3);
            final path = Path()
              ..moveTo(bx + 1, y + kTile)
              ..lineTo(bx + kTile / 6, y + 12)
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
      final flag = Path()..moveTo(cx + 4, cy - 80)..lineTo(cx + 46, cy - 64 + sin(_time * 6) * 3)..lineTo(cx + 4, cy - 46)..close();
      canvas.drawPath(flag, Paint()..color = _cpLit ? const Color(0xFF2DD4BF) : const Color(0xFF94A3B8));
    }
    final gx = level.goalC * kTile;
    final gy = (level.goalR + 1) * kTile;
    final locked = level.isBoss && !_bossDefeated;
    canvas.drawRect(Rect.fromLTWH(gx - 42, gy - 118, 16, 118), Paint()..color = locked ? const Color(0xFF475569) : const Color(0xFFF59E0B));
    canvas.drawRect(Rect.fromLTWH(gx + 26, gy - 118, 16, 118), Paint()..color = locked ? const Color(0xFF475569) : const Color(0xFFF59E0B));
    canvas.drawRect(Rect.fromLTWH(gx - 48, gy - 128, 96, 18), Paint()..color = locked ? const Color(0xFF94A3B8) : const Color(0xFFFEF08A));
    if (!locked) {
      final g = ui.Gradient.radial(Offset(gx, gy - 62), 54, [Colors.white, const Color(0xFFFDE047), const Color(0x8014B8A6), Colors.transparent], [0, 0.45, 0.8, 1]);
      canvas.drawCircle(Offset(gx, gy - 62), 54, Paint()..shader = g);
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
      if (!e.alive) continue;
      if (e.x < _camX - 90 || e.x > _camX + _viewW + 90) continue;
      if (e.type != 'bat') _drawShadow(canvas, e.x, e.y, 48);
      final bob = (e.type == 'bat') ? 0.0 : sin(e.phase * 2.2).abs() * -5.0;
      canvas.save();
      canvas.translate(e.x, e.y + bob);
      final facingFlip = (e.type == 'beetle') ? (e.vx >= 0 ? 1.0 : -1.0) : (e.vx >= 0 ? -1.0 : 1.0);
      canvas.scale(facingFlip, 1.0 + sin(e.phase * 2.2) * 0.05);
      final img = e.type == 'beetle' ? imgBeetle : (e.type == 'bat' ? imgBat : imgPuff);
      if (img != null) {
        _drawSprite(canvas, img, e.type == 'bat' ? 56 : e.type == 'beetle' ? 58 : 60, yOff: 4);
      }
      canvas.restore();
    }
  }

  void _drawBoss(Canvas canvas) {
    final b = _boss!;
    _drawShadow(canvas, b.x, b.y, 125);
    if (b.telegraph > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(b.x, b.y - 2), width: 136 + sin(_time * 24) * 16, height: 24),
        Paint()..style = PaintingStyle.stroke..strokeWidth = 4.5..color = const Color(0xCCEF4444),
      );
    }
    canvas.save();
    canvas.translate(b.x, b.y);
    canvas.scale((b.vx >= 0 ? -1.0 : 1.0) * b.sx, b.sy);
    if (imgBoss != null) {
      final flash = b.hurtTimer > 0 && (_time * 22).floor().isEven;
      _drawSprite(canvas, imgBoss!, 164, yOff: 8, paint: flash ? (Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop)) : null);
    }
    canvas.restore();

    // Boss HP Bar
    const bw = 112.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2, b.y - 182, bw, 13), const Radius.circular(6)), Paint()..color = const Color(0xCC0F172A));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x - bw / 2 + 2, b.y - 180, max(0, (bw - 4) * (b.hp / b.maxHp)), 9), const Radius.circular(4)), Paint()..color = const Color(0xFFEF4444));
  }

  void _drawPlayer(Canvas canvas) {
    if (_invuln > 0 && (_time * 18).floor().isEven && !_dead) return;
    _drawShadow(canvas, _px, _py, 52);

    if (_combo >= 5) {
      final g = ui.Gradient.radial(Offset(_px, _py - 40), 56, [const Color(0x88FEF08A), const Color(0x33FB923C), Colors.transparent], [0, 0.55, 1]);
      canvas.drawCircle(Offset(_px, _py - 40), 56, Paint()..shader = g);
    }

    ui.Image? sprite;
    if (!_grounded) {
      sprite = imgSolJump;
    } else if (_pvx.abs() > 24) {
      sprite = imgSolRun;
    } else {
      sprite = imgSolIdle;
    }
    if (sprite == null) return;

    final bob = _grounded && _pvx.abs() > 24 ? sin(_animT * 2.2).abs() * -5.0 : 0.0;
    final tilt = _dashTimer > 0 ? 0.24 : (_grounded ? (_pvx / 355.0).clamp(-1.0, 1.0) * 0.1 : (_pvy < 0 ? -0.05 : 0.08));

    final skin = kHeroSkins.firstWhere((s) => s.id == save.activeSkin, orElse: () => kHeroSkins.first);
    final paint = skin.tint != null
        ? (Paint()..colorFilter = ColorFilter.mode(skin.tint!.withAlpha(70), BlendMode.srcATop))
        : null;

    canvas.save();
    canvas.translate(_px, _py + bob);
    canvas.scale(_facing * _sqX, _sqY);
    canvas.rotate(tilt);
    _drawSprite(canvas, sprite, 84, yOff: 5, paint: paint);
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
