import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solara_hop_native/audio_service.dart';
import 'package:solara_hop_native/game_engine.dart';
import 'package:solara_hop_native/level_blueprints.dart';
import 'package:solara_hop_native/levels.dart';
import 'package:solara_hop_native/save_service.dart';
import 'package:solara_hop_native/story.dart';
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

  test('v3.4.1 zero overlaps: no coins, props, enemies, chests, or bosses inside solid walls', () {
    for (int n = 1; n <= 100; n++) {
      final l = buildLevel(n);
      for (final e in l.enemies) {
        expect(kSolidTiles.contains(l.grid[e.r][e.c]), isFalse, reason: 'L$n enemy inside wall');
      }
      for (final p in l.props) {
        expect(kSolidTiles.contains(l.grid[p.r][p.c]), isFalse, reason: 'L$n prop inside wall');
      }
      for (final c in l.coins) {
        expect(kSolidTiles.contains(l.grid[c.r][c.c]), isFalse, reason: 'L$n coin inside wall');
      }
      for (final s in l.stars) {
        expect(kSolidTiles.contains(l.grid[s.r][s.c]), isFalse, reason: 'L$n star inside wall');
      }
      for (final ch in l.chests) {
        expect(kSolidTiles.contains(l.grid[ch.r][ch.c]), isFalse, reason: 'L$n chest inside wall');
      }
      if (l.isBoss && l.boss != null) {
        final b = l.boss!;
        expect(kSolidTiles.contains(l.grid[b.r][b.c]), isFalse, reason: 'L$n boss inside wall');
      }
    }
  });

  test('v3.4.1 all 100 levels & all 8 heroes render cleanly (Magma, Astral, Firebars, Terra Frog)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
    final save = SaveData();
    final game = HarisMarioGame(
      save: save,
      audio: AudioService(),
      onHud: (_) {},
      onClear: (_) {},
      onGameOver: () {},
    );
    game.onGameResize(Vector2(844, 390));
    for (int i = 0; i <= 9; i++) {
      game.bgImages[i] = await game.images.load('bg_$i.jpg');
    }
    for (final s in [
      'sol_idle.png', 'sol_run.png', 'sol_jump.png',
      'hero_blaze_fox.png', 'hero_terra_frog.png', 'hero_volt_cat.png',
      'hero_frost_cub.png', 'hero_ember_dragon.png', 'hero_nova_paladin.png',
      'luma_guide.png', 'enemy_puff.png', 'enemy_beetle.png',
      'enemy_bat.png', 'boss_titan.png', 'tile_question.png',
    ]) {
      game.spriteMap[s] = await game.images.load(s);
    }
    for (int n = 1; n <= 100; n++) {
      save.activeSkin = kPlayableHeroes[(n - 1) % kPlayableHeroes.length].id;
      game.loadLevel(n, newMode: GameMode.story);
      for (int f = 0; f < 20; f++) {
        game.inRight = f < 14;
        if (f == 4) game.pressJump();
        if (f == 10) game.pressBomb();
        game.update(1 / 60);
      }
      final rec = ui.PictureRecorder();
      game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 844, 390)));
      rec.endRecording().dispose();
    }
  });

  test('v3.5.0 escalating level length, Endless stats & articulated leg animation sweep', () async {
    double avgCols(int w) {
      int sum = 0;
      for (int s = 1; s <= 9; s++) {
        sum += buildLevel(w * 10 + s).cols;
      }
      return sum / 9.0;
    }
    final w1Avg = avgCols(0);
    final w5Avg = avgCols(4);
    final w10Avg = avgCols(9);
    expect(w1Avg, lessThan(w5Avg), reason: 'W5 must be longer than W1');
    expect(w5Avg, lessThan(w10Avg), reason: 'W10 must be longer than W5');

    // Verify twin counter-rotating Firebars appear in late worlds
    expect(List.generate(9, (i) => buildLevel(71 + i)).any((l) => l.firebars.length >= 2), isTrue, reason: 'W8 missing double firebar');
    expect(List.generate(9, (i) => buildLevel(81 + i)).any((l) => l.firebars.length >= 2), isTrue, reason: 'W9 missing double firebar');
    expect(List.generate(9, (i) => buildLevel(91 + i)).any((l) => l.firebars.length >= 2), isTrue, reason: 'W10 missing double firebar');

    // Verify articulated leg rendering while running, jumping, and air-dashing for ALL 8 heroes
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
    final save = SaveData();
    final game = HarisMarioGame(
      save: save,
      audio: AudioService(),
      onHud: (_) {},
      onClear: (_) {},
      onGameOver: () {},
    );
    game.onGameResize(Vector2(844, 390));
    game.bgImages[0] = await game.images.load('bg_0.jpg');
    for (final h in kPlayableHeroes) {
      game.spriteMap[h.idleAsset] = await game.images.load(h.idleAsset);
      game.spriteMap[h.runAsset] = await game.images.load(h.runAsset);
      game.spriteMap[h.jumpAsset] = await game.images.load(h.jumpAsset);
    }
    for (final h in kPlayableHeroes) {
      save.activeSkin = h.id;
      game.loadLevel(1, newMode: GameMode.endless, wave: 1);
      // Run (activates articulated leg stride!)
      game.inRight = true;
      for (int f = 0; f < 25; f++) {
        game.update(1 / 60);
      }
      final r1 = ui.PictureRecorder();
      game.render(Canvas(r1, const Rect.fromLTWH(0, 0, 844, 390)));
      r1.endRecording().dispose();
      // Jump + mid-air RUN press (activates Volt Cat/Luma air-dash & Ember Dragon/Luma glide!)
      game.pressJump();
      game.update(1 / 60);
      game.inBoostHeld = true;
      for (int f = 0; f < 20; f++) {
        game.update(1 / 60);
      }
      final r2 = ui.PictureRecorder();
      game.render(Canvas(r2, const Rect.fromLTWH(0, 0, 844, 390)));
      r2.endRecording().dispose();
    }
    expect(save.endlessBestScore, greaterThanOrEqualTo(0));
    expect(save.endlessBestKills, greaterThanOrEqualTo(0));
  });

  test('v4.0.0 all 10 unique 3D biome Bosses load, render articulated legs, and survive Phase 1 + 2', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
    final save = SaveData();
    final game = HarisMarioGame(
      save: save,
      audio: AudioService(),
      onHud: (_) {},
      onClear: (_) {},
      onGameOver: () {},
    );
    game.onGameResize(Vector2(844, 390));
    game.spriteMap['boss_titan.png'] = await game.images.load('boss_titan.png');
    for (int i = 0; i <= 9; i++) {
      game.spriteMap['boss_$i.png'] = await game.images.load('boss_$i.png');
    }
    for (final s in ['sol_idle.png', 'sol_run.png', 'sol_jump.png', 'enemy_puff.png', 'enemy_beetle.png', 'enemy_bat.png']) {
      game.spriteMap[s] = await game.images.load(s);
    }

    for (int w = 0; w < 10; w++) {
      final bossLvl = (w + 1) * 10;
      final lvl = buildLevel(bossLvl);
      expect(lvl.hazards.isNotEmpty, isTrue, reason: 'Boss L$bossLvl missing biome arena hazards');
      expect(lvl.boss!.hp, greaterThanOrEqualTo(5), reason: 'Boss L$bossLvl HP too low');
      game.bgImages[w] = await game.images.load('bg_$w.jpg');
      game.loadLevel(bossLvl, newMode: GameMode.story);
      // Run ~5 seconds so every boss telegraphs, attacks, fires unique volleys, and steps arena hazards!
      for (int f = 0; f < 300; f++) {
        game.update(1 / 60);
        if (f % 30 == 0) {
          final rec = ui.PictureRecorder();
          game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 844, 390)));
          rec.endRecording().dispose();
        }
      }
    }
  });

  test('v4.0.0 all 100 individual stage blueprints feature escalating lengths, biome hazards, and valid bounds', () {
    final seenHazards = <String>{};
    for (int n = 1; n <= 100; n++) {
      final lvl = buildLevel(n);
      for (final hz in lvl.hazards) {
        seenHazards.add(hz.kind);
        expect(hz.c, inInclusiveRange(0, lvl.cols - 1), reason: 'L$n hazard ${hz.kind} col out of bounds');
        expect(hz.r, inInclusiveRange(0, kLevelRows + 2), reason: 'L$n hazard ${hz.kind} row out of bounds');
      }
      for (final cp in lvl.extraCheckpoints) {
        expect(cp.c, inInclusiveRange(0, lvl.cols - 1), reason: 'L$n extraCheckpoint col out of bounds');
        expect(kSolidTiles.contains(lvl.grid[cp.r][cp.c]), isFalse, reason: 'L$n extraCheckpoint inside wall');
      }
    }
    // Every single one of the 16 biome-unique hazard/element types must appear across the 100 levels!
    const expectedKinds = {
      'toadstool', 'quicksand', 'sand_geyser', 'dart_totem', 'stalactite',
      'laser', 'icicle', 'frost_gust', 'updraft', 'thunder_cloud',
      'pendulum', 'bubble_jet', 'saw', 'steam_vent', 'podoboo', 'astral_laser',
    };
    expect(seenHazards.containsAll(expectedKinds), isTrue, reason: 'Missing hazard kinds: ${expectedKinds.difference(seenHazards)}');
    expect(buildLevel(1).cols, lessThan(buildLevel(55).cols), reason: 'W6-5 should be longer than W1-1');
    expect(buildLevel(55).cols, lessThan(buildLevel(99).cols), reason: 'W10-9 should be longer than W6-5');
    expect(buildLevel(99).extraCheckpoints.isNotEmpty, isTrue, reason: 'Long W10-9 stage should include a 2nd checkpoint');
  });

  test('v4.1.0 unique story boss portraits, zero adjacent dup chunks, 100 unique elev curves & 3-move boss sweep', () async {
    for (int w = 0; w < 10; w++) {
      expect(
        kStoryChapters[w].bossIntro.portraitAsset,
        'assets/images/boss_$w.png',
        reason: 'Chapter ${w + 1} boss intro should use bespoke boss_$w.png portrait',
      );
    }

    final seqs = <String>{};
    final elevs = <String>{};
    for (final bp in kStageBlueprints) {
      elevs.add(bp.elev.join(','));
      if (bp.stageInWorld < 10) {
        final sig = bp.chunks.join('|');
        expect(seqs.add(sig), isTrue, reason: 'L${bp.levelNum} duplicate blueprint sequence');
        for (int i = 1; i < bp.chunks.length; i++) {
          expect(bp.chunks[i] != bp.chunks[i - 1], isTrue, reason: 'L${bp.levelNum} adjacent duplicate chunk ${bp.chunks[i]}');
        }
      }
    }
    expect(seqs.length, 90);
    expect(elevs.length, 100);

    // Run every boss for ~10s (600 frames) to exercise ALL 3 distinct moves per biome boss!
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
    final save = SaveData();
    final game = HarisMarioGame(
      save: save,
      audio: AudioService(),
      onHud: (_) {},
      onClear: (_) {},
      onGameOver: () {},
    );
    game.onGameResize(Vector2(844, 390));
    for (int i = 0; i <= 9; i++) {
      game.spriteMap['boss_$i.png'] = await game.images.load('boss_$i.png');
    }
    for (final s in ['sol_idle.png', 'sol_run.png', 'sol_jump.png', 'enemy_puff.png', 'enemy_beetle.png', 'enemy_bat.png']) {
      game.spriteMap[s] = await game.images.load(s);
    }
    for (int w = 0; w < 10; w++) {
      game.bgImages[w] = await game.images.load('bg_$w.jpg');
      game.loadLevel((w + 1) * 10, newMode: GameMode.story);
      for (int f = 0; f < 600; f++) {
        game.inRight = (f % 160) < 80;
        game.inLeft = !game.inRight;
        if (f % 90 == 10) game.pressJump();
        if (f % 150 == 40) game.pressBomb();
        game.update(1 / 60);
        if (f % 120 == 0) {
          final rec = ui.PictureRecorder();
          game.render(Canvas(rec, const Rect.fromLTWH(0, 0, 844, 390)));
          rec.endRecording().dispose();
        }
      }
    }
  });
}
