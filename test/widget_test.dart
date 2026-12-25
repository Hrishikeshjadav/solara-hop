import 'package:flutter_test/flutter_test.dart';
import 'package:solara_hop_native/levels.dart';

void main() {
  test('All 100 story levels are unique, solvable, and include 10 boss arenas', () {
    final signatures = <String>{};
    int bosses = 0;

    for (int n = 1; n <= 100; n++) {
      final lvl = buildLevel(n);
      expect(lvl.grid.length, kLevelRows, reason: 'L$n row count');
      expect(lvl.stars.length, 3, reason: 'L$n stars');
      if (lvl.isBoss) {
        bosses++;
        expect(lvl.boss, isNotNull, reason: 'L$n boss missing');
      }

      final sig = '${lvl.grid.map((r) => r.join()).join('|')}:${lvl.enemies.length}:${lvl.coins.length}';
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
}
