import 'package:flutter_test/flutter_test.dart';
import 'package:solara_hop_native/levels.dart';
import 'package:solara_hop_native/themes.dart';

void main() {
  test('All 100 story levels are unique, solvable, chest-stocked, and include 10 boss arenas', () {
    final signatures = <String>{};
    int bosses = 0;

    for (int n = 1; n <= 100; n++) {
      final lvl = buildLevel(n);
      expect(lvl.grid.length, kLevelRows, reason: 'L$n row count');
      expect(lvl.stars.length, 3, reason: 'L$n stars');
      expect(lvl.chests.length, greaterThanOrEqualTo(2), reason: 'L$n should have at least 2 chests');
      expect(lvl.chests.any((c) => c.tier == 'wood'), isTrue, reason: 'L$n missing wood chest');
      expect(
        lvl.chests.any((c) => c.tier == 'silver' || c.tier == 'gold'),
        isTrue,
        reason: 'L$n missing silver/gold Accelerator chest',
      );
      expect(lvl.timeLimit, greaterThan(lvl.parTime), reason: 'L$n timeLimit must exceed parTime');

      if (lvl.isBoss) {
        bosses++;
        expect(lvl.boss, isNotNull, reason: 'L$n boss missing');
      }

      final sig = '${lvl.grid.map((r) => r.join()).join('|')}:${lvl.enemies.length}:${lvl.coins.length}:${lvl.chests.length}';
      expect(signatures.add(sig), isTrue, reason: 'L$n duplicate layout');

      // Check spawn is open
      expect(kSolidTiles.contains(lvl.grid[lvl.spawnR.floor()][lvl.spawnC.floor()]), isFalse, reason: 'L$n blocked spawn');

      // Check no gap exceeds single-jump reach
      final hasFloor = List<bool>.filled(lvl.cols, false);
      for (int c = 0; c < lvl.cols; c++) {
        for (int r = 0; r < kLevelRows; r++) {
          if (kSolidTiles.contains(lvl.grid[r][c])) {
            hasFloor[c] = true;
            break;
          }
        }
      }
      for (final mp in lvl.movingPlatforms) {
        final s = (mp.c - mp.amp).floor().clamp(0, lvl.cols - 1);
        final e = (mp.c + mp.w + mp.amp).ceil().clamp(0, lvl.cols - 1);
        for (int c = s; c <= e; c++) {
          hasFloor[c] = true;
        }
      }
      int gap = 0;
      for (int c = 0; c < lvl.cols; c++) {
        if (!hasFloor[c]) {
          gap++;
        } else {
          if (gap > 0) {
            final springCol = c - gap - 1;
            final hasSpring = springCol >= 0 && lvl.grid.any((row) => row[springCol] == 'S');
            expect(gap <= (hasSpring ? 6 : 4), isTrue, reason: 'L$n gap $gap at col $c');
          }
          gap = 0;
        }
      }
      expect(hasFloor[lvl.goalC.floor()], isTrue, reason: 'L$n goal has ground');
    }

    expect(bosses, 10);
    expect(signatures.length, 100);
  });

  test('Difficulty escalates smoothly from Level 1 to Level 100', () {
    final l1 = buildLevel(1);
    final l50 = buildLevel(50);
    final l100 = buildLevel(100);
    expect(l1.difficultyFactor, lessThan(l50.difficultyFactor));
    expect(l50.difficultyFactor, lessThan(l100.difficultyFactor));
  });

  test('8 original 3D heroes (zero reused villains) and 10 unique biome villain crews exist', () {
    const enemyAssets = {'enemy_puff.png', 'enemy_beetle.png', 'enemy_bat.png', 'boss_titan.png'};
    expect(kPlayableHeroes.length, 8);
    expect(kPlayableHeroes.map((h) => h.id).toSet().length, 8);
    expect(kPlayableHeroes.map((h) => h.idleAsset).toSet().length, 8);
    expect(kPlayableHeroes.any((h) => enemyAssets.contains(h.idleAsset)), isFalse);
    expect(kPlayableHeroes.first.cost, 0);

    expect(kWorldThemes.length, 10);
    expect(kWorldThemes.map((t) => t.puffName).toSet().length, 10);
    expect(kWorldThemes.map((t) => t.beetleName).toSet().length, 10);
    expect(kWorldThemes.map((t) => t.batName).toSet().length, 10);
    expect(kWorldThemes.map((t) => t.propType).toSet().length, 10);
  });

  test('All 100 levels have grounded chests, valid bounds, and rich W9/W10 content', () {
    for (int n = 1; n <= 100; n++) {
      final l = buildLevel(n);
      expect(l.props.isNotEmpty, isTrue, reason: 'L$n props missing');
      expect(l.coins.isNotEmpty, isTrue, reason: 'L$n coins missing');
      if (n >= 81) {
        expect(l.enemies.length + (l.isBoss ? 1 : 0), greaterThanOrEqualTo(1), reason: 'W9/W10 L$n empty');
      }
      for (final ch in l.chests) {
        final onGround = ch.r + 1 < kLevelRows && kSolidTiles.contains(l.grid[ch.r + 1][ch.c]);
        expect(onGround, isTrue, reason: 'L$n floating ${ch.tier} chest at (${ch.c},${ch.r})');
      }
      for (final e in l.enemies) {
        expect(e.left, greaterThanOrEqualTo(0), reason: 'L$n enemy left');
        expect(e.right, lessThan(l.cols), reason: 'L$n enemy right');
        expect(e.r, inInclusiveRange(0, kLevelRows - 1), reason: 'L$n enemy row');
      }
    }
  });

  test('v3.4.0 biome architecture: cave roofs, lava pits, firebars & clear spawn', () {
    for (int n = 1; n <= 100; n++) {
      final l = buildLevel(n);
      final w = (n - 1) ~/ 10;
      if (w == 2 || w == 8) {
        expect(l.hasCaveRoof, isTrue, reason: 'L$n (W${w + 1}) should have cave/castle roof');
        expect(l.spawnR, greaterThanOrEqualTo(2.0), reason: 'L$n spawn must clear cave roof');
      } else {
        expect(l.hasCaveRoof, isFalse, reason: 'L$n (W${w + 1}) should be open sky');
      }
      if (w == 8) {
        expect(l.hasLavaPits, isTrue, reason: 'L$n (W9) should have lava pits');
      }
      for (final fb in l.firebars) {
        expect(fb.c, inInclusiveRange(0, l.cols - 1), reason: 'L$n firebar col');
        expect(fb.r, inInclusiveRange(0, kLevelRows - 1), reason: 'L$n firebar row');
        expect(fb.orbs, greaterThanOrEqualTo(2), reason: 'L$n firebar orbs');
      }
    }
    // Check W8, W9, W10 levels include firebar hazards across each world
    expect(List.generate(10, (i) => buildLevel(71 + i)).any((l) => l.firebars.isNotEmpty), isTrue, reason: 'W8 missing firebars');
    expect(List.generate(10, (i) => buildLevel(81 + i)).any((l) => l.firebars.isNotEmpty), isTrue, reason: 'W9 missing firebars');
    expect(List.generate(10, (i) => buildLevel(91 + i)).any((l) => l.firebars.isNotEmpty), isTrue, reason: 'W10 missing firebars');
    // Bosses in W8, W9, W10 must have boss arena firebars
    expect(buildLevel(80).firebars.isNotEmpty, isTrue, reason: 'W8 boss missing firebar');
    expect(buildLevel(90).firebars.isNotEmpty, isTrue, reason: 'W9 boss missing firebar');
    expect(buildLevel(100).firebars.isNotEmpty, isTrue, reason: 'W10 boss missing firebar');
  });
}
