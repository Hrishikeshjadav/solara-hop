import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_service.dart';
import 'game_engine.dart';
import 'levels.dart';
import 'save_service.dart';
import 'story.dart';
import 'themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final save = await SaveData.load();
  final audio = AudioService()
    ..sfxEnabled = save.sfx
    ..musicEnabled = save.music;
  await audio.init();
  runApp(SolaraApp(save: save, audio: audio));
}

class SolaraApp extends StatelessWidget {
  final SaveData save;
  final AudioService audio;
  const SolaraApp({super.key, required this.save, required this.audio});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solara Hop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: GameScreen(save: save, audio: audio),
    );
  }
}

enum _Screen { title, playing, paused, cleared, gameover, levels, skins }

class GameScreen extends StatefulWidget {
  final SaveData save;
  final AudioService audio;
  const GameScreen({super.key, required this.save, required this.audio});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final SolaraFlameGame _game;
  _Screen _screen = _Screen.title;
  int _selWorld = 0;

  HudSnapshot _hud = const HudSnapshot(
    levelNum: 1, worldIdx: 0, title: 'First Breeze', coins: 0, levelCoins: 0,
    lives: 5, score: 0, time: 0, stars: [false, false, false], combo: 0, comboRatio: 0, isBoss: false,
  );
  ClearResult? _clearRes;

  // Story dialogue queue
  List<StoryLine> _storyQueue = [];
  String _storyMeta = '';
  VoidCallback? _storyDone;

  @override
  void initState() {
    super.initState();
    _game = SolaraFlameGame(
      save: widget.save,
      audio: widget.audio,
      onHud: (snap) {
        if (mounted) setState(() => _hud = snap);
      },
      onClear: (res) {
        if (!mounted) return;
        _clearRes = res;
        final ch = kStoryChapters[res.level.worldIdx];
        if (res.level.isBoss) {
          _showStory(
            res.level.levelNum == 100 ? 'FINALE · THE SOLAR CROWN' : '${ch.chapterLabel} CLEAR · SHARD ${widget.save.shards.length}/10',
            [ch.bossWin],
            () => setState(() => _screen = _Screen.cleared),
          );
        } else {
          setState(() => _screen = _Screen.cleared);
        }
      },
      onGameOver: () {
        if (mounted) setState(() => _screen = _Screen.gameover);
      },
    );
  }

  @override
  void dispose() {
    widget.audio.dispose();
    super.dispose();
  }

  void _showStory(String meta, List<StoryLine> lines, VoidCallback after) {
    setState(() {
      _storyMeta = meta;
      _storyQueue = List<StoryLine>.from(lines);
      _storyDone = after;
    });
  }

  void _advanceStory() {
    if (_storyQueue.length > 1) {
      setState(() => _storyQueue.removeAt(0));
    } else {
      final done = _storyDone;
      setState(() {
        _storyQueue.clear();
        _storyDone = null;
      });
      done?.call();
    }
  }

  void _launchLevel(int num) {
    final wi = (num - 1) ~/ 10;
    final st = ((num - 1) % 10) + 1;
    final ch = kStoryChapters[wi];
    _selWorld = wi;

    final introKey = 'intro_$wi';
    final bossKey = 'boss_$wi';
    if (st == 1 && !widget.save.seenStory.contains(introKey)) {
      widget.save.seenStory.add(introKey);
      widget.save.persist();
      _game.loadLevel(num);
      _game.pauseGame();
      setState(() => _screen = _Screen.paused);
      _showStory('${ch.chapterLabel} · ${ch.title}', ch.intro, () {
        _game.resumeGame();
        setState(() => _screen = _Screen.playing);
      });
      return;
    }
    if (st == 10 && !widget.save.seenStory.contains(bossKey)) {
      widget.save.seenStory.add(bossKey);
      widget.save.persist();
      _game.loadLevel(num);
      _game.pauseGame();
      setState(() => _screen = _Screen.paused);
      _showStory('BOSS · ${ch.bossName}', [ch.bossIntro], () {
        _game.resumeGame();
        setState(() => _screen = _Screen.playing);
      });
      return;
    }
    _game.loadLevel(num);
    setState(() => _screen = _Screen.playing);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D2240),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-screen Native Flame 60-120fps Engine Canvas
          GameWidget(game: _game),

          // Active Gameplay HUD & Controls
          if (_screen == _Screen.playing || _screen == _Screen.paused) _buildHud(),
          if (_screen == _Screen.playing) _buildTouchControls(),

          // Combo Fever Pill
          if (_screen == _Screen.playing && _hud.combo >= 2)
            Positioned(
              top: 52,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Column(
                  children: [
                    Text(
                      _hud.combo >= 5 ? 'SOLAR FEVER x${_hud.combo}!' : 'COMBO x${_hud.combo}',
                      style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A),
                        shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 110, height: 6,
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _hud.comboRatio,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            gradient: const LinearGradient(colors: [Color(0xFF14B8A6), Color(0xFFFDE047), Color(0xFFF97316)]),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Overlays
          if (_screen == _Screen.title) _buildTitle(),
          if (_screen == _Screen.levels) _buildWorldMap(),
          if (_screen == _Screen.skins) _buildSkinsShop(),
          if (_screen == _Screen.paused && _storyQueue.isEmpty) _buildPause(),
          if (_screen == _Screen.cleared) _buildClear(),
          if (_screen == _Screen.gameover) _buildGameOver(),
          if (_storyQueue.isNotEmpty) _buildStoryOverlay(),
        ],
      ),
    );
  }

  Widget _pill(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0x9E0B1A2E),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white24),
        ),
        child: child,
      );

  Widget _buildHud() {
    return Positioned(
      top: 10, left: 14, right: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _pill(Text('W${_hud.worldIdx + 1}-${((_hud.levelNum - 1) % 10) + 1}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
              const SizedBox(width: 6),
              _pill(Text('● ${_hud.coins}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFFFDE047)))),
              const SizedBox(width: 6),
              _pill(Text('♥ ${_hud.lives}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFFFB7185)))),
              const SizedBox(width: 6),
              _pill(Row(
                children: List.generate(
                  3,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(Icons.star_rounded, size: 16, color: _hud.stars[i] ? const Color(0xFFFDE047) : Colors.white24),
                  ),
                ),
              )),
            ],
          ),
          Row(
            children: [
              _pill(Text('${_hud.score}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
              const SizedBox(width: 6),
              _pill(Text('${_hud.time.toStringAsFixed(1)}s', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
              const SizedBox(width: 6),
              _iconBtn(Icons.refresh_rounded, () => _launchLevel(_hud.levelNum)),
              const SizedBox(width: 6),
              _iconBtn(Icons.pause_rounded, () {
                _game.pauseGame();
                setState(() => _screen = _Screen.paused);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: const Color(0xA60B1A2E),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white30),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      );

  Widget _buildTouchControls() {
    return Positioned(
      left: 18, right: 18, bottom: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              _padBtn('◀', 64, const Color(0x730F172A), Colors.white38,
                  onDown: () => _game.inLeft = true, onUp: () => _game.inLeft = false),
              const SizedBox(width: 12),
              _padBtn('▶', 64, const Color(0x730F172A), Colors.white38,
                  onDown: () => _game.inRight = true, onUp: () => _game.inRight = false),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _padBtn('▼', 50, const Color(0x730F172A), Colors.white38,
                  onDown: () => _game.inDown = true, onUp: () => _game.inDown = false),
              const SizedBox(width: 10),
              _padBtn('DASH', 58, const Color(0xA60D9488), const Color(0xFF99F6E4),
                  fontSize: 11, onDown: () => _game.pressDash(), onUp: () {}),
              const SizedBox(width: 10),
              _padBtn('JUMP', 78, const Color(0xBDF59E0B), const Color(0xFFFEF08A),
                  fontSize: 14, onDown: () => _game.pressJump(), onUp: () => _game.releaseJump()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _padBtn(String label, double size, Color bg, Color border,
      {double fontSize = 22, required VoidCallback onDown, required VoidCallback onUp}) {
    return Listener(
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 2),
          boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black38, offset: Offset(0, 4))],
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }

  Widget _btn3D(String label, VoidCallback onTap, {Color top = const Color(0xFFFEF08A), Color bot = const Color(0xFFF59E0B), Color fg = const Color(0xFF0F172A)}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bot]),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: bot.withAlpha(160), offset: const Offset(0, 4), blurRadius: 10)],
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: fg, letterSpacing: 0.4)),
      ),
    );
  }

  Widget _buildTitle() {
    return Container(
      color: const Color(0x55081424),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Real 3D-rendered Sol Hero standing proudly beside Title!
          Flexible(
            flex: 4,
            child: Image.asset('assets/images/sol_idle.png', fit: BoxFit.contain, height: 290),
          ),
          const SizedBox(width: 22),
          Flexible(
            flex: 6,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xD80B1D33),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white30, width: 1.5),
                boxShadow: const [BoxShadow(blurRadius: 32, color: Colors.black54)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'SOLARA HOP',
                    style: TextStyle(
                      fontSize: 36, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A),
                      letterSpacing: 1.2, shadows: [Shadow(color: Color(0xFFB45309), offset: Offset(0, 4))],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '10 Worlds · 100 Story Levels · Shards ${widget.save.shards.length}/10',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBAE6FD)),
                  ),
                  const SizedBox(height: 18),
                  _btn3D(
                    widget.save.unlockedLevel > 1 ? 'PLAY LEVEL ${widget.save.unlockedLevel}' : 'PLAY ADVENTURE',
                    () => _launchLevel(widget.save.unlockedLevel),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _btn3D('WORLD MAP', () => setState(() => _screen = _Screen.levels),
                          top: const Color(0xFF99F6E4), bot: const Color(0xFF14B8A6), fg: const Color(0xFF042F2E))),
                      const SizedBox(width: 10),
                      Expanded(child: _btn3D('SKINS', () => setState(() => _screen = _Screen.skins),
                          top: const Color(0x33FFFFFF), bot: const Color(0x22FFFFFF), fg: Colors.white)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 3,
            child: Image.asset('assets/images/luma_guide.png', fit: BoxFit.contain, height: 150),
          ),
        ],
      ),
    );
  }

  Widget _buildWorldMap() {
    final ch = kStoryChapters[_selWorld];
    final gotShard = widget.save.shards.contains(_selWorld);
    return Container(
      color: const Color(0xB8081424),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 740, maxHeight: 360),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xF00B1D33),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white30),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Story World Map (100 Stages)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => _showStory('${ch.chapterLabel} · ${ch.title}', ch.intro, () {}),
                      child: const Text('STORY', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
                    ),
                    _iconBtn(Icons.close_rounded, () => setState(() => _screen = _Screen.title)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kWorldThemes.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final active = i == _selWorld;
                  final sh = widget.save.shards.contains(i);
                  return GestureDetector(
                    onTap: () => setState(() => _selWorld = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: active ? const Color(0xFFFBBF24) : Colors.white12,
                      ),
                      child: Text(
                        '${sh ? "◆ " : ""}W${i + 1} · ${kWorldThemes[i].name.split(" ").first}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: active ? const Color(0xFF0F172A) : Colors.white70),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${ch.chapterLabel}: ${ch.title} · ${kWorldThemes[_selWorld].name}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  Text('${gotShard ? "◆" : "◇"} ${ch.shardName}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: gotShard ? ch.shardColor : Colors.white54)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.55),
                itemCount: 10,
                itemBuilder: (_, idx) {
                  final num = _selWorld * 10 + idx + 1;
                  final isBoss = idx == 9;
                  final st = widget.save.stars['$num'] ?? 0;
                  return GestureDetector(
                    onTap: () => _launchLevel(num),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isBoss ? const Color(0x66B91C1C) : Colors.white12,
                        border: Border.all(color: isBoss ? const Color(0xFFFBBF24) : Colors.white24),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${isBoss ? "👑 " : ""}$num', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                          Text(kLevelNames[num - 1], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.white70)),
                          Text('${"★" * st}${"☆" * (3 - st)}', style: const TextStyle(fontSize: 11, color: Color(0xFFFBBF24))),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkinsShop() {
    return Container(
      color: const Color(0xB8081424),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 300),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xF00B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white30)),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sol Outfits Shop', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
                Row(
                  children: [
                    Text('Coins: ${widget.save.coins}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFDE047))),
                    const SizedBox(width: 10),
                    _iconBtn(Icons.close_rounded, () => setState(() => _screen = _Screen.title)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                children: kHeroSkins.map((sk) {
                  final owned = widget.save.skins.contains(sk.id);
                  final active = widget.save.activeSkin == sk.id;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (owned) {
                          setState(() => widget.save.activeSkin = sk.id);
                          widget.save.persist();
                        } else if (widget.save.coins >= sk.cost) {
                          setState(() {
                            widget.save.coins -= sk.cost;
                            widget.save.skins.add(sk.id);
                            widget.save.activeSkin = sk.id;
                          });
                          widget.save.persist();
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: active ? const Color(0x33FBBF24) : Colors.white10,
                          border: Border.all(color: active ? const Color(0xFFFDE047) : Colors.white24),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: ColorFiltered(
                                colorFilter: sk.tint != null
                                    ? ColorFilter.mode(sk.tint!.withAlpha(75), BlendMode.srcATop)
                                    : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                                child: Image.asset('assets/images/sol_run.png', fit: BoxFit.contain),
                              ),
                            ),
                            Text(sk.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                            Text(active ? 'ON' : owned ? 'WEAR' : '${sk.cost}', style: TextStyle(fontSize: 10, color: active ? const Color(0xFFFDE047) : const Color(0xFF5EEAD4))),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryOverlay() {
    final line = _storyQueue.first;
    return Container(
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(18),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 580),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xF50B1C32),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFBBF24), width: 2),
          boxShadow: const [BoxShadow(blurRadius: 30, color: Colors.black87)],
        ),
        child: Row(
          children: [
            Container(
              width: 104, height: 104,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white24)),
              child: Image.asset(line.portraitAsset, fit: BoxFit.contain),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_storyMeta.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFFDE047), letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(line.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
                  const SizedBox(height: 4),
                  Text(line.text, style: const TextStyle(fontSize: 14, height: 1.35)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(width: 90, child: _btn3D('SKIP', () {
                        final done = _storyDone;
                        setState(() { _storyQueue.clear(); _storyDone = null; });
                        done?.call();
                      }, top: const Color(0x28FFFFFF), bot: const Color(0x18FFFFFF), fg: Colors.white)),
                      const SizedBox(width: 10),
                      SizedBox(width: 130, child: _btn3D(_storyQueue.length > 1 ? 'NEXT ▸' : 'GO! ▸', _advanceStory)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPause() {
    return Container(
      color: const Color(0x9907111E),
      alignment: Alignment.center,
      child: Container(
        width: 310, padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xF00B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white30)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('PAUSED', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
            const SizedBox(height: 14),
            _btn3D('RESUME', () { _game.resumeGame(); setState(() => _screen = _Screen.playing); }),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _btn3D(widget.audio.sfxEnabled ? 'SFX: ON' : 'SFX: OFF', () {
                  setState(() { widget.audio.sfxEnabled = !widget.audio.sfxEnabled; widget.save.sfx = widget.audio.sfxEnabled; });
                  widget.save.persist();
                }, top: Colors.white24, bot: Colors.white12, fg: Colors.white)),
                const SizedBox(width: 8),
                Expanded(child: _btn3D(widget.audio.musicEnabled ? 'MUSIC: ON' : 'MUSIC: OFF', () {
                  setState(() { widget.audio.musicEnabled = !widget.audio.musicEnabled; widget.save.music = widget.audio.musicEnabled; });
                  if (!widget.audio.musicEnabled) widget.audio.stopMusic();
                  widget.save.persist();
                }, top: Colors.white24, bot: Colors.white12, fg: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _btn3D('RESTART', () => _launchLevel(_hud.levelNum),
                    top: const Color(0xFF99F6E4), bot: const Color(0xFF14B8A6), fg: const Color(0xFF042F2E))),
                const SizedBox(width: 8),
                Expanded(child: _btn3D('MAP', () => setState(() => _screen = _Screen.levels),
                    top: Colors.white24, bot: Colors.white12, fg: Colors.white)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClear() {
    final r = _clearRes;
    if (r == null) return const SizedBox.shrink();
    return Container(
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      child: Container(
        width: 360, padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: const Color(0xF20B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFBBF24), width: 1.5)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(r.level.isBoss ? 'SHARD RECOVERED!' : 'STAGE ${r.level.levelNum} CLEAR!', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
            const SizedBox(height: 6),
            Text('${"★" * r.stars}${"☆" * (3 - r.stars)}', style: const TextStyle(fontSize: 36, color: Color(0xFFFBBF24))),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('SCORE\n${r.score}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
                Text('COINS\n+${r.coins}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFDE047))),
                Text('TIME\n${r.time.toStringAsFixed(1)}s', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 14),
            _btn3D('NEXT LEVEL ▸', () => _launchLevel(r.level.levelNum < 100 ? r.level.levelNum + 1 : 1)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _btn3D('REPLAY', () => _launchLevel(r.level.levelNum),
                    top: const Color(0xFF99F6E4), bot: const Color(0xFF14B8A6), fg: const Color(0xFF042F2E))),
                const SizedBox(width: 8),
                Expanded(child: _btn3D('MAP', () => setState(() => _screen = _Screen.levels),
                    top: Colors.white24, bot: Colors.white12, fg: Colors.white)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOver() {
    return Container(
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      child: Container(
        width: 310, padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: const Color(0xF20B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFB7185))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('TRY AGAIN!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFFFB7185))),
            const SizedBox(height: 16),
            _btn3D('RETRY LEVEL', () => _launchLevel(_hud.levelNum)),
            const SizedBox(height: 8),
            _btn3D('WORLD MAP', () => setState(() => _screen = _Screen.levels),
                top: Colors.white24, bot: Colors.white12, fg: Colors.white),
          ],
        ),
      ),
    );
  }
}
