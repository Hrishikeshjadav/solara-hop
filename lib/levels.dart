import 'dart:math';
import 'level_blueprints.dart';

const int kLevelRows = 15;
const double kTile = 54.0;

// 'K' = Cracked Bombable Stone Block (shatters with Solar Bomb or Slam!)
const Set<String> kSolidTiles = {
  'G', 'D', 'B', 'Q', 'P', 'C', 'K', 'X', 'F', 'T', 'H', 'O'
};

const List<String> kLevelNames = [
  'First Breeze', 'Sunny Slope', 'Clover Hop', 'Green Pipes', 'Berry Arch',
  'Windmill Steps', 'Meadow Sprint', 'Twin Bridges', 'Skyward Vine', 'Grove Titan',
  'Red Dust Run', 'Sandstone Steps', 'Mesa Leap', 'Canyon Pipes', 'Echo Bridge',
  'Sunburst Vault', 'Dune Bounce', 'Split Gorge', 'Scorpion Ridge', 'Canyon Titan',
  'Quartz Gate', 'Prism Drop', 'Lantern Run', 'Aqua Pillars', 'Glint Chasm',
  'Crystal Lifts', 'Gemstone Vault', 'Bat Hollow', 'Echo Cavern', 'Crystal Warden',
  'Snow Drift', 'Ice Slide', 'Glacier Hop', 'Pine Bluff', 'Icicle Pass',
  'Frost Springs', 'Frozen Bridge', 'Avalanche Run', 'Summit Gale', 'Yeti Sentinel',
  'Airy Steps', 'Stratos Hop', 'Marble Arch', 'Nimbus Deck', 'Cloud Lifts',
  'Golden Pipes', 'Zephyr Run', 'Sky Vault', 'Crown Approach', 'Storm Colossus',
  'Temple Door', 'Overgrown Path', 'Relic Vault', 'Ivy Pipes', 'Sunken Steps',
  'Broken Causeway', 'Canopy Lifts', 'Vine Maze', 'Altar Climb', 'Ruin Guardian',
  'Reef Entry', 'Lagoon Float', 'Tide Pools', 'Coral Towers', 'Bubble Arc',
  'Shell Bridge', 'Atoll Springs', 'Pearl Vault', 'Surf Sprint', 'Tide Crusher',
  'Gear Gate', 'Copper Run', 'Piston Hop', 'Brass Pipes', 'Cog Bridge',
  'Valve Vault', 'Steam Lifts', 'Rivet Ridge', 'Iron Climb', 'Clockwork Rex',
  'Ember Entry', 'Ash Steps', 'Basalt Leap', 'Forge Pipes', 'Scorch Bridge',
  'Magma Springs', 'Cinder Lifts', 'Obsidian Run', 'Core Approach', 'Inferno Lord',
  'Starlight Path', 'Comet Hop', 'Nebula Steps', 'Lunar Pipes', 'Meteor Bridge',
  'Solar Vault', 'Orbit Lifts', 'Eclipse Run', 'Zenith Ascent', 'The Solar Crown',
];

class GridPoint {
  final int c;
  final int r;
  const GridPoint(this.c, this.r);
}

class ChestSpawn {
  final String tier; // 'wood' | 'silver' | 'gold'
  final int c;
  final int r;
  const ChestSpawn(this.tier, this.c, this.r);
}

class PropSpawn {
  final int c;
  final int r;
  final double scale;
  final int variant;
  const PropSpawn(this.c, this.r, this.scale, this.variant);
}

class EnemySpawn {
  final String type; // 'puff' | 'beetle' | 'bat'
  final int c;
  final int r;
  final int left;
  final int right;
  const EnemySpawn(this.type, this.c, this.r, this.left, this.right);
}

class MovingPlatSpec {
  final int c;
  final int r;
  final double w;
  final bool vertical;
  final double amp;
  final double speed;
  const MovingPlatSpec(this.c, this.r, this.w, this.vertical, this.amp, this.speed);
}

class FirebarSpec {
  final int c;
  final int r;
  final int orbs;
  final double speed; // rad/s (positive CW, negative CCW)
  final double phase;
  const FirebarSpec(this.c, this.r, this.orbs, this.speed, [this.phase = 0]);
}

/// Biome-unique interactive element or hazard placed individually in each level!
/// kind: 'toadstool' | 'quicksand' | 'sand_geyser' | 'bubble_jet' | 'steam_vent' |
///       'stalactite' | 'icicle' | 'laser' | 'astral_laser' | 'frost_gust' |
///       'updraft' | 'thunder_cloud' | 'pendulum' | 'dart_totem' | 'saw' | 'podoboo'
class BiomeHazardSpec {
  final String kind;
  final int c;
  final int r;
  final double w; // width in tiles (or swing length for pendulum / travel span for saw)
  final double h; // height in tiles
  final double param; // speed / interval / force
  final double phase;
  const BiomeHazardSpec(this.kind, this.c, this.r, {this.w = 1, this.h = 3, this.param = 1.0, this.phase = 0});
}

class BossSpec {
  final int c;
  final int r;
  final int hp;
  final double speed;
  final int minCol;
  final int maxCol;
  final double jumpCooldown;
  const BossSpec(this.c, this.r, this.hp, this.speed, this.minCol, this.maxCol, this.jumpCooldown);
}

class LevelData {
  final int levelNum;
  final int worldIdx;
  final int stageInWorld;
  final String title;
  final bool isBoss;
  final bool hasCaveRoof;
  final bool hasLavaPits;
  final int cols;
  final List<List<String>> grid;
  final double spawnC;
  final double spawnR;
  final double goalC;
  final double goalR;
  final GridPoint? checkpoint;
  final List<GridPoint> extraCheckpoints;
  final List<GridPoint> coins;
  final List<GridPoint> stars;
  final List<ChestSpawn> chests;
  final List<PropSpawn> props;
  final List<EnemySpawn> enemies;
  final List<MovingPlatSpec> movingPlatforms;
  final List<FirebarSpec> firebars;
  final List<BiomeHazardSpec> hazards;
  final BossSpec? boss;
  final double parTime;
  final double timeLimit;
  final double difficultyFactor;

  LevelData({
    required this.levelNum,
    required this.worldIdx,
    required this.stageInWorld,
    required this.title,
    required this.isBoss,
    required this.hasCaveRoof,
    required this.hasLavaPits,
    required this.cols,
    required this.grid,
    required this.spawnC,
    required this.spawnR,
    required this.goalC,
    required this.goalR,
    required this.checkpoint,
    this.extraCheckpoints = const [],
    required this.coins,
    required this.stars,
    required this.chests,
    required this.props,
    required this.enemies,
    required this.movingPlatforms,
    required this.firebars,
    this.hazards = const [],
    required this.boss,
    required this.parTime,
    required this.timeLimit,
    required this.difficultyFactor,
  });
}

class _Rng {
  int _s;
  _Rng(int seed) : _s = seed & 0x7FFFFFFF;
  double next() {
    _s = (_s * 1103515245 + 12345) & 0x7FFFFFFF;
    return _s / 0x7FFFFFFF;
  }

  int range(int lo, int hi) {
    if (hi <= lo) return lo;
    return lo + (next() * (hi - lo + 1)).floor().clamp(0, hi - lo);
  }
}

void _fillGround(List<List<String>> g, int c0, int c1, int top, [String topCh = 'G', String bodyCh = 'D']) {
  for (int c = c0; c <= c1; c++) {
    if (c < 0 || c >= g[0].length) continue;
    g[top][c] = topCh;
    for (int r = top + 1; r < kLevelRows; r++) {
      g[r][c] = bodyCh;
    }
  }
}

void _set(List<List<String>> g, int c, int r, String ch) {
  if (r >= 0 && r < kLevelRows && c >= 0 && c < g[0].length) {
    g[r][c] = ch;
  }
}

void _coinLine(List<GridPoint> list, int c0, int c1, int r) {
  for (int c = c0; c <= c1; c++) {
    list.add(GridPoint(c, r));
  }
}

void _coinArc(List<GridPoint> list, int c0, int c1, int rTop, int rBot) {
  final n = max(1, c1 - c0);
  for (int i = 0; i <= n; i++) {
    final t = i / n;
    final r = (rBot - sin(t * pi) * (rBot - rTop)).round();
    list.add(GridPoint(c0 + i, r));
  }
}

LevelData buildLevel(int levelNum) {
  final idx = levelNum.clamp(1, 100) - 1;
  final worldIdx = idx ~/ 10;
  final stageInWorld = (idx % 10) + 1;
  final isBoss = stageInWorld == 10;
  final title = kLevelNames[idx];
  final rng = _Rng(levelNum * 7919 + worldIdx * 9753 + 1337);
  final diff = idx / 99.0; // Smooth 0.0 -> 1.0 difficulty ramp!

  final hasCaveRoof = worldIdx == 2 || worldIdx == 8; // W3 Underground Grotto & W9 Castle!
  final hasLavaPits = worldIdx == 8; // Glowing bubbling magma at pit bottoms in W9!

  final coins = <GridPoint>[];
  final stars = <GridPoint>[];
  final chests = <ChestSpawn>[];
  final props = <PropSpawn>[];
  final enemies = <EnemySpawn>[];
  final moving = <MovingPlatSpec>[];
  final firebars = <FirebarSpec>[];
  final hazards = <BiomeHazardSpec>[];

  // --- 10 BIOME-UNIQUE HARDER 2-PHASE BOSS ARENAS (Levels 10, 20, ..., 100) ---
  if (isBoss) {
    final cols = 42 + (worldIdx % 3) * 2;
    final grid = List.generate(kLevelRows, (_) => List.filled(cols, '.'));
    const floor = 12;
    _fillGround(grid, 0, cols - 1, floor, 'O', 'D');
    for (int r = 0; r < floor; r++) {
      _set(grid, 0, r, 'O');
      _set(grid, cols - 1, r, 'O');
    }
    if (hasCaveRoof) {
      for (int c = 1; c < cols - 1; c++) {
        _set(grid, c, 0, 'O');
        if (worldIdx == 2 && (c % 5 == 0 || c % 7 == 0)) _set(grid, c, 1, 'D');
      }
    }

    final mid = cols ~/ 2;
    final sideH = worldIdx == 5 ? 4 : (3 + (worldIdx % 2));
    final midH = 4 + (worldIdx % 3 == 0 ? 1 : 0);
    final leftX = 5 + (worldIdx % 2);
    final rightX = cols - 10 - (worldIdx % 2);

    // Distinct arena platform geometry per biome!
    if (worldIdx == 5 || worldIdx == 9) {
      for (int r = floor - 3; r < floor; r++) {
        _set(grid, leftX + 2, r, 'B');
        _set(grid, rightX + 1, r, 'B');
      }
    }
    for (int c = leftX; c <= leftX + 3; c++) {
      _set(grid, c, floor - sideH, worldIdx == 8 ? 'X' : 'F');
    }
    for (int c = mid - 2; c <= mid + 2; c++) {
      _set(grid, c, floor - midH, 'F');
    }
    for (int c = rightX; c <= rightX + 3; c++) {
      _set(grid, c, floor - sideH, worldIdx == 8 ? 'X' : 'F');
    }

    // Active signature arena hazards per biome Boss!
    switch (worldIdx) {
      case 0: // Meadow bouncy toadstools
        hazards.add(BiomeHazardSpec('toadstool', leftX + 5, floor - 1, w: 2));
        hazards.add(BiomeHazardSpec('toadstool', rightX - 3, floor - 1, w: 2));
        break;
      case 1: // Canyon sand geysers
        hazards.add(BiomeHazardSpec('sand_geyser', mid - 7, floor - 1, h: 4.5, param: 3.1, phase: 0.4));
        hazards.add(BiomeHazardSpec('sand_geyser', mid + 7, floor - 1, h: 4.5, param: 3.1, phase: 1.9));
        break;
      case 2: // Crystal falling stalactites
        hazards.add(BiomeHazardSpec('stalactite', mid - 6, 1, h: 1.4));
        hazards.add(BiomeHazardSpec('stalactite', mid + 6, 1, h: 1.4));
        hazards.add(BiomeHazardSpec('laser', mid, 1, h: 11, param: 3.4, phase: 0.5));
        break;
      case 3: // Frost gust & icicles
        hazards.add(BiomeHazardSpec('frost_gust', mid - 5, floor - 5, w: 10, h: 5, param: -55));
        hazards.add(BiomeHazardSpec('icicle', mid - 8, 1, h: 1.4));
        hazards.add(BiomeHazardSpec('icicle', mid + 8, 1, h: 1.4));
        break;
      case 4: // Sky moving platform + updrafts
        moving.add(MovingPlatSpec(mid - 2, floor - 2, 3.0, false, 4.5, 1.45));
        hazards.add(BiomeHazardSpec('updraft', leftX + 1, floor - 6, w: 2, h: 6, param: 1.0));
        hazards.add(BiomeHazardSpec('updraft', rightX + 1, floor - 6, w: 2, h: 6, param: 1.0));
        break;
      case 5: // Ruin swinging pendulum blade (sweeps cleanly across jump/head height!)
        hazards.add(BiomeHazardSpec('pendulum', mid, 4, w: 6.2, param: 2.15, phase: 0));
        break;
      case 6: // Coral launching bubble jets
        hazards.add(BiomeHazardSpec('bubble_jet', leftX + 5, floor - 1, h: 5.0, param: 2.6, phase: 0));
        hazards.add(BiomeHazardSpec('bubble_jet', rightX - 3, floor - 1, h: 5.0, param: 2.6, phase: 1.3));
        break;
      case 7: // Clockwork Firebar + Sawblade + Steam vent!
        moving.add(MovingPlatSpec(mid - 2, floor - 2, 3.0, false, 4.5, 1.55));
        firebars.add(FirebarSpec(mid, floor - 6, 3, 1.7));
        hazards.add(BiomeHazardSpec('saw', mid - 8, floor - 1, w: 16, param: 1.8));
        break;
      case 8: // Magma Forge: Dual Firebars + Jumping Lava Podoboos!
        firebars.add(FirebarSpec(mid - 8, floor - 5, 3, 1.8, 0));
        firebars.add(FirebarSpec(mid + 8, floor - 5, 3, -1.8, pi / 2));
        hazards.add(BiomeHazardSpec('podoboo', mid, floor + 2, h: 6.5, param: 2.4, phase: 0.2));
        break;
      case 9: // Astral Summit: Final Grand Gauntlet Arena!
        moving.add(MovingPlatSpec(mid - 2, floor - 2, 3.0, false, 4.5, 1.7));
        firebars.add(FirebarSpec(mid - 9, floor - 5, 3, 2.0, 0));
        firebars.add(FirebarSpec(mid + 9, floor - 5, 3, -2.0, pi / 2));
        hazards.add(BiomeHazardSpec('astral_laser', mid, 1, h: 11, param: 3.2, phase: 0.8));
        hazards.add(BiomeHazardSpec('updraft', leftX + 1, floor - 6, w: 2, h: 6, param: 1.0));
        break;
    }

    _set(grid, 3, floor - 1, 'S');
    _set(grid, cols - 6, floor - 1, 'S');
    if (worldIdx >= 2) _set(grid, mid, floor - 1, 'S');
    if (worldIdx.isOdd) {
      _set(grid, leftX + 1, floor - 1, 'C');
      _set(grid, rightX + 2, floor - 1, 'C');
    }
    if (worldIdx >= 4) {
      _set(grid, mid - 5 - (worldIdx % 2), floor - 2, 'K');
      _set(grid, mid + 5 + (worldIdx % 2), floor - 2, 'K');
    }
    if (worldIdx >= 6 && worldIdx != 8) {
      _set(grid, 10 + (worldIdx % 3), floor - 1, '^');
      _set(grid, cols - 12 - (worldIdx % 3), floor - 1, '^');
    }

    _set(grid, leftX + 1, floor - sideH - 3, 'P');
    _set(grid, mid, floor - midH - 3, 'Q');
    _set(grid, rightX + 1, floor - sideH - 3, 'P');

    stars.addAll([
      GridPoint(leftX + 1, floor - sideH - 1),
      GridPoint(mid, floor - midH - 1),
      GridPoint(rightX + 1, floor - sideH - 1),
    ]);
    chests.addAll([
      ChestSpawn('wood', leftX + 2, floor - sideH - 1),
      ChestSpawn('silver', mid + 1, floor - midH - 1),
      ChestSpawn('gold', cols - 3, floor - 1),
    ]);
    for (int c = 4; c < cols - 3; c += 6) {
      props.add(PropSpawn(c, floor - 1, 1.0 + (c % 2) * 0.2, c % 3));
    }
    _coinLine(coins, 9, 13, floor - 2);
    _coinLine(coins, cols - 14, cols - 10, floor - 2);

    // Keep props & coins cleanly in open air (never inside pillars, bricks, or crates!)
    final cleanBossProps = props
        .where((p) => p.r >= 0 && p.r < kLevelRows && !kSolidTiles.contains(grid[p.r][p.c]))
        .toList();
    final cleanBossCoins = coins
        .where((pt) => pt.r >= 0 && pt.r < kLevelRows && !kSolidTiles.contains(grid[pt.r][pt.c]))
        .toList();
    int bossC = mid + 6;
    if (kSolidTiles.contains(grid[floor - 2][bossC])) {
      for (int d = 1; d <= 6; d++) {
        if (bossC - d > leftX + 3 && !kSolidTiles.contains(grid[floor - 2][bossC - d])) {
          bossC = bossC - d;
          break;
        }
        if (bossC + d < cols - 6 && !kSolidTiles.contains(grid[floor - 2][bossC + d])) {
          bossC = bossC + d;
          break;
        }
      }
    }

    // Rewarding 2-phase (W1-W5) & 3-phase (W6-W10) Boss HP & speed! (W1: 6 HP -> W10: 14 HP)
    final hp = 6 + ((worldIdx * 8) / 9).round();
    return LevelData(
      levelNum: levelNum, worldIdx: worldIdx, stageInWorld: stageInWorld,
      title: title, isBoss: true, hasCaveRoof: hasCaveRoof, hasLavaPits: hasLavaPits,
      cols: cols, grid: grid,
      spawnC: 3.5, spawnR: floor - 2.0, goalC: cols - 4.5, goalR: floor - 1.0,
      checkpoint: null, coins: cleanBossCoins, stars: stars, chests: chests, props: cleanBossProps, enemies: enemies,
      movingPlatforms: moving, firebars: firebars, hazards: hazards,
      boss: BossSpec(bossC, floor - 2, hp, 88 + worldIdx * 5.6, 2, cols - 3, max(1.55, 2.65 - worldIdx * 0.12)),
      parTime: 65 + worldIdx * 6,
      timeLimit: 135 + worldIdx * 10,
      difficultyFactor: diff,
    );
  }

  // --- 90 INDIVIDUALLY AUTHORED, LENGTHY, PROGRESSIVELY HARDER STAGES ---
  final bp = kStageBlueprints[idx];
  final chunkList = bp.chunks;
  final maxGap = worldIdx < 2 ? 2 : (worldIdx < 6 ? 3 : 4);

  final maxCols = 40 + chunkList.length * 24 + 34;
  final grid = List.generate(kLevelRows, (_) => List.filled(maxCols, '.'));
  int curC = 0;
  int curY = bp.elev.first;
  GridPoint? checkpoint;
  final extraCheckpoints = <GridPoint>[];
  final starCands = <GridPoint>[];
  final chestCands = <ChestSpawn>[];

  // BEAT 1: Welcoming biome intro runway showing the biome's theme immediately!
  _fillGround(grid, 0, 7, curY);
  props.add(PropSpawn(1, curY - 1, 1.05, 0));
  props.add(PropSpawn(5, curY - 1, 0.85, 1));
  _coinLine(coins, 3, 5, curY - 2);
  if (worldIdx == 0) {
    _set(grid, 6, curY - 3, 'Q'); // Classic Mario 1-1 opening ? block!
  }
  curC = 8;

  for (int i = 0; i < chunkList.length; i++) {
    final type = chunkList[i];
    // Gently shift elevation along this stage's individual elevation profile!
    if (i > 0 && type != 'checkpoint' && type != 'sky_islands' && type != 'coral_hops') {
      final targetElev = bp.elev[i % bp.elev.length];
      if (targetElev < curY && curY > 9) curY--;
      if (targetElev > curY && curY < 12) curY++;
    }

    if (type == 'checkpoint') {
      _fillGround(grid, curC, curC + 8, curY);
      final cp = GridPoint(curC + 3, curY - 1);
      if (checkpoint == null) {
        checkpoint = cp;
      } else {
        extraCheckpoints.add(cp);
      }
      _set(grid, curC + 5, curY - 3, 'P');
      chestCands.add(ChestSpawn(extraCheckpoints.isNotEmpty ? 'silver' : 'wood', curC + 7, curY - 1));
      props.add(PropSpawn(curC + 1, curY - 1, 1.0, 2));
      _coinLine(coins, curC + 1, curC + 2, curY - 2);
      curC += 9;
      continue;
    }

    switch (type) {
      // --- OVERWORLD / CLASSIC MARIO CHUNKS ---
      case 'meadow':
        final len = rng.range(9, 12);
        final ny = curY == 12 ? 11 : 12;
        _fillGround(grid, curC, curC + len - 1, ny);
        props.add(PropSpawn(curC + 1, ny - 1, 1.1, 0));
        final mid = curC + len ~/ 2;
        _set(grid, mid - 2, ny - 3, 'B');
        _set(grid, mid - 1, ny - 3, 'Q');
        _set(grid, mid, ny - 3, rng.next() > 0.5 ? 'P' : 'B');
        _set(grid, mid + 1, ny - 3, 'Q');
        _set(grid, mid + 2, ny - 3, 'B');
        _coinArc(coins, mid - 2, mid + 2, ny - 6, ny - 5);
        starCands.add(GridPoint(mid, ny - 6));
        enemies.add(EnemySpawn(worldIdx >= 1 && rng.next() > 0.5 ? 'beetle' : 'puff', curC + len - 3, ny - 1, curC + 1, curC + len - 2));
        curY = ny;
        curC += len;
        break;

      case 'pipe_trio':
        // Classic Mario 1-1 ascending green pipe trio!
        _fillGround(grid, curC, curC + 13, curY);
        final pHeights = [1, 2, 3];
        for (int k = 0; k < 3; k++) {
          final px = curC + 2 + k * 4;
          final ph = pHeights[k];
          for (int h = 1; h < ph; h++) {
            _set(grid, px, curY - h, 'H');
          }
          _set(grid, px, curY - ph, 'T');
          _coinArc(coins, px - 1, px + 1, curY - ph - 2, curY - ph - 1);
          if (k < 2) {
            enemies.add(EnemySpawn('puff', px + 2, curY - 1, px + 1, px + 3));
          }
        }
        starCands.add(GridPoint(curC + 10, curY - 5));
        chestCands.add(ChestSpawn('wood', curC + 12, curY - 1));
        curC += 14;
        break;

      case 'block_arch':
        // Iconic Mario dual-tier block arch (safe lower path + high coin/chest reward path!)
        _fillGround(grid, curC, curC + 11, curY);
        for (int c = curC + 2; c <= curC + 9; c++) {
          if (c == curC + 4 || c == curC + 7) {
            _set(grid, c, curY - 3, 'Q');
          } else if (c == curC + 5) {
            _set(grid, c, curY - 3, 'P');
          } else {
            _set(grid, c, curY - 3, 'B');
          }
        }
        for (int c = curC + 4; c <= curC + 7; c++) {
          _set(grid, c, curY - 6, 'F');
        }
        _coinLine(coins, curC + 4, curC + 7, curY - 7);
        chestCands.add(ChestSpawn(diff > 0.35 ? 'silver' : 'wood', curC + 6, curY - 7));
        starCands.add(GridPoint(curC + 5, curY - 8));
        enemies.add(EnemySpawn('beetle', curC + 8, curY - 1, curC + 1, curC + 10));
        curC += 12;
        break;

      case 'stair_bridge':
        // Classic Mario brick staircase gap!
        _fillGround(grid, curC, curC + 4, curY);
        _set(grid, curC + 2, curY - 1, 'B');
        _set(grid, curC + 3, curY - 1, 'B');
        _set(grid, curC + 3, curY - 2, 'B');
        _set(grid, curC + 4, curY - 1, 'B');
        _set(grid, curC + 4, curY - 2, 'B');
        _set(grid, curC + 4, curY - 3, 'B');
        final gap = min(3, maxGap);
        _coinArc(coins, curC + 4, curC + 5 + gap, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 4 + gap ~/ 2, curY - 6));
        _fillGround(grid, curC + 5 + gap, curC + 9 + gap, curY);
        _set(grid, curC + 5 + gap, curY - 1, 'B');
        _set(grid, curC + 5 + gap, curY - 2, 'B');
        _set(grid, curC + 6 + gap, curY - 1, 'B');
        curC += 10 + gap;
        break;

      // --- DESERT / CANYON ARCHETYPE (W2) ---
      case 'pyramid':
        _fillGround(grid, curC, curC + 12, curY);
        for (int row = 0; row < 4; row++) {
          for (int c = curC + 2 + row; c <= curC + 10 - row; c++) {
            _set(grid, c, curY - 1 - row, 'B');
          }
        }
        chestCands.add(ChestSpawn('gold', curC + 6, curY - 5));
        _coinArc(coins, curC + 3, curC + 9, curY - 7, curY - 5);
        starCands.add(GridPoint(curC + 6, curY - 7));
        props.add(PropSpawn(curC + 1, curY - 1, 1.0, 0));
        enemies.add(EnemySpawn('beetle', curC + 11, curY - 1, curC + 10, curC + 12));
        curC += 13;
        break;

      case 'dune_crumbles':
        _fillGround(grid, curC, curC + 2, curY);
        for (int k = 0; k < 5; k++) {
          _set(grid, curC + 3 + k, curY, 'X');
        }
        _coinLine(coins, curC + 3, curC + 7, curY - 2);
        starCands.add(GridPoint(curC + 5, curY - 4));
        _fillGround(grid, curC + 8, curC + 12, curY);
        _set(grid, curC + 10, curY - 1, '^');
        _set(grid, curC + 10, curY - 3, 'Q');
        enemies.add(EnemySpawn('bat', curC + 5, curY - 5, curC + 2, curC + 10));
        curC += 13;
        break;

      case 'canyon_lifts':
        _fillGround(grid, curC, curC + 2, curY);
        moving.add(MovingPlatSpec(curC + 3, curY - 1, 3.0, true, 1.6, 1.15 + diff * 0.45));
        _set(grid, curC + 6, curY - 4, 'F');
        _set(grid, curC + 7, curY - 4, 'F');
        _set(grid, curC + 8, curY - 4, 'F');
        chestCands.add(ChestSpawn('silver', curC + 7, curY - 5));
        _coinLine(coins, curC + 6, curC + 8, curY - 6);
        starCands.add(GridPoint(curC + 7, curY - 7));
        _fillGround(grid, curC + 8, curC + 12, curY);
        curC += 13;
        break;

      // --- UNDERGROUND GROTTO (W3) ---
      case 'cave_tunnel':
        _fillGround(grid, curC, curC + 13, curY);
        // Sculpted subterranean stone ceiling & hidden upper gem ledge!
        for (int c = curC + 2; c <= curC + 11; c++) {
          _set(grid, c, curY - 5, 'O');
        }
        _set(grid, curC + 4, curY - 2, 'B');
        _set(grid, curC + 5, curY - 2, 'Q');
        _set(grid, curC + 6, curY - 2, 'P');
        _set(grid, curC + 8, curY - 1, 'K');
        _set(grid, curC + 8, curY - 2, 'K');
        _coinLine(coins, curC + 3, curC + 10, curY - 7); // Secret upper cave route!
        chestCands.add(ChestSpawn('silver', curC + 9, curY - 6));
        starCands.add(GridPoint(curC + 6, curY - 7));
        enemies.add(EnemySpawn('bat', curC + 5, curY - 3, curC + 2, curC + 11));
        enemies.add(EnemySpawn('beetle', curC + 10, curY - 1, curC + 9, curC + 12));
        curC += 14;
        break;

      case 'spring_shaft':
        _fillGround(grid, curC, curC + 4, curY);
        _set(grid, curC + 2, curY - 1, 'S');
        for (int r = curY - 5; r < curY; r++) {
          _set(grid, curC + 4, r, 'O');
        }
        _fillGround(grid, curC + 5, curC + 10, max(9, curY - 3));
        _coinArc(coins, curC + 2, curC + 6, curY - 7, curY - 4);
        starCands.add(GridPoint(curC + 6, curY - 6));
        chestCands.add(ChestSpawn('wood', curC + 8, max(9, curY - 3) - 1));
        enemies.add(EnemySpawn('puff', curC + 9, max(9, curY - 3) - 1, curC + 6, curC + 10));
        curY = max(9, curY - 3);
        curC += 11;
        break;

      // --- FROST PEAK (W4) ---
      case 'ice_runway':
        // High-momentum slippery ice slide with rhythmic spike hops & low coins!
        _fillGround(grid, curC, curC + 14, curY);
        _set(grid, curC + 4, curY - 1, '^');
        _set(grid, curC + 9, curY - 1, '^');
        _set(grid, curC + 10, curY - 1, '^');
        _set(grid, curC + 7, curY - 3, 'Q');
        _coinLine(coins, curC + 2, curC + 3, curY - 2);
        _coinArc(coins, curC + 3, curC + 5, curY - 4, curY - 2);
        _coinArc(coins, curC + 8, curC + 11, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 10, curY - 5));
        enemies.add(EnemySpawn('beetle', curC + 6, curY - 1, curC + 5, curC + 8));
        props.add(PropSpawn(curC + 1, curY - 1, 1.15, 0));
        props.add(PropSpawn(curC + 13, curY - 1, 1.0, 2));
        curC += 15;
        break;

      case 'glacier_peaks':
        _fillGround(grid, curC, curC + 3, curY);
        final pk1 = max(9, curY - 2);
        _fillGround(grid, curC + 4, curC + 6, pk1);
        _set(grid, curC + 5, pk1 - 3, 'P');
        final pk2 = max(8, curY - 3);
        _fillGround(grid, curC + 8, curC + 10, pk2);
        chestCands.add(ChestSpawn('gold', curC + 9, pk2 - 1));
        _fillGround(grid, curC + 11, curC + 14, curY);
        _coinArc(coins, curC + 3, curC + 11, pk2 - 2, curY - 2);
        starCands.add(GridPoint(curC + 9, pk2 - 4));
        curC += 15;
        break;

      // --- CLOUD CITADEL / SKY ATHLETIC (W5, W7, W10) ---
      case 'sky_islands':
        // True Mario Athletic sky level: NO continuous floor, pure floating sky-decks!
        _fillGround(grid, curC, curC + 2, curY);
        for (int k = 0; k < 3; k++) {
          final ic = curC + 4 + k * 4;
          final ir = curY - 1 - (k % 2);
          _set(grid, ic, ir, 'F');
          _set(grid, ic + 1, ir, 'F');
          _set(grid, ic + 2, ir, 'F');
          _coinArc(coins, ic - 1, ic + 2, ir - 3, ir - 1);
          if (k == 1) {
            enemies.add(EnemySpawn('bat', ic + 1, ir - 3, ic - 2, ic + 4));
            chestCands.add(ChestSpawn('silver', ic + 1, ir - 1));
          }
        }
        starCands.add(GridPoint(curC + 9, curY - 5));
        _fillGround(grid, curC + 16, curC + 18, curY);
        curC += 19;
        break;

      case 'vertical_lifts':
        _fillGround(grid, curC, curC + 2, curY);
        moving.add(MovingPlatSpec(curC + 3, curY - 2, 3.0, true, 2.0, 1.3 + diff * 0.4));
        moving.add(MovingPlatSpec(curC + 7, curY - 3, 3.0, true, 1.8, -1.2 - diff * 0.35));
        _coinArc(coins, curC + 3, curC + 10, curY - 6, curY - 3);
        starCands.add(GridPoint(curC + 8, curY - 6));
        _fillGround(grid, curC + 11, curC + 13, curY);
        curC += 14;
        break;

      case 'spring_chain':
        _fillGround(grid, curC, curC + 2, curY);
        _set(grid, curC + 2, curY - 1, 'S');
        for (int c = curC + 4; c <= curC + 7; c++) {
          _set(grid, c, curY - 3, 'F');
        }
        _set(grid, curC + 6, curY - 4, 'S');
        for (int c = curC + 8; c <= curC + 11; c++) {
          _set(grid, c, curY - 5, 'F');
        }
        chestCands.add(ChestSpawn('gold', curC + 10, curY - 6));
        _coinArc(coins, curC + 2, curC + 10, curY - 8, curY - 4);
        starCands.add(GridPoint(curC + 10, curY - 8));
        _fillGround(grid, curC + 9, curC + 13, curY);
        curC += 14;
        break;

      // --- MOSSY RUINS / JUNGLE TEMPLE (W6) ---
      case 'temple_tower':
        // Tall vertical climbable tower encouraging Wall-Jumping + reward Gold Chest at summit!
        _fillGround(grid, curC, curC + 11, curY);
        for (int r = curY - 4; r < curY; r++) {
          _set(grid, curC + 5, r, 'O');
          _set(grid, curC + 6, r, 'O');
        }
        _set(grid, curC + 2, curY - 2, 'F');
        _set(grid, curC + 3, curY - 2, 'F');
        _set(grid, curC + 8, curY - 2, 'F');
        _set(grid, curC + 9, curY - 2, 'F');
        chestCands.add(ChestSpawn('gold', curC + 5, curY - 5));
        _coinArc(coins, curC + 2, curC + 9, curY - 7, curY - 4);
        starCands.add(GridPoint(curC + 6, curY - 7));
        enemies.add(EnemySpawn('puff', curC + 3, curY - 1, curC + 1, curC + 4));
        enemies.add(EnemySpawn('beetle', curC + 8, curY - 1, curC + 7, curC + 10));
        curC += 12;
        break;

      case 'ruin_courtyard':
        _fillGround(grid, curC, curC + 12, curY);
        _set(grid, curC + 2, curY - 1, 'O');
        _set(grid, curC + 2, curY - 2, 'O');
        _set(grid, curC + 10, curY - 1, 'O');
        _set(grid, curC + 10, curY - 2, 'O');
        for (int c = curC + 3; c <= curC + 9; c++) {
          _set(grid, c, curY - 4, 'F');
        }
        _set(grid, curC + 5, curY - 1, '^');
        _set(grid, curC + 7, curY - 1, '^');
        _coinLine(coins, curC + 4, curC + 8, curY - 5);
        chestCands.add(ChestSpawn('silver', curC + 6, curY - 5));
        starCands.add(GridPoint(curC + 6, curY - 7));
        enemies.add(EnemySpawn('bat', curC + 6, curY - 6, curC + 2, curC + 10));
        curC += 13;
        break;

      // --- CORAL ATOLL (W7) ---
      case 'coral_hops':
        _fillGround(grid, curC, curC + 2, curY);
        for (int k = 0; k < 4; k++) {
          final ic = curC + 4 + k * 3;
          final ir = curY - (k.isEven ? 1 : 2);
          _set(grid, ic, ir, 'O');
          _set(grid, ic + 1, ir, 'O');
          _coinLine(coins, ic, ic + 1, ir - 2);
        }
        props.add(PropSpawn(curC + 1, curY - 1, 1.1, 0));
        starCands.add(GridPoint(curC + 10, curY - 5));
        chestCands.add(ChestSpawn('silver', curC + 14, curY - 2));
        _fillGround(grid, curC + 16, curC + 19, curY);
        curC += 20;
        break;

      // --- CLOCKWORK FOUNDRY & MAGMA FORGE (W8, W9, W10) ---
      case 'gear_firebar':
      case 'castle_firebar':
        _fillGround(grid, curC, curC + 13, curY);
        final hubC = curC + 6;
        final hubR = curY - 3;
        _set(grid, hubC, hubR, 'O');
        firebars.add(FirebarSpec(
          hubC,
          hubR,
          worldIdx >= 8 ? 4 : 3,
          (worldIdx >= 8 ? 1.85 : 1.45) * (rng.next() > 0.5 ? 1 : -1),
          rng.next() * pi,
        ));
        _set(grid, curC + 3, curY - 4, 'B');
        _set(grid, curC + 4, curY - 4, 'Q');
        _set(grid, curC + 8, curY - 4, 'Q');
        _set(grid, curC + 9, curY - 4, 'B');
        _coinArc(coins, curC + 3, curC + 9, curY - 6, curY - 5);
        starCands.add(GridPoint(hubC, curY - 7));
        if (worldIdx >= 8) {
          enemies.add(EnemySpawn('beetle', curC + 11, curY - 1, curC + 9, curC + 12));
        }
        curC += 14;
        break;

      case 'conveyor_lifts':
        _fillGround(grid, curC, curC + 2, curY);
        moving.add(MovingPlatSpec(curC + 3, curY - 1, 3.0, false, 1.8, 1.45 + diff * 0.35));
        moving.add(MovingPlatSpec(curC + 8, curY - 2, 3.0, false, 1.8, -1.55 - diff * 0.35));
        _coinLine(coins, curC + 4, curC + 10, curY - 4);
        starCands.add(GridPoint(curC + 7, curY - 5));
        _fillGround(grid, curC + 12, curC + 15, curY);
        chestCands.add(ChestSpawn('silver', curC + 14, curY - 1));
        curC += 16;
        break;

      case 'factory_stack':
        _fillGround(grid, curC, curC + 10, curY);
        _set(grid, curC + 4, curY - 1, 'C');
        _set(grid, curC + 4, curY - 2, 'K');
        _set(grid, curC + 5, curY - 1, 'C');
        _set(grid, curC + 5, curY - 2, 'C');
        _set(grid, curC + 6, curY - 1, 'K');
        _set(grid, curC + 5, curY - 4, 'Q');
        _set(grid, curC + 6, curY - 4, 'P');
        chestCands.add(ChestSpawn('gold', curC + 8, curY - 1));
        _coinArc(coins, curC + 3, curC + 7, curY - 6, curY - 4);
        starCands.add(GridPoint(curC + 5, curY - 6));
        enemies.add(EnemySpawn('beetle', curC + 2, curY - 1, curC + 1, curC + 3));
        curC += 11;
        break;

      case 'lava_crumble':
        // Intense castle crumbling-bridge gauntlet directly over glowing lava pits!
        _fillGround(grid, curC, curC + 2, curY);
        _set(grid, curC + 3, curY, 'X');
        _set(grid, curC + 4, curY, 'X');
        _set(grid, curC + 6, curY, 'X');
        _set(grid, curC + 7, curY, 'X');
        _set(grid, curC + 9, curY, 'X');
        _set(grid, curC + 10, curY, 'X');
        _coinArc(coins, curC + 3, curC + 10, curY - 3, curY - 2);
        starCands.add(GridPoint(curC + 6, curY - 4));
        _fillGround(grid, curC + 11, curC + 14, curY);
        enemies.add(EnemySpawn('bat', curC + 6, curY - 5, curC + 2, curC + 11));
        curC += 15;
        break;

      case 'castle_spikes':
        _fillGround(grid, curC, curC + 11, curY);
        _set(grid, curC + 3, curY - 1, '^');
        _set(grid, curC + 4, curY - 1, '^');
        _set(grid, curC + 7, curY - 1, '^');
        _set(grid, curC + 8, curY - 1, '^');
        _set(grid, curC + 5, curY - 3, 'F');
        _set(grid, curC + 6, curY - 3, 'F');
        _coinLine(coins, curC + 5, curC + 6, curY - 4);
        starCands.add(GridPoint(curC + 6, curY - 5));
        chestCands.add(ChestSpawn('silver', curC + 10, curY - 1));
        curC += 12;
        break;

      // --- SHARED RICH SET-PIECES ---
      case 'bomb_cache':
        _fillGround(grid, curC, curC + 10, curY);
        _set(grid, curC + 4, curY - 1, 'K');
        _set(grid, curC + 4, curY - 2, 'K');
        _set(grid, curC + 5, curY - 2, 'B');
        _set(grid, curC + 6, curY - 2, 'B');
        _set(grid, curC + 7, curY - 2, 'B');
        _set(grid, curC + 6, curY - 1, 'Q');
        chestCands.add(ChestSpawn(diff > 0.35 ? 'silver' : 'wood', curC + 7, curY - 3));
        _coinLine(coins, curC + 5, curC + 7, curY - 4);
        starCands.add(GridPoint(curC + 6, curY - 5));
        props.add(PropSpawn(curC + 2, curY - 1, 0.95, 1));
        curC += 11;
        break;

      case 'pipes':
        final len = rng.range(10, 12);
        _fillGround(grid, curC, curC + len - 1, curY);
        final p1 = curC + 2;
        final p2 = curC + len - 4;
        _set(grid, p1, curY - 1, 'H');
        _set(grid, p1, curY - 2, 'T');
        final h2 = rng.next() > 0.4 ? 3 : 2;
        for (int h = 1; h < h2; h++) {
          _set(grid, p2, curY - h, 'H');
        }
        _set(grid, p2, curY - h2, 'T');
        _coinArc(coins, p1 + 1, p2 - 1, curY - 4, curY - 2);
        if (p2 - p1 >= 4) {
          enemies.add(EnemySpawn('puff', (p1 + p2) ~/ 2, curY - 1, p1 + 1, p2 - 1));
        }
        props.add(PropSpawn(curC + len - 2, curY - 1, 1.0, 2));
        starCands.add(GridPoint(p2, curY - h2 - 2));
        curC += len;
        break;

      case 'crates':
        _fillGround(grid, curC, curC + 9, curY);
        for (int c = curC + 3; c <= curC + 6; c++) {
          _set(grid, c, curY - 1, 'C');
        }
        _set(grid, curC + 4, curY - 2, 'C');
        _set(grid, curC + 5, curY - 2, 'C');
        _set(grid, curC + 4, curY - 4, 'Q');
        _set(grid, curC + 5, curY - 4, 'P');
        _coinLine(coins, curC + 3, curC + 6, curY - 5);
        starCands.add(GridPoint(curC + 4, curY - 6));
        enemies.add(EnemySpawn('beetle', curC + 8, curY - 1, curC + 7, curC + 9));
        curC += 10;
        break;

      case 'spring':
        final gap = min(4, maxGap);
        _fillGround(grid, curC, curC + 2, curY);
        _set(grid, curC + 2, curY - 1, 'S');
        final skyY = curY - 4;
        for (int c = curC + 4; c <= curC + 5 + gap; c++) {
          _set(grid, c, skyY, 'F');
        }
        chestCands.add(ChestSpawn('gold', curC + 5 + gap - 1, skyY - 1));
        _coinArc(coins, curC + 3, curC + 4 + gap, skyY - 3, skyY - 1);
        starCands.add(GridPoint(curC + 5, skyY - 2));
        _fillGround(grid, curC + 3 + gap, curC + 7 + gap, curY);
        _set(grid, curC + 5 + gap, curY - 3, 'Q');
        curC += 8 + gap;
        break;

      case 'crumble':
        final gl = rng.range(4, diff > 0.5 ? 6 : 5);
        _fillGround(grid, curC, curC + 1, curY);
        for (int k = 0; k < gl; k++) {
          _set(grid, curC + 2 + k, curY, 'X');
          if (k.isOdd) coins.add(GridPoint(curC + 2 + k, curY - 2));
        }
        starCands.add(GridPoint(curC + 2 + gl ~/ 2, curY - 4));
        _fillGround(grid, curC + 2 + gl, curC + 4 + gl, curY);
        curC += gl + 5;
        break;

      case 'lift':
        final gap = rng.range(5, 7);
        _fillGround(grid, curC, curC + 2, curY);
        moving.add(MovingPlatSpec(curC + 3, curY - 1, 3.0, false, max(1.0, (gap - 2.6) / 2), 1.0 + diff * 0.6));
        _coinArc(coins, curC + 3, curC + 2 + gap, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 2 + gap ~/ 2, curY - 4));
        _fillGround(grid, curC + 3 + gap, curC + 6 + gap, curY);
        curC += gap + 7;
        break;

      case 'dual':
        _fillGround(grid, curC, curC + 11, curY);
        _set(grid, curC + 1, curY - 2, 'B');
        for (int c = curC + 3; c <= curC + 9; c++) {
          _set(grid, c, curY - 4, 'F');
        }
        chestCands.add(ChestSpawn('silver', curC + 8, curY - 5));
        _coinLine(coins, curC + 4, curC + 7, curY - 6);
        starCands.add(GridPoint(curC + 6, curY - 7));
        _set(grid, curC + 6, curY - 2, 'Q');
        enemies.add(EnemySpawn(rng.next() > 0.4 ? 'beetle' : 'puff', curC + 5, curY - 1, curC + 2, curC + 10));
        curC += 12;
        break;

      case 'pipe_gauntlet':
        // 4 alternating-height pipe corridor with bouncing enemies & overhead coin arcs!
        _fillGround(grid, curC, curC + 16, curY);
        final hs = [2, 3, 2, 4];
        for (int k = 0; k < 4; k++) {
          final px = curC + 2 + k * 4;
          final ph = min(hs[k], hasCaveRoof ? 3 : 4);
          for (int h = 1; h < ph; h++) {
            _set(grid, px, curY - h, 'H');
          }
          _set(grid, px, curY - ph, 'T');
          _coinArc(coins, px - 1, px + 1, curY - ph - 2, curY - ph - 1);
          if (k < 3) {
            enemies.add(EnemySpawn(k.isEven ? 'puff' : 'beetle', px + 2, curY - 1, px + 1, px + 3));
          }
        }
        starCands.add(GridPoint(curC + 14, curY - 5));
        chestCands.add(ChestSpawn(stageInWorld >= 5 ? 'silver' : 'wood', curC + 15, curY - 1));
        curC += 17;
        break;

      case 'spike_gauntlet':
        // Rhythmic spike pit hops with safe elevated 'F' high-road bypass & reward coins!
        _fillGround(grid, curC, curC + 14, curY);
        _set(grid, curC + 3, curY - 1, '^');
        _set(grid, curC + 4, curY - 1, '^');
        _set(grid, curC + 7, curY - 1, '^');
        _set(grid, curC + 10, curY - 1, '^');
        _set(grid, curC + 11, curY - 1, '^');
        for (int c = curC + 4; c <= curC + 10; c++) {
          _set(grid, c, curY - 3, 'F');
        }
        _coinLine(coins, curC + 4, curC + 10, curY - 4);
        starCands.add(GridPoint(curC + 7, curY - 5));
        enemies.add(EnemySpawn('bat', curC + 7, curY - 5, curC + 2, curC + 12));
        curC += 15;
        break;

      case 'bomb_vault':
        // Hidden Royal Gold Chest & Star locked inside a cracked 'K' stone chamber — reward Solar Bomb play!
        _fillGround(grid, curC, curC + 12, curY);
        _set(grid, curC + 3, curY - 1, 'K');
        _set(grid, curC + 3, curY - 2, 'K');
        _set(grid, curC + 3, curY - 3, 'B');
        _set(grid, curC + 4, curY - 3, 'B');
        _set(grid, curC + 5, curY - 3, 'B');
        _set(grid, curC + 6, curY - 3, 'B');
        _set(grid, curC + 7, curY - 3, 'B');
        _set(grid, curC + 7, curY - 1, 'K');
        _set(grid, curC + 7, curY - 2, 'K');
        chestCands.add(ChestSpawn('gold', curC + 5, curY - 1));
        _coinLine(coins, curC + 4, curC + 6, curY - 4);
        starCands.add(GridPoint(curC + 5, curY - 5));
        enemies.add(EnemySpawn('beetle', curC + 10, curY - 1, curC + 8, curC + 11));
        curC += 13;
        break;

      case 'lift_bridge':
        // Horizontal + vertical moving lift combo with bat patrol & overhead coin arc!
        _fillGround(grid, curC, curC + 2, curY);
        moving.add(MovingPlatSpec(curC + 3, curY - 1, 3.0, false, 1.8, 1.3 + diff * 0.4));
        moving.add(MovingPlatSpec(curC + 8, max(8, curY - 2), 3.0, true, hasCaveRoof ? 1.5 : 2.1, 1.25 + diff * 0.4));
        _coinArc(coins, curC + 3, curC + 11, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 9, curY - 6));
        enemies.add(EnemySpawn('bat', curC + 7, max(5, curY - 5), curC + 3, curC + 12));
        _fillGround(grid, curC + 12, curC + 15, curY);
        chestCands.add(ChestSpawn('silver', curC + 14, curY - 1));
        curC += 16;
        break;

      case 'crumble_stairs':
        // Ascending crumbling 'X' stepping stones over pit / molten lava!
        _fillGround(grid, curC, curC + 2, curY);
        _set(grid, curC + 4, curY, 'X');
        _set(grid, curC + 5, curY, 'X');
        _set(grid, curC + 7, max(9, curY - 1), 'X');
        _set(grid, curC + 8, max(9, curY - 1), 'X');
        _set(grid, curC + 10, max(8, curY - 2), 'X');
        _set(grid, curC + 11, max(8, curY - 2), 'X');
        _coinArc(coins, curC + 4, curC + 11, max(5, curY - 4), curY - 2);
        starCands.add(GridPoint(curC + 8, max(6, curY - 4)));
        enemies.add(EnemySpawn('bat', curC + 8, max(5, curY - 5), curC + 3, curC + 12));
        _fillGround(grid, curC + 13, curC + 16, curY);
        curC += 17;
        break;

      case 'double_firebar':
        // Twin counter-rotating spinning Mario Firebars guarding a high-value gold reward!
        _fillGround(grid, curC, curC + 17, curY);
        final h1 = curC + 5;
        final h2 = curC + 12;
        final hR = curY - 3;
        _set(grid, h1, hR, 'O');
        _set(grid, h2, hR, 'O');
        firebars.add(FirebarSpec(h1, hR, worldIdx >= 8 ? 4 : 3, 1.55 + diff * 0.45, 0));
        firebars.add(FirebarSpec(h2, hR, worldIdx >= 8 ? 4 : 3, -(1.65 + diff * 0.45), pi / 2));
        _set(grid, curC + 8, curY - 4, 'Q');
        _set(grid, curC + 9, curY - 4, 'P');
        chestCands.add(ChestSpawn('gold', curC + 15, curY - 1));
        _coinLine(coins, curC + 7, curC + 10, curY - 5);
        starCands.add(GridPoint(curC + 8, curY - 6));
        if (stageInWorld >= 4) {
          enemies.add(EnemySpawn('beetle', curC + 9, curY - 1, curC + 6, curC + 11));
        }
        curC += 18;
        break;

      // --- NEW v4.0 BIOME-EXCLUSIVE INTERACTIVE OBSTACLES ---
      case 'toadstool_grove':
        // W1 Meadow: Giant bouncy toadstool caps lifting you to sky coin bonus!
        _fillGround(grid, curC, curC + 13, curY);
        hazards.add(BiomeHazardSpec('toadstool', curC + 3, curY - 1, w: 2));
        hazards.add(BiomeHazardSpec('toadstool', curC + 9, curY - 1, w: 2));
        for (int c = curC + 5; c <= curC + 8; c++) {
          _set(grid, c, max(6, curY - 4), 'F');
        }
        _coinArc(coins, curC + 3, curC + 10, max(4, curY - 6), curY - 3);
        starCands.add(GridPoint(curC + 6, max(5, curY - 6)));
        enemies.add(EnemySpawn('puff', curC + 6, curY - 1, curC + 5, curC + 8));
        chestCands.add(ChestSpawn('wood', curC + 12, curY - 1));
        curC += 14;
        break;

      case 'quicksand_run':
        // W2/W7: Golden quicksand bed slowing runners — hop across ledges & enemies!
        _fillGround(grid, curC, curC + 14, curY);
        hazards.add(BiomeHazardSpec('quicksand', curC + 3, curY, w: 8, h: 1));
        _set(grid, curC + 6, curY - 2, 'F');
        _set(grid, curC + 7, curY - 2, 'F');
        _set(grid, curC + 8, curY - 2, 'F');
        _coinArc(coins, curC + 3, curC + 10, curY - 5, curY - 2);
        starCands.add(GridPoint(curC + 7, curY - 5));
        enemies.add(EnemySpawn('bat', curC + 7, curY - 5, curC + 2, curC + 12));
        curC += 15;
        break;

      case 'sand_geyser_run':
        // W2 Canyon: Timed vertical sand geysers erupting between sandstone pillars!
        _fillGround(grid, curC, curC + 15, curY);
        final phG = rng.next() * 1.4;
        hazards.add(BiomeHazardSpec('sand_geyser', curC + 4, curY - 1, h: 4.5, param: max(2.2, 2.9 - diff * 0.4), phase: phG));
        hazards.add(BiomeHazardSpec('sand_geyser', curC + 10, curY - 1, h: 4.5, param: max(2.2, 2.9 - diff * 0.4), phase: phG + 1.35));
        _set(grid, curC + 7, curY - 2, 'O');
        _coinArc(coins, curC + 3, curC + 11, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 7, curY - 5));
        chestCands.add(ChestSpawn('silver', curC + 13, curY - 1));
        enemies.add(EnemySpawn('beetle', curC + 13, curY - 1, curC + 11, curC + 14));
        curC += 16;
        break;

      case 'dart_canyon':
        // W2/W6: Ancient stone dart totems firing periodic horizontal darts!
        _fillGround(grid, curC, curC + 14, curY);
        hazards.add(BiomeHazardSpec('dart_totem', curC + 12, curY - 1, param: max(1.65, 2.8 - diff * 0.9), phase: rng.next()));
        _set(grid, curC + 5, curY - 3, 'F');
        _set(grid, curC + 6, curY - 3, 'F');
        _set(grid, curC + 7, curY - 3, 'F');
        _coinLine(coins, curC + 4, curC + 8, curY - 4);
        starCands.add(GridPoint(curC + 6, curY - 5));
        enemies.add(EnemySpawn(rng.next() > 0.45 ? 'beetle' : 'puff', curC + 9, curY - 1, curC + 3, curC + 11));
        curC += 15;
        break;

      case 'stalactite_hall':
        // W3 Crystal Grotto: Overhead crystal stalactites that shake & drop as you pass under!
        _fillGround(grid, curC, curC + 15, curY);
        hazards.add(BiomeHazardSpec('stalactite', curC + 4, 1, h: 1.5));
        hazards.add(BiomeHazardSpec('stalactite', curC + 8, 1, h: 1.5));
        hazards.add(BiomeHazardSpec('stalactite', curC + 12, 1, h: 1.5));
        _set(grid, curC + 6, curY - 3, 'Q');
        _set(grid, curC + 10, curY - 3, 'P');
        _coinLine(coins, curC + 3, curC + 12, curY - 2);
        starCands.add(GridPoint(curC + 8, curY - 5));
        enemies.add(EnemySpawn('bat', curC + 7, max(4, curY - 4), curC + 2, curC + 13));
        curC += 16;
        break;

      case 'crystal_laser_run':
        // W3 Crystal Grotto: Pulsing cyan quartz laser pillars between ledges!
        _fillGround(grid, curC, curC + 15, curY);
        final phL = rng.next() * 1.5;
        hazards.add(BiomeHazardSpec('laser', curC + 5, 1, h: curY - 1.0, param: max(2.4, 3.2 - diff * 0.5), phase: phL));
        hazards.add(BiomeHazardSpec('laser', curC + 11, 1, h: curY - 1.0, param: max(2.4, 3.2 - diff * 0.5), phase: phL + 1.45));
        _set(grid, curC + 8, curY - 3, 'F');
        _set(grid, curC + 9, curY - 3, 'F');
        _coinLine(coins, curC + 6, curC + 10, curY - 4);
        starCands.add(GridPoint(curC + 8, curY - 5));
        chestCands.add(ChestSpawn('silver', curC + 14, curY - 1));
        curC += 16;
        break;

      case 'icicle_pass':
        // W4 Frost Peak: Slippery ice floor + falling icicle ceiling drops!
        _fillGround(grid, curC, curC + 15, curY);
        hazards.add(BiomeHazardSpec('icicle', curC + 4, 1, h: 1.5));
        hazards.add(BiomeHazardSpec('icicle', curC + 8, 1, h: 1.5));
        hazards.add(BiomeHazardSpec('icicle', curC + 12, 1, h: 1.5));
        _set(grid, curC + 6, curY - 1, '^');
        _set(grid, curC + 10, curY - 1, '^');
        _coinArc(coins, curC + 4, curC + 12, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 8, curY - 5));
        enemies.add(EnemySpawn('beetle', curC + 3, curY - 1, curC + 1, curC + 5));
        curC += 16;
        break;

      case 'frost_gust_run':
        // W4 Frost Peak: Swirling blizzard headwind pushing against your sprint!
        _fillGround(grid, curC, curC + 15, curY);
        final gustTop = max(4, curY - 5);
        hazards.add(BiomeHazardSpec('frost_gust', curC + 3, gustTop, w: 9, h: (curY - gustTop).toDouble(), param: -(48 + diff * 18)));
        _set(grid, curC + 5, curY - 1, '^');
        _set(grid, curC + 9, curY - 1, '^');
        _set(grid, curC + 7, curY - 3, 'Q');
        _coinArc(coins, curC + 4, curC + 10, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 7, curY - 5));
        chestCands.add(ChestSpawn('gold', curC + 13, curY - 1));
        curC += 16;
        break;

      case 'updraft_climb':
        // W5/W10: Shimmering sky updraft columns that carry you high to floating coin decks!
        _fillGround(grid, curC, curC + 3, curY);
        final upTop = max(3, curY - 7);
        hazards.add(BiomeHazardSpec('updraft', curC + 4, upTop, w: 2.5, h: (curY - upTop + 1).toDouble(), param: 1.0));
        for (int c = curC + 7; c <= curC + 10; c++) {
          _set(grid, c, max(5, curY - 5), 'F');
        }
        _coinLine(coins, curC + 7, curC + 10, max(4, curY - 6));
        starCands.add(GridPoint(curC + 8, max(3, curY - 7)));
        chestCands.add(ChestSpawn('silver', curC + 9, max(4, curY - 6)));
        _fillGround(grid, curC + 7, curC + 13, curY);
        enemies.add(EnemySpawn('bat', curC + 9, max(5, curY - 3), curC + 6, curC + 13));
        curC += 14;
        break;

      case 'thunder_bridge':
        // W5 Cloud Citadel: Elevated sky bridge under drifting Thunder Clouds!
        _fillGround(grid, curC, curC + 2, curY);
        for (int c = curC + 3; c <= curC + 11; c++) {
          _set(grid, c, curY, 'F');
        }
        final phT = rng.next() * 1.4;
        hazards.add(BiomeHazardSpec('thunder_cloud', curC + 6, max(2, curY - 6), param: max(2.2, 3.0 - diff * 0.5), phase: phT));
        hazards.add(BiomeHazardSpec('thunder_cloud', curC + 10, max(2, curY - 6), param: max(2.2, 3.0 - diff * 0.5), phase: phT + 1.5));
        _coinLine(coins, curC + 4, curC + 10, curY - 2);
        starCands.add(GridPoint(curC + 8, curY - 4));
        _fillGround(grid, curC + 12, curC + 15, curY);
        curC += 16;
        break;

      case 'pendulum_hall':
        // W6/W8/W10: Iconic swinging temple axe / wrecking pendulum sweeping jump height!
        _fillGround(grid, curC, curC + 16, curY);
        final pR = max(2, curY - 6);
        final pLen = (curY - pR - 1.0).clamp(3.8, 5.2);
        hazards.add(BiomeHazardSpec('pendulum', curC + 6, pR, w: pLen, param: 1.85 + diff * 0.55, phase: rng.next() * 1.2));
        hazards.add(BiomeHazardSpec('pendulum', curC + 12, pR, w: pLen, param: -(1.95 + diff * 0.55), phase: pi / 2 + rng.next() * 0.8));
        _coinArc(coins, curC + 4, curC + 13, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 9, curY - 5));
        chestCands.add(ChestSpawn('gold', curC + 15, curY - 1));
        curC += 17;
        break;

      case 'bubble_jet_run':
        // W7 Coral Atoll: Playful bursting sea bubble jets that launch you up onto coral decks!
        _fillGround(grid, curC, curC + 15, curY);
        final phB = rng.next() * 1.2;
        hazards.add(BiomeHazardSpec('bubble_jet', curC + 4, curY - 1, h: 5.5, param: 2.5, phase: phB));
        hazards.add(BiomeHazardSpec('bubble_jet', curC + 10, curY - 1, h: 5.5, param: 2.5, phase: phB + 1.25));
        for (int c = curC + 6; c <= curC + 8; c++) {
          _set(grid, c, max(5, curY - 4), 'F');
        }
        _coinLine(coins, curC + 6, curC + 8, max(4, curY - 5));
        starCands.add(GridPoint(curC + 7, max(3, curY - 6)));
        enemies.add(EnemySpawn('bat', curC + 7, max(4, curY - 3), curC + 3, curC + 12));
        curC += 16;
        break;

      case 'sawblade_run':
        // W8/W9/W10: Sliding spinning steel buzzsaw on a riveted floor track!
        _fillGround(grid, curC, curC + 15, curY);
        hazards.add(BiomeHazardSpec('saw', curC + 3, curY - 1, w: 9, param: 1.7 + diff * 0.85, phase: rng.next() * 2.0));
        _set(grid, curC + 6, curY - 3, 'F');
        _set(grid, curC + 7, curY - 3, 'F');
        _set(grid, curC + 8, curY - 3, 'F');
        _coinLine(coins, curC + 5, curC + 9, curY - 4);
        starCands.add(GridPoint(curC + 7, curY - 5));
        enemies.add(EnemySpawn('beetle', curC + 13, curY - 1, curC + 11, curC + 14));
        curC += 16;
        break;

      case 'steam_vent_hall':
        // W8/W9: Timed scalding steam vents bursting from brass pipes!
        _fillGround(grid, curC, curC + 15, curY);
        final phS = rng.next() * 1.1;
        hazards.add(BiomeHazardSpec('steam_vent', curC + 4, curY - 1, h: 4.5, param: max(2.1, 2.7 - diff * 0.4), phase: phS));
        hazards.add(BiomeHazardSpec('steam_vent', curC + 9, curY - 1, h: 4.5, param: max(2.1, 2.7 - diff * 0.4), phase: phS + 1.3));
        hazards.add(BiomeHazardSpec('steam_vent', curC + 13, curY - 1, h: 4.5, param: max(2.1, 2.7 - diff * 0.4), phase: phS + 0.65));
        _set(grid, curC + 6, curY - 3, 'Q');
        _coinArc(coins, curC + 4, curC + 12, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 9, curY - 6));
        curC += 16;
        break;

      case 'podoboo_bridge':
        // W9/W10: Classic Mario jumping Lava Podoboos arcing up out of lava gaps!
        _fillGround(grid, curC, curC + 3, curY);
        _set(grid, curC + 6, curY, 'X');
        _set(grid, curC + 7, curY, 'X');
        _set(grid, curC + 10, curY, 'X');
        _set(grid, curC + 11, curY, 'X');
        final phP = rng.next() * 1.0;
        hazards.add(BiomeHazardSpec('podoboo', curC + 4, kLevelRows - 1, h: 6.2 + rng.next() * 0.8, param: max(1.9, 2.4 - diff * 0.3), phase: phP));
        hazards.add(BiomeHazardSpec('podoboo', curC + 8, kLevelRows - 1, h: 6.6 + rng.next() * 0.8, param: max(2.0, 2.6 - diff * 0.3), phase: phP + 1.15));
        _coinArc(coins, curC + 4, curC + 11, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 8, curY - 5));
        _fillGround(grid, curC + 13, curC + 16, curY);
        curC += 17;
        break;

      case 'astral_laser_hall':
        // W10 Astral Summit: Pulsing golden-violet cosmic beams + updraft bypass!
        _fillGround(grid, curC, curC + 16, curY);
        final phA = rng.next() * 1.2;
        final upA = max(3, curY - 6);
        hazards.add(BiomeHazardSpec('astral_laser', curC + 5, 1, h: curY - 1.0, param: max(2.2, 2.8 - diff * 0.4), phase: phA));
        hazards.add(BiomeHazardSpec('astral_laser', curC + 11, 1, h: curY - 1.0, param: max(2.2, 2.8 - diff * 0.4), phase: phA + 1.4));
        hazards.add(BiomeHazardSpec('updraft', curC + 8, upA, w: 2, h: (curY - upA).toDouble(), param: 1.0));
        _coinLine(coins, curC + 6, curC + 10, curY - 5);
        starCands.add(GridPoint(curC + 8, curY - 6));
        chestCands.add(ChestSpawn('gold', curC + 15, curY - 1));
        enemies.add(EnemySpawn('bat', curC + 8, max(4, curY - 4), curC + 3, curC + 14));
        curC += 17;
        break;

      default: // spikes
        _fillGround(grid, curC, curC + 10, curY);
        _set(grid, curC + 3, curY - 1, '^');
        _set(grid, curC + 7, curY - 1, '^');
        if (diff > 0.6) _set(grid, curC + 8, curY - 1, '^');
        _set(grid, curC + 3, curY - 3, 'Q');
        _set(grid, curC + 7, curY - 3, 'B');
        _coinArc(coins, curC + 2, curC + 4, curY - 4, curY - 2);
        _coinArc(coins, curC + 6, curC + 8, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 7, curY - 5));
        curC += 11;
    }

    if (i < chunkList.length - 1 && rng.next() > 0.66) {
      final gap = rng.range(2, min(3, maxGap));
      _coinArc(coins, curC, curC + gap - 1, curY - 3, curY - 1);
      curC += gap;
    }
  }

  // Ensure 3 Sun Stars per stage
  if (starCands.length >= 3) {
    stars.add(starCands.first);
    stars.add(starCands[starCands.length ~/ 2]);
    stars.add(starCands.last);
  } else {
    while (stars.length < 3) {
      stars.add(GridPoint(max(8, curC * (stars.length + 1) ~/ 4), curY - 4));
    }
  }

  // Ensure at least 1 Wooden + 1 Silver/Gold Chest (up to 4 chests on long late levels!)
  if (chestCands.isNotEmpty) {
    chests.addAll(chestCands.take(4));
  }
  if (!chests.any((c) => c.tier == 'wood')) {
    chests.add(ChestSpawn('wood', min(curC - 2, 12), curY - 1));
  }
  if (!chests.any((c) => c.tier == 'gold' || c.tier == 'silver')) {
    chests.add(ChestSpawn('silver', max(10, curC - 5), curY - 1));
  }

  // BEAT 4: Iconic Mario Ascending Victory Staircase into the Solar Goal Portal!
  final goalStart = curC;
  _fillGround(grid, goalStart, goalStart + 11, curY);
  props.add(PropSpawn(goalStart + 10, curY - 1, 1.15, 0));
  for (int step = 0; step < 4; step++) {
    for (int h = 0; h <= step; h++) {
      _set(grid, goalStart + 1 + step, curY - 1 - h, 'B');
    }
  }
  _coinArc(coins, goalStart + 1, goalStart + 6, curY - 6, curY - 2);
  final finalCols = goalStart + 12;
  final trimmed = grid.map((r) => r.sublist(0, finalCols)).toList();

  // Add cave / castle ceiling stone roof along W3 Crystal Grotto & W9 Magma Forge!
  if (hasCaveRoof) {
    for (int c = 0; c < finalCols; c++) {
      _set(trimmed, c, 0, 'O');
      if (worldIdx == 2 && (c % 6 == 0 || c % 9 == 0)) _set(trimmed, c, 1, 'D');
    }
  }

  GridPoint sanitize(GridPoint pt) {
    final c = pt.c.clamp(1, finalCols - 2);
    int r = pt.r.clamp(hasCaveRoof ? 2 : 1, kLevelRows - 2);
    while (r > (hasCaveRoof ? 2 : 1) && kSolidTiles.contains(trimmed[r][c])) {
      r--;
    }
    return GridPoint(c, r);
  }

  final cleanChests = chests.map((ch) {
    int c = ch.c.clamp(2, finalCols - 3);
    int r = ch.r.clamp(hasCaveRoof ? 2 : 1, kLevelRows - 2);
    while (r > (hasCaveRoof ? 2 : 1) && kSolidTiles.contains(trimmed[r][c])) {
      r--;
    }
    int drop = r;
    while (drop + 1 < kLevelRows && !kSolidTiles.contains(trimmed[drop + 1][c])) {
      drop++;
    }
    if (drop + 1 < kLevelRows && kSolidTiles.contains(trimmed[drop + 1][c])) {
      return ChestSpawn(ch.tier, c, drop);
    }
    for (int d = 1; d < 12; d++) {
      for (final nc in [c - d, c + d]) {
        if (nc < 2 || nc >= finalCols - 2) continue;
        for (int nr = (hasCaveRoof ? 2 : 1); nr < kLevelRows - 1; nr++) {
          if (!kSolidTiles.contains(trimmed[nr][nc]) && kSolidTiles.contains(trimmed[nr + 1][nc])) {
            return ChestSpawn(ch.tier, nc, nr);
          }
        }
      }
    }
    return ChestSpawn(ch.tier, c, r);
  }).toList();

  double spawnR = 9.0;
  for (int r = (hasCaveRoof ? 2 : 0); r < kLevelRows; r++) {
    if (kSolidTiles.contains(trimmed[r][2])) {
      spawnR = max(hasCaveRoof ? 2.5 : 1.0, r - 1.5);
      break;
    }
  }

  return LevelData(
    levelNum: levelNum, worldIdx: worldIdx, stageInWorld: stageInWorld,
    title: title, isBoss: false, hasCaveRoof: hasCaveRoof, hasLavaPits: hasLavaPits,
    cols: finalCols, grid: trimmed,
    spawnC: 2.5, spawnR: spawnR, goalC: goalStart + 7.5, goalR: curY - 1.0,
    checkpoint: checkpoint,
    extraCheckpoints: extraCheckpoints,
    coins: coins.map(sanitize).toList(),
    stars: stars.map(sanitize).toList(),
    chests: cleanChests,
    props: props.where((p) => p.c >= 0 && p.c < finalCols).toList(),
    enemies: enemies,
    movingPlatforms: moving,
    firebars: firebars,
    hazards: hazards,
    boss: null,
    parTime: 40 + finalCols * 0.55,
    timeLimit: max(68, 52 + finalCols * 0.90 - diff * 16),
    difficultyFactor: diff,
  );
}
