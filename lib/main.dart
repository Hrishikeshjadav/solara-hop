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

enum _Screen { loading, title, playing, paused, cleared, gameover, levels, skins }

class GameScreen extends StatefulWidget {
  final SaveData save;
  final AudioService audio;
  const GameScreen({super.key, required this.save, required this.audio});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final SolaraFlameGame _game;
  late final AnimationController _floatCtrl;
  _Screen _screen = _Screen.loading;
  int _selWorld = 0;

  double _loadProgress = 0.05;
  String _loadLabel = 'Starting Solara Hop...';
  String? _stageBanner;

  HudSnapshot _hud = const HudSnapshot(
    levelNum: 1, worldIdx: 0, title: 'First Breeze', coins: 0, levelCoins: 0,
    lives: 5, score: 0, time: 0, stars: [false, false, false], combo: 0, comboRatio: 0, isBoss: false,
  );
  ClearResult? _clearRes;

  // Story dialogue queue
  List<StoryLine> _storyQueue = [];
  String _storyMeta = '';
  VoidCallback? _storyDone;

  // Active button visual press states
  bool _btnLeftDown = false;
  bool _btnRightDown = false;
  bool _btnDownPressed = false;
  bool _btnDashPressed = false;
  bool _btnJumpPressed = false;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
    _game = SolaraFlameGame(
      save: widget.save,
      audio: widget.audio,
      onLoadProgress: (pct, label) {
        if (mounted) {
          setState(() {
            _loadProgress = pct.clamp(0.05, 1.0);
            _loadLabel = label;
          });
        }
      },
      onAssetsReady: () async {
        await Future<void>.delayed(const Duration(milliseconds: 420));
        if (mounted && _screen == _Screen.loading) {
          setState(() => _screen = _Screen.title);
        }
      },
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
    _floatCtrl.dispose();
    widget.audio.dispose();
    super.dispose();
  }

  void _flashStageBanner(int num) {
    final wi = (num - 1) ~/ 10;
    final st = ((num - 1) % 10) + 1;
    setState(() => _stageBanner = 'WORLD ${wi + 1}-${st}  ·  ${kLevelNames[num - 1]}');
    Future<void>.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _stageBanner = null);
    });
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

  void _clearPressStates() {
    _game.clearInputs();
    _btnLeftDown = false;
    _btnRightDown = false;
    _btnDownPressed = false;
    _btnDashPressed = false;
    _btnJumpPressed = false;
  }

  void _launchLevel(int num) {
    final wi = (num - 1) ~/ 10;
    final st = ((num - 1) % 10) + 1;
    final ch = kStoryChapters[wi];
    _selWorld = wi;
    _clearPressStates();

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
        _flashStageBanner(num);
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
        _flashStageBanner(num);
      });
      return;
    }
    _game.loadLevel(num);
    setState(() => _screen = _Screen.playing);
    _flashStageBanner(num);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1D36),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-screen Native Flame Engine Canvas
          GameWidget(game: _game),

          // Active Gameplay HUD & Controls (SafeArea protects notch/cutouts!)
          if (_screen == _Screen.playing || _screen == _Screen.paused) _buildHud(),
          if (_screen == _Screen.playing) _buildTouchControls(),

          // Stage Entry Title Card Banner
          if (_screen == _Screen.playing && _stageBanner != null)
            Positioned(
              top: 64, left: 0, right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xD80B1D33),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFFFBBF24), width: 1.5),
                    ),
                    child: Text(_stageBanner!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A), letterSpacing: 0.7)),
                  ),
                ),
              ),
            ),

          // Combo Fever Pill
          if (_screen == _Screen.playing && _hud.combo >= 2 && _stageBanner == null)
            Positioned(
              top: 56, left: 0, right: 0,
              child: IgnorePointer(
                child: Column(
                  children: [
                    Text(
                      _hud.combo >= 5 ? 'SOLAR FEVER x${_hud.combo}!' : 'COMBO x${_hud.combo}',
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A),
                        shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 108, height: 6,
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

          // Smooth Fade Overlays
          if (_screen == _Screen.title) _buildTitle(),
          if (_screen == _Screen.levels) _buildWorldMap(),
          if (_screen == _Screen.skins) _buildSkinsShop(),
          if (_screen == _Screen.paused && _storyQueue.isEmpty) _buildPause(),
          if (_screen == _Screen.cleared) _buildClear(),
          if (_screen == _Screen.gameover) _buildGameOver(),
          if (_storyQueue.isNotEmpty) _buildStoryOverlay(),

          // Standard Animated Loading Screen (renders on top until all 3D sprites & worlds finish loading!)
          AnimatedOpacity(
            opacity: _screen == _Screen.loading ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 450),
            child: IgnorePointer(
              ignoring: _screen != _Screen.loading,
              child: _buildLoadingScreen(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D2C54), Color(0xFF165282), Color(0xFF0A1A2F)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.28,
            child: Image.asset('assets/images/bg_0.jpg', fit: BoxFit.cover),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _floatCtrl,
                    builder: (_, __) {
                      final dy = (_floatCtrl.value - 0.5) * 14;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, dy),
                            child: Image.asset('assets/images/sol_jump.png', height: 118, fit: BoxFit.contain),
                          ),
                          const SizedBox(width: 24),
                          Transform.translate(
                            offset: Offset(0, -dy),
                            child: Image.asset('assets/images/luma_guide.png', height: 76, fit: BoxFit.contain),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'SOLARA HOP',
                    style: TextStyle(
                      fontSize: 40, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A),
                      letterSpacing: 2.0,
                      shadows: [Shadow(color: Color(0xFFB45309), offset: Offset(0, 4), blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '10 WORLDS  ·  100 STORY LEVELS  ·  v2.0',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFBAE6FD), letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 22),
                  // Polished 3D Loading Bar
                  Container(
                    width: 280,
                    height: 16,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xAA071321),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white30, width: 1.4),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _loadProgress,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: const LinearGradient(colors: [Color(0xFF14B8A6), Color(0xFFFDE047), Color(0xFFF97316)]),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$_loadLabel  ${(_loadProgress * 100).round()}%',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xA60B1A2E),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white24),
        ),
        child: child,
      );

  Widget _buildHud() {
    return Positioned(
      top: 0, left: 0, right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _pill(Text('W${_hud.worldIdx + 1}-${((_hud.levelNum - 1) % 10) + 1}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12))),
                  const SizedBox(width: 6),
                  _pill(Text('● ${_hud.coins}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFFDE047)))),
                  const SizedBox(width: 6),
                  _pill(Text('♥ ${_hud.lives}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFFB7185)))),
                  const SizedBox(width: 6),
                  _pill(Row(
                    children: List.generate(
                      3,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Icon(Icons.star_rounded, size: 15, color: _hud.stars[i] ? const Color(0xFFFDE047) : Colors.white24),
                      ),
                    ),
                  )),
                ],
              ),
              Row(
                children: [
                  _pill(Text('${_hud.score}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12))),
                  const SizedBox(width: 6),
                  _pill(Text('${_hud.time.toStringAsFixed(1)}s', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12))),
                  const SizedBox(width: 6),
                  _iconBtn(Icons.refresh_rounded, () => _launchLevel(_hud.levelNum)),
                  const SizedBox(width: 6),
                  _iconBtn(Icons.pause_rounded, () {
                    _clearPressStates();
                    _game.pauseGame();
                    setState(() => _screen = _Screen.paused);
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: const Color(0xB00B1A2E),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white30),
          ),
          child: Icon(icon, size: 19, color: Colors.white),
        ),
      );

  // Silky slide-friendly multi-touch Android thumb pad (tracks pointer IDs so buttons NEVER stick!)
  Widget _buildTouchControls() {
    return Positioned(
      left: 0, right: 0, bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _MultiTouchDpad(
                onChanged: (left, right) {
                  _game.inLeft = left;
                  _game.inRight = right;
                  if (left != _btnLeftDown || right != _btnRightDown) {
                    setState(() {
                      _btnLeftDown = left;
                      _btnRightDown = right;
                    });
                  }
                },
                leftPressed: _btnLeftDown,
                rightPressed: _btnRightDown,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _padBtn('▼', 50, const Color(0x780F172A), Colors.white38, _btnDownPressed,
                      onDown: () { _game.inDown = true; setState(() => _btnDownPressed = true); },
                      onUp: () { _game.inDown = false; setState(() => _btnDownPressed = false); }),
                  const SizedBox(width: 10),
                  _padBtn('DASH', 58, const Color(0xB00D9488), const Color(0xFF99F6E4), _btnDashPressed,
                      fontSize: 11,
                      onDown: () { _game.pressDash(); setState(() => _btnDashPressed = true); },
                      onUp: () { setState(() => _btnDashPressed = false); }),
                  const SizedBox(width: 10),
                  _padBtn('JUMP', 78, const Color(0xC8F59E0B), const Color(0xFFFEF08A), _btnJumpPressed,
                      fontSize: 14,
                      onDown: () { _game.pressJump(); setState(() => _btnJumpPressed = true); },
                      onUp: () { _game.releaseJump(); setState(() => _btnJumpPressed = false); }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _padBtn(String label, double size, Color bg, Color border, bool pressed,
      {double fontSize = 22, required VoidCallback onDown, required VoidCallback onUp}) {
    return Listener(
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: AnimatedScale(
        scale: pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: Container(
          width: size, height: size,
          decoration: BoxDecoration(
            color: pressed ? bg.withAlpha(245) : bg,
            shape: BoxShape.circle,
            border: Border.all(color: pressed ? Colors.white : border, width: 2.2),
            boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black38, offset: Offset(0, 4))],
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      ),
    );
  }

  Widget _btn3D(String label, VoidCallback onTap, {Color top = const Color(0xFFFEF08A), Color bot = const Color(0xFFF59E0B), Color fg = const Color(0xFF0F172A)}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bot]),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: bot.withAlpha(155), offset: const Offset(0, 4), blurRadius: 10)],
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: fg, letterSpacing: 0.4)),
      ),
    );
  }

  Widget _buildTitle() {
    return Container(
      color: const Color(0x52081424),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                flex: 4,
                child: AnimatedBuilder(
                  animation: _floatCtrl,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, (_floatCtrl.value - 0.5) * 10),
                    child: Image.asset('assets/images/sol_idle.png', fit: BoxFit.contain, height: 270),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Flexible(
                flex: 6,
                child: SingleChildScrollView(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 390),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xDA0B1D33),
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
                            fontSize: 34, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A),
                            letterSpacing: 1.2, shadows: [Shadow(color: Color(0xFFB45309), offset: Offset(0, 4))],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'v2.0 · 100 Story Levels · Shards ${widget.save.shards.length}/10',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBAE6FD)),
                        ),
                        const SizedBox(height: 16),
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
              ),
              const SizedBox(width: 12),
              Flexible(
                flex: 3,
                child: AnimatedBuilder(
                  animation: _floatCtrl,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, (0.5 - _floatCtrl.value) * 14),
                    child: Image.asset('assets/images/luma_guide.png', fit: BoxFit.contain, height: 145),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWorldMap() {
    final ch = kStoryChapters[_selWorld];
    final gotShard = widget.save.shards.contains(_selWorld);
    return Container(
      color: const Color(0xBC081424),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 740, maxHeight: 350),
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xF20B1D33),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white30),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Story World Map (100 Stages)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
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
                const SizedBox(height: 6),
                SizedBox(
                  height: 32,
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
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: active ? const Color(0xFFFBBF24) : Colors.white12,
                          ),
                          child: Text(
                            '${sh ? "◆ " : ""}W${i + 1} · ${kWorldThemes[i].name.split(" ").first}',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: active ? const Color(0xFF0F172A) : Colors.white70),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text('${ch.chapterLabel}: ${ch.title} · ${kWorldThemes[_selWorld].name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800))),
                      Text('${gotShard ? "◆" : "◇"} ${ch.shardName}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: gotShard ? ch.shardColor : Colors.white54)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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
                              Text('${isBoss ? "👑 " : ""}$num', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                              Text(kLevelNames[num - 1], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.white70)),
                              Text('${"★" * st}${"☆" * (3 - st)}', style: const TextStyle(fontSize: 10, color: Color(0xFFFBBF24))),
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
        ),
      ),
    );
  }

  Widget _buildSkinsShop() {
    return Container(
      color: const Color(0xBC081424),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 290),
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xF20B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white30)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Sol Outfits Shop', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
                    Row(
                      children: [
                        Text('Coins: ${widget.save.coins}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFDE047))),
                        const SizedBox(width: 10),
                        _iconBtn(Icons.close_rounded, () => setState(() => _screen = _Screen.title)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                                        ? ColorFilter.mode(sk.tint!.withAlpha(72), BlendMode.srcATop)
                                        : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                                    child: Image.asset('assets/images/sol_run.png', fit: BoxFit.contain),
                                  ),
                                ),
                                Text(sk.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900)),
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
        ),
      ),
    );
  }

  Widget _buildStoryOverlay() {
    final line = _storyQueue.first;
    return Container(
      color: const Color(0xB007111E),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 560),
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xF60B1C32),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFBBF24), width: 2),
              boxShadow: const [BoxShadow(blurRadius: 30, color: Colors.black87)],
            ),
            child: Row(
              children: [
                Container(
                  width: 96, height: 96,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white24)),
                  child: Image.asset(line.portraitAsset, fit: BoxFit.contain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_storyMeta.toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFFFDE047), letterSpacing: 1)),
                      const SizedBox(height: 3),
                      Text(line.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
                      const SizedBox(height: 4),
                      Text(line.text, style: const TextStyle(fontSize: 13.5, height: 1.35)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(width: 84, child: _btn3D('SKIP', () {
                            final done = _storyDone;
                            setState(() { _storyQueue.clear(); _storyDone = null; });
                            done?.call();
                          }, top: const Color(0x28FFFFFF), bot: const Color(0x18FFFFFF), fg: Colors.white)),
                          const SizedBox(width: 8),
                          SizedBox(width: 120, child: _btn3D(_storyQueue.length > 1 ? 'NEXT ▸' : 'GO! ▸', _advanceStory)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPause() {
    return Container(
      color: const Color(0x9907111E),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: Container(
          width: 310, padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xF20B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white30)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('PAUSED', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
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
      ),
    );
  }

  Widget _buildClear() {
    final r = _clearRes;
    if (r == null) return const SizedBox.shrink();
    return Container(
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: Container(
          width: 350, padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xF40B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFBBF24), width: 1.5)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(r.level.isBoss ? 'SHARD RECOVERED!' : 'STAGE ${r.level.levelNum} CLEAR!', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
              const SizedBox(height: 4),
              Text('${"★" * r.stars}${"☆" * (3 - r.stars)}', style: const TextStyle(fontSize: 34, color: Color(0xFFFBBF24))),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('SCORE\n${r.score}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text('COINS\n+${r.coins}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFDE047))),
                  Text('TIME\n${r.time.toStringAsFixed(1)}s', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 12),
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
      ),
    );
  }

  Widget _buildGameOver() {
    return Container(
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      child: Container(
        width: 310, padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: const Color(0xF40B1D33), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFB7185))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('TRY AGAIN!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFFB7185))),
            const SizedBox(height: 14),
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

/// Multi-touch slideable Left/Right thumb pad — zero stuck keys when sliding thumb between directions!
class _MultiTouchDpad extends StatefulWidget {
  final void Function(bool left, bool right) onChanged;
  final bool leftPressed;
  final bool rightPressed;
  const _MultiTouchDpad({required this.onChanged, required this.leftPressed, required this.rightPressed});

  @override
  State<_MultiTouchDpad> createState() => _MultiTouchDpadState();
}

class _MultiTouchDpadState extends State<_MultiTouchDpad> {
  final Map<int, Offset> _pointers = {};
  static const double _width = 148;
  static const double _height = 68;

  void _emit() {
    bool l = false, r = false;
    for (final pos in _pointers.values) {
      if (pos.dx < _width / 2) {
        l = true;
      } else {
        r = true;
      }
    }
    widget.onChanged(l, r);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) { _pointers[e.pointer] = e.localPosition; _emit(); },
      onPointerMove: (e) { _pointers[e.pointer] = e.localPosition; _emit(); },
      onPointerUp: (e) { _pointers.remove(e.pointer); _emit(); },
      onPointerCancel: (e) { _pointers.remove(e.pointer); _emit(); },
      child: SizedBox(
        width: _width,
        height: _height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _circle('◀', widget.leftPressed),
            _circle('▶', widget.rightPressed),
          ],
        ),
      ),
    );
  }

  Widget _circle(String label, bool active) => AnimatedScale(
        scale: active ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 60),
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            color: active ? const Color(0xBB38BDF8) : const Color(0x800F172A),
            shape: BoxShape.circle,
            border: Border.all(color: active ? Colors.white : Colors.white38, width: 2.2),
            boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black38, offset: Offset(0, 4))],
          ),
          alignment: Alignment.center,
          child: Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      );
}
