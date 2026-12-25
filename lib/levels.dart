import 'dart:math';

const int kLevelRows = 15;
const double kTile = 54.0;

const Set<String> kSolidTiles = {
  'G', 'D', 'B', 'Q', 'P', 'C', 'X', 'F', 'T', 'H', 'O'
};

const List<String> kLevelNames = [
  'First Breeze', 'Sunny Slope', 'Clover Hop', 'Green Pipes', 'Berry Arch',
  'Windmill Steps', 'Meadow Dash', 'Twin Bridges', 'Skyward Vine', 'Grove Titan',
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
  final int cols;
  final List<List<String>> grid;
  final double spawnC;
  final double spawnR;
  final double goalC;
  final double goalR;
  final GridPoint? checkpoint;
  final List<GridPoint> coins;
  final List<GridPoint> stars;
  final List<EnemySpawn> enemies;
  final List<MovingPlatSpec> movingPlatforms;
  final BossSpec? boss;
  final double parTime;

  LevelData({
    required this.levelNum,
    required this.worldIdx,
    required this.stageInWorld,
    required this.title,
    required this.isBoss,
    required this.cols,
    required this.grid,
    required this.spawnC,
    required this.spawnR,
    required this.goalC,
    required this.goalR,
    required this.checkpoint,
    required this.coins,
    required this.stars,
    required this.enemies,
    required this.movingPlatforms,
    required this.boss,
    required this.parTime,
  });
}

class _Rng {
  int _s;
  _Rng(int seed) : _s = seed & 0x7FFFFFFF;
  double next() {
    _s = (_s * 1103515245 + 12345) & 0x7FFFFFFF;
    return _s / 0x7FFFFFFF;
  }

  int range(int lo, int hi) => lo + (next() * (hi - lo + 1)).floor().clamp(0, hi - lo);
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
  if (r >= 0 && r < kLevelRows && c >= 0 && c < g[0].length) g[r][c] = ch;
}

void _coinArc(List<GridPoint> coins, int c0, int c1, int peakR, int baseR) {
  final span = max(1, c1 - c0);
  for (int c = c0; c <= c1; c++) {
    final t = (c - c0) / span;
    final r = (baseR - sin(t * pi) * (baseR - peakR)).round();
    coins.add(GridPoint(c, r));
  }
}

void _coinLine(List<GridPoint> coins, int c0, int c1, int r) {
  for (int c = c0; c <= c1; c++) {
    coins.add(GridPoint(c, r));
  }
}

LevelData buildLevel(int levelNum) {
  final idx = levelNum.clamp(1, 100) - 1;
  final worldIdx = idx ~/ 10;
  final stageInWorld = (idx % 10) + 1;
  final isBoss = stageInWorld == 10;
  final diff = idx / 99.0;
  final rng = _Rng(levelNum * 7919 + worldIdx * 9753 + 1337);
  final title = kLevelNames[idx];

  final coins = <GridPoint>[];
  final stars = <GridPoint>[];
  final enemies = <EnemySpawn>[];
  final moving = <MovingPlatSpec>[];

  // --- 10 UNIQUE BOSS ARENAS (Levels 10, 20, ..., 100) ---
  if (isBoss) {
    final cols = 38 + (worldIdx % 3) * 2;
    final grid = List.generate(kLevelRows, (_) => List.filled(cols, '.'));
    const floor = 12;
    _fillGround(grid, 0, cols - 1, floor, 'O', 'D');
    for (int r = 0; r < floor; r++) {
      _set(grid, 0, r, 'O');
      _set(grid, cols - 1, r, 'O');
    }
    final mid = cols ~/ 2;
    final sideH = 3 + (worldIdx % 2);
    final midH = 4 + (worldIdx % 3 == 0 ? 1 : 0);
    final leftX = 5 + (worldIdx % 2);
    final rightX = cols - 10 - (worldIdx % 2);

    for (int c = leftX; c <= leftX + 3; c++) _set(grid, c, floor - sideH, 'F');
    for (int c = mid - 2; c <= mid + 2; c++) _set(grid, c, floor - midH, 'F');
    for (int c = rightX; c <= rightX + 3; c++) _set(grid, c, floor - sideH, 'F');

    _set(grid, 3, floor - 1, 'S');
    _set(grid, cols - 6, floor - 1, 'S');
    if (worldIdx >= 2) {
      _set(grid, mid, floor - 1, 'S');
    }
    if (worldIdx.isOdd) {
      _set(grid, leftX + 1, floor - 1, 'C');
      _set(grid, rightX + 2, floor - 1, 'C');
    }
    if (worldIdx >= 4) {
      _set(grid, mid - 5 - (worldIdx % 2), floor - 2, 'B');
      _set(grid, mid + 5 + (worldIdx % 2), floor - 2, 'B');
    }
    if (worldIdx >= 6) {
      _set(grid, 10 + (worldIdx % 3), floor - 1, '^');
      _set(grid, cols - 12 - (worldIdx % 3), floor - 1, '^');
    }

    _set(grid, leftX + 1, floor - sideH - 3, 'Q');
    _set(grid, mid, floor - midH - 3, 'Q');
    _set(grid, rightX + 1, floor - sideH - 3, 'Q');

    stars.addAll([
      GridPoint(leftX + 1, floor - sideH - 1),
      GridPoint(mid, floor - midH - 1),
      GridPoint(rightX + 1, floor - sideH - 1),
    ]);
    _coinLine(coins, 9, 13, floor - 2);
    _coinLine(coins, cols - 14, cols - 10, floor - 2);

    final hp = 3 + (worldIdx * 0.6).floor();
    return LevelData(
      levelNum: levelNum, worldIdx: worldIdx, stageInWorld: stageInWorld,
      title: title, isBoss: true, cols: cols, grid: grid,
      spawnC: 3.5, spawnR: floor - 2.0, goalC: cols - 4.5, goalR: floor - 1.0,
      checkpoint: null, coins: coins, stars: stars, enemies: enemies,
      movingPlatforms: moving,
      boss: BossSpec(mid + 6, floor - 2, hp, 125 + worldIdx * 11, 2, cols - 3, max(1.8, 3.1 - worldIdx * 0.12)),
      parTime: 45 + worldIdx * 5,
    );
  }

  // --- 90 UNIQUE ADVENTURE STAGES ---
  final chunkCount = 7 + (worldIdx * 0.35).floor() + (stageInWorld >= 6 ? 1 : 0);
  final maxGap = worldIdx < 3 ? 3 : 4;
  final pool = <String>['meadow', 'pipes', 'stairs', 'crates', 'spring', 'dual', 'pyramid'];
  if (worldIdx >= 1 || stageInWorld >= 3) pool.add('spikes');
  if (worldIdx >= 1 || stageInWorld >= 4) pool.add('crumble');
  if (worldIdx >= 2 || stageInWorld >= 5) pool.add('lift');

  final maxCols = 24 + chunkCount * 16 + 18;
  final grid = List.generate(kLevelRows, (_) => List.filled(maxCols, '.'));
  int curC = 0;
  int curY = rng.next() > 0.5 ? 11 : 12;
  GridPoint? checkpoint;
  final starCands = <GridPoint>[];

  // Safe welcoming opening runway
  _fillGround(grid, 0, 6, curY);
  _coinLine(coins, 3, 5, curY - 2);
  curC = 7;

  String prevType = '';
  for (int i = 0; i < chunkCount; i++) {
    String type;
    if (i == 0) {
      type = rng.next() > 0.5 ? 'meadow' : 'pipes';
    } else if (i == chunkCount ~/ 2) {
      type = 'checkpoint';
    } else {
      type = pool[rng.range(0, pool.length - 1)];
      if (type == prevType) type = pool[(pool.indexOf(type) + 1) % pool.length];
    }
    prevType = type;

    if (type == 'checkpoint') {
      _fillGround(grid, curC, curC + 7, curY);
      checkpoint = GridPoint(curC + 3, curY - 1);
      _set(grid, curC + 5, curY - 3, 'Q');
      _coinLine(coins, curC + 1, curC + 2, curY - 2);
      curC += 8;
      continue;
    }

    switch (type) {
      case 'meadow':
        final len = rng.range(9, 12);
        final ny = curY == 12 ? (rng.next() > 0.45 ? 11 : 12) : (rng.next() > 0.5 ? 12 : 11);
        _fillGround(grid, curC, curC + len - 1, ny);
        final mid = curC + len ~/ 2;
        _set(grid, mid - 2, ny - 3, 'B');
        _set(grid, mid - 1, ny - 3, 'Q');
        _set(grid, mid, ny - 3, 'B');
        _set(grid, mid + 1, ny - 3, 'Q');
        _set(grid, mid + 2, ny - 3, 'B');
        _coinArc(coins, mid - 2, mid + 2, ny - 6, ny - 5);
        starCands.add(GridPoint(mid, ny - 6));
        enemies.add(EnemySpawn(worldIdx >= 1 && rng.next() > 0.55 ? 'beetle' : 'puff', curC + len - 3, ny - 1, curC + 1, curC + len - 2));
        curY = ny;
        curC += len;
        break;
      case 'pipes':
        final len = rng.range(10, 12);
        _fillGround(grid, curC, curC + len - 1, curY);
        final p1 = curC + 2;
        final p2 = curC + len - 4;
        _set(grid, p1, curY - 1, 'H'); _set(grid, p1, curY - 2, 'T');
        final h2 = rng.next() > 0.4 ? 3 : 2;
        for (int h = 1; h < h2; h++) _set(grid, p2, curY - h, 'H');
        _set(grid, p2, curY - h2, 'T');
        _coinArc(coins, p1 + 1, p2 - 1, curY - 4, curY - 2);
        if (p2 - p1 >= 4) {
          enemies.add(EnemySpawn('puff', (p1 + p2) ~/ 2, curY - 1, p1 + 1, p2 - 1));
        }
        starCands.add(GridPoint(p2, curY - h2 - 2));
        curC += len;
        break;
      case 'stairs':
        _fillGround(grid, curC, curC + 9, curY);
        _set(grid, curC + 2, curY - 1, 'B');
        _set(grid, curC + 3, curY - 1, 'B'); _set(grid, curC + 3, curY - 2, 'B');
        _set(grid, curC + 4, curY - 1, 'B'); _set(grid, curC + 4, curY - 2, 'B'); _set(grid, curC + 4, curY - 3, 'B');
        _set(grid, curC + 6, curY - 2, 'Q'); _set(grid, curC + 7, curY - 2, 'B'); _set(grid, curC + 8, curY - 1, 'B');
        _coinArc(coins, curC + 2, curC + 7, curY - 5, curY - 3);
        starCands.add(GridPoint(curC + 4, curY - 5));
        if (diff > 0.2) enemies.add(EnemySpawn('bat', curC + 6, curY - 5, curC + 2, curC + 9));
        curC += 10;
        break;
      case 'crates':
        _fillGround(grid, curC, curC + 9, curY);
        for (int c = curC + 3; c <= curC + 6; c++) _set(grid, c, curY - 1, 'C');
        _set(grid, curC + 4, curY - 2, 'C'); _set(grid, curC + 5, curY - 2, 'C');
        _set(grid, curC + 4, curY - 4, 'Q'); _set(grid, curC + 5, curY - 4, 'Q');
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
        for (int c = curC + 4; c <= curC + 5 + gap; c++) _set(grid, c, skyY, 'F');
        _coinArc(coins, curC + 3, curC + 4 + gap, skyY - 3, skyY - 1);
        starCands.add(GridPoint(curC + 5, skyY - 2));
        _fillGround(grid, curC + 3 + gap, curC + 7 + gap, curY);
        _set(grid, curC + 5 + gap, curY - 3, 'Q');
        curC += 8 + gap;
        break;
      case 'crumble':
        final gl = rng.range(5, 6);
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
        moving.add(MovingPlatSpec(curC + 3, curY - 1, 3.0, false, max(1.0, (gap - 2.6) / 2), 1.5 + diff));
        _coinArc(coins, curC + 3, curC + 2 + gap, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 2 + gap ~/ 2, curY - 4));
        _fillGround(grid, curC + 3 + gap, curC + 6 + gap, curY);
        curC += gap + 7;
        break;
      case 'dual':
        _fillGround(grid, curC, curC + 11, curY);
        _set(grid, curC + 1, curY - 2, 'B');
        for (int c = curC + 3; c <= curC + 9; c++) _set(grid, c, curY - 4, 'F');
        _coinLine(coins, curC + 4, curC + 8, curY - 6);
        starCands.add(GridPoint(curC + 6, curY - 7));
        _set(grid, curC + 6, curY - 2, 'Q');
        enemies.add(EnemySpawn(rng.next() > 0.4 ? 'beetle' : 'puff', curC + 5, curY - 1, curC + 2, curC + 10));
        curC += 12;
        break;
      case 'spikes':
        _fillGround(grid, curC, curC + 10, curY);
        _set(grid, curC + 3, curY - 1, '^');
        _set(grid, curC + 7, curY - 1, '^');
        _set(grid, curC + 3, curY - 3, 'Q');
        _set(grid, curC + 7, curY - 3, 'B');
        _coinArc(coins, curC + 2, curC + 4, curY - 4, curY - 2);
        _coinArc(coins, curC + 6, curC + 8, curY - 4, curY - 2);
        starCands.add(GridPoint(curC + 7, curY - 5));
        curC += 11;
        break;
      default: // pyramid
        final gap = i > 0 ? rng.range(2, min(3, maxGap)) : 2;
        _fillGround(grid, curC, curC + 2, curY);
        final uy = max(10, curY - 1);
        _fillGround(grid, curC + 3 + gap, curC + 5 + gap, uy);
        _set(grid, curC + 4 + gap, uy - 3, 'Q');
        _fillGround(grid, curC + 6 + gap, curC + 10 + gap, curY);
        enemies.add(EnemySpawn('bat', curC + 4 + gap, uy - 4, curC + 1, curC + 9 + gap));
        _coinArc(coins, curC + 2, curC + 4 + gap, uy - 3, curY - 2);
        starCands.add(GridPoint(curC + 4 + gap, uy - 5));
        curC += 11 + gap;
    }

    if (i < chunkCount - 1 && rng.next() > 0.65) {
      final gap = rng.range(2, min(3, maxGap));
      _coinArc(coins, curC, curC + gap - 1, curY - 3, curY - 1);
      curC += gap;
    }
  }

  if (starCands.length >= 3) {
    stars.add(starCands.first);
    stars.add(starCands[starCands.length ~/ 2]);
    stars.add(starCands.last);
  } else {
    while (stars.length < 3) {
      stars.add(GridPoint(max(8, curC * (stars.length + 1) ~/ 4), curY - 4));
    }
  }

  // Goal runway & Solar Portal
  final goalStart = curC;
  _fillGround(grid, goalStart, goalStart + 9, curY);
  _set(grid, goalStart + 1, curY - 1, 'B');
  _set(grid, goalStart + 2, curY - 1, 'B'); _set(grid, goalStart + 2, curY - 2, 'B');
  _coinLine(coins, goalStart + 3, goalStart + 5, curY - 2);
  final finalCols = goalStart + 10;
  final trimmed = grid.map((r) => r.sublist(0, finalCols)).toList();

  GridPoint sanitize(GridPoint pt) {
    final c = pt.c.clamp(1, finalCols - 2);
    int r = pt.r.clamp(1, kLevelRows - 2);
    while (r > 1 && kSolidTiles.contains(trimmed[r][c])) {
      r--;
    }
    return GridPoint(c, r);
  }

  double spawnR = 9.0;
  for (int r = 0; r < kLevelRows; r++) {
    if (kSolidTiles.contains(trimmed[r][2])) {
      spawnR = max(1.0, r - 1.5);
      break;
    }
  }

  return LevelData(
    levelNum: levelNum, worldIdx: worldIdx, stageInWorld: stageInWorld,
    title: title, isBoss: false, cols: finalCols, grid: trimmed,
    spawnC: 2.5, spawnR: spawnR, goalC: goalStart + 6.5, goalR: curY - 1.0,
    checkpoint: checkpoint,
    coins: coins.map(sanitize).toList(),
    stars: stars.map(sanitize).toList(),
    enemies: enemies,
    movingPlatforms: moving,
    boss: null,
    parTime: 28 + finalCols * 0.42,
  );
}
