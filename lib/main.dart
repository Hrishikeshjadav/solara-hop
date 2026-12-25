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
    ..sfxVolume = save.sfxVol
    ..musicEnabled = save.music
    ..musicVolume = save.musicVol;
  await audio.init();
  runApp(HarisMarioApp(save: save, audio: audio));
}

class HarisMarioApp extends StatelessWidget {
  final SaveData save;
  final AudioService audio;
  const HarisMarioApp({super.key, required this.save, required this.audio});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Hari's Mario",
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: GameScreen(save: save, audio: audio),
    );
  }
}

enum _Screen {
  loading,
  welcome,
  title,
  playing,
  paused,
  cleared,
  gameover,
  levels,
  heroes,
  modes,
  settings,
  trophies,
}

class GameScreen extends StatefulWidget {
  final SaveData save;
  final AudioService audio;
  const GameScreen({super.key, required this.save, required this.audio});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final HarisMarioGame _game;
  late final AnimationController _floatCtrl;
  final FocusNode _focusNode = FocusNode();

  _Screen _screen = _Screen.loading;
  _Screen _settingsReturn = _Screen.title;
  int _selWorld = 0;

  double _loadProgress = 0.05;
  String _loadLabel = "Booting Hari's Mario...";
  String? _stageBanner;
  String? _stageSubBanner;

  HudSnapshot _hud = const HudSnapshot(
    levelNum: 1,
    worldIdx: 0,
    title: 'First Breeze',
    mode: GameMode.story,
    wave: 1,
    coins: 0,
    levelCoins: 0,
    lives: 5,
    bombs: 3,
    maxBombs: 6,
    score: 0,
    time: 0,
    timeLimit: 120,
    accelTime: 0,
    hasShield: false,
    fps: 60,
    stars: [false, false, false],
    combo: 0,
    comboRatio: 0,
    isBoss: false,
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
  bool _btnBombPressed = false;
  bool _btnJumpPressed = false;

  PlayableHero get _activeHero => kPlayableHeroes.firstWhere(
        (h) => h.id == widget.save.activeSkin,
        orElse: () => kPlayableHeroes.first,
      );

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _game = HarisMarioGame(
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
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (mounted && _screen == _Screen.loading) {
          setState(() => _screen = _Screen.welcome);
        }
      },
      onHud: (snap) {
        if (mounted) setState(() => _hud = snap);
      },
      onClear: (res) {
        if (!mounted) return;
        _clearRes = res;
        final ch = kStoryChapters[res.level.worldIdx];
        if (res.mode == GameMode.story && res.level.isBoss) {
          _showStory(
            res.level.levelNum == 100
                ? 'FINALE · THE SOLAR CROWN'
                : '${ch.chapterLabel} CLEAR · SHARD ${widget.save.shards.length}/10',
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
    _focusNode.dispose();
    _floatCtrl.dispose();
    widget.audio.dispose();
    super.dispose();
  }

  void _flashStageBanner(int num, GameMode mode, int wave) {
    final wi = ((num - 1) ~/ 10).clamp(0, 9);
    final st = ((num - 1) % 10) + 1;
    final theme = kWorldThemes[wi];
    setState(() {
      if (mode == GameMode.endless) {
        _stageBanner = 'ENDLESS SKY RUN  ·  WAVE $wave';
        _stageSubBanner = '${theme.name}  ·  ${theme.puffName} & ${theme.beetleName}';
      } else if (mode == GameMode.timeAttack) {
        _stageBanner = 'TIME ATTACK  ·  WORLD ${wi + 1}-$st';
        _stageSubBanner = '${kLevelNames[num - 1]}  ·  Beat the clock!';
      } else {
        _stageBanner = 'WORLD ${wi + 1}-$st  ·  ${kLevelNames[num - 1]}';
        _stageSubBanner = '${theme.name}  ·  Chests hold Accelerator Boots!';
      }
    });
    Future<void>.delayed(const Duration(milliseconds: 2100), () {
      if (mounted) {
        setState(() {
          _stageBanner = null;
          _stageSubBanner = null;
        });
      }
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
    _btnBombPressed = false;
    _btnJumpPressed = false;
  }

  void _launchLevel(
    int num, {
    GameMode mode = GameMode.story,
    int wave = 1,
  }) {
    final safeNum = num.clamp(1, 100);
    final wi = (safeNum - 1) ~/ 10;
    final st = ((safeNum - 1) % 10) + 1;
    final ch = kStoryChapters[wi];
    _selWorld = wi;
    _clearPressStates();

    if (mode == GameMode.story) {
      final introKey = 'intro_$wi';
      final bossKey = 'boss_$wi';
      if (st == 1 && !widget.save.seenStory.contains(introKey)) {
        widget.save.seenStory.add(introKey);
        widget.save.persist();
        _game.loadLevel(safeNum, newMode: mode, wave: wave);
        _game.pauseGame();
        setState(() => _screen = _Screen.paused);
        _showStory('${ch.chapterLabel} · ${ch.title}', ch.intro, () {
          _game.resumeGame();
          setState(() => _screen = _Screen.playing);
          _flashStageBanner(safeNum, mode, wave);
        });
        return;
      }
      if (st == 10 && !widget.save.seenStory.contains(bossKey)) {
        widget.save.seenStory.add(bossKey);
        widget.save.persist();
        _game.loadLevel(safeNum, newMode: mode, wave: wave);
        _game.pauseGame();
        setState(() => _screen = _Screen.paused);
        _showStory('BOSS · ${ch.bossName}', [ch.bossIntro], () {
          _game.resumeGame();
          setState(() => _screen = _Screen.playing);
          _flashStageBanner(safeNum, mode, wave);
        });
        return;
      }
    }

    _game.loadLevel(safeNum, newMode: mode, wave: wave);
    setState(() => _screen = _Screen.playing);
    _focusNode.requestFocus();
    _flashStageBanner(_game.level.levelNum, mode, wave);
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    if (_screen != _Screen.playing) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isDown = event is KeyDownEvent;
    final isUp = event is KeyUpEvent;
    if (!isDown && !isUp) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _game.inLeft = isDown;
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD) {
      _game.inRight = isDown;
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      _game.inDown = isDown;
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      if (isDown) {
        _game.pressJump();
      } else {
        _game.releaseJump();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.shiftLeft ||
        key == LogicalKeyboardKey.shiftRight ||
        key == LogicalKeyboardKey.keyX) {
      if (isDown) {
        _game.pressDash();
      } else {
        _game.releaseDash();
      }
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.keyF || key == LogicalKeyboardKey.keyE) && isDown) {
      _game.pressBomb();
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) && isDown) {
      _clearPressStates();
      _game.pauseGame();
      setState(() => _screen = _Screen.paused);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1D36),
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen Native Flame Engine Canvas
            GameWidget(game: _game),

            // Active Gameplay HUD & Controls
            if (_screen == _Screen.playing || _screen == _Screen.paused) _buildHud(),
            if (_screen == _Screen.playing) _buildTouchControls(),

            // Stage Entry Title Card Banner
            if (_screen == _Screen.playing && _stageBanner != null)
              Positioned(
                top: 66,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xDE081629),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFBBF24), width: 1.6),
                        boxShadow: const [BoxShadow(blurRadius: 16, color: Colors.black54)],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _stageBanner!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFEF08A),
                              letterSpacing: 0.7,
                            ),
                          ),
                          if (_stageSubBanner != null)
                            Text(
                              _stageSubBanner!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFBAE6FD),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Combo Fever Pill
            if (_screen == _Screen.playing && _hud.combo >= 2 && _stageBanner == null)
              Positioned(
                top: _hud.accelTime > 0 ? 74 : 58,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      Text(
                        _hud.combo >= 5 ? 'SOLAR FEVER x${_hud.combo}!' : 'COMBO x${_hud.combo}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFEF08A),
                          shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 112,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _hud.comboRatio,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF14B8A6), Color(0xFFFDE047), Color(0xFFF97316)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Screens & Modals
            if (_screen == _Screen.welcome) _buildWelcomeScreen(),
            if (_screen == _Screen.title) _buildTitleHub(),
            if (_screen == _Screen.modes) _buildModesModal(),
            if (_screen == _Screen.levels) _buildWorldMap(),
            if (_screen == _Screen.heroes) _buildHeroesShop(),
            if (_screen == _Screen.settings) _buildSettingsModal(),
            if (_screen == _Screen.trophies) _buildTrophiesModal(),
            if (_screen == _Screen.paused && _storyQueue.isEmpty) _buildPause(),
            if (_screen == _Screen.cleared) _buildClear(),
            if (_screen == _Screen.gameover) _buildGameOver(),
            if (_storyQueue.isNotEmpty) _buildStoryOverlay(),

            // Standard Animated Loading Screen (always starts here -> transitions to Welcome Screen!)
            AnimatedOpacity(
              opacity: _screen == _Screen.loading ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 420),
              child: IgnorePointer(
                ignoring: _screen != _Screen.loading,
                child: _buildLoadingScreen(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2242), Color(0xFF144C7E), Color(0xFF071321)],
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
              child: SingleChildScrollView(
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
                              child: Image.asset('assets/images/sol_jump.png', height: 112),
                            ),
                            const SizedBox(width: 24),
                            Transform.translate(
                              offset: Offset(0, -dy),
                              child: Image.asset('assets/images/luma_guide.png', height: 74),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "HARI'S MARIO",
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFEF08A),
                        letterSpacing: 2.2,
                        shadows: [Shadow(color: Color(0xFFB45309), offset: Offset(0, 4), blurRadius: 10)],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '10 WORLDS  ·  100 LEVELS  ·  6 HEROES  ·  v3.0',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFBAE6FD),
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 290,
                      height: 16,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xBB071321),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white30, width: 1.4),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _loadProgress,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF38BDF8), Color(0xFFFDE047), Color(0xFFF97316)],
                            ),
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
          ),
        ],
      ),
    );
  }

  // Stylish cinematic Welcome Screen right after Loading Screen featuring Developer: HRISHIKESH
  Widget _buildWelcomeScreen() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _screen = _Screen.title),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1F3D), Color(0xFF0D3A69), Color(0xFF071324)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: 0.42,
              child: Image.asset('assets/images/bg_4.jpg', fit: BoxFit.cover),
            ),
            // Warm radial sunbeam glow
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.15, -0.1),
                  radius: 0.95,
                  colors: [Color(0x55FDE047), Color(0x220EA5E9), Color(0xBB071324)],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    // Left 3D hero showcase
                    Expanded(
                      flex: 4,
                      child: AnimatedBuilder(
                        animation: _floatCtrl,
                        builder: (_, __) {
                          final dy = (_floatCtrl.value - 0.5) * 14;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 170,
                                height: 170,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFDE047).withAlpha(85),
                                      blurRadius: 60,
                                      spreadRadius: 12,
                                    ),
                                  ],
                                ),
                              ),
                              Transform.translate(
                                offset: Offset(-8, dy),
                                child: Image.asset('assets/images/sol_run.png', height: 225, fit: BoxFit.contain),
                              ),
                              Positioned(
                                top: 14,
                                right: 8,
                                child: Transform.translate(
                                  offset: Offset(0, -dy * 0.9),
                                  child: Image.asset('assets/images/luma_guide.png', height: 78, fit: BoxFit.contain),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    // Center stylish Welcome card with Developer: HRISHIKESH
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0x9908172B),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: const Color(0xFF7DD3FC), width: 1.2),
                              ),
                              child: const Text(
                                'EDITION v3.0  ·  ORIGINAL 3D PLATFORMER',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF7DD3FC),
                                  letterSpacing: 1.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "HARI'S MARIO",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 42,
                                height: 1.0,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFEF08A),
                                letterSpacing: 2.0,
                                shadows: [
                                  Shadow(color: Color(0xFFB45309), offset: Offset(0, 5), blurRadius: 0),
                                  Shadow(color: Color(0xAA000000), offset: Offset(0, 8), blurRadius: 18),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Prominent gleaming Developer Credit Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xEE0B1E38), Color(0xEE183760), Color(0xEE0B1E38)],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: const Color(0xFFFBBF24), width: 2.0),
                                boxShadow: const [
                                  BoxShadow(color: Color(0x66FBBF24), blurRadius: 20, spreadRadius: 1),
                                ],
                              ),
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'CREATED & DIRECTED BY',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFBAE6FD),
                                      letterSpacing: 2.2,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Developer: HRISHIKESH',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFFEF08A),
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _FeatureChip('100 Levels'),
                                _FeatureChip('6 Heroes'),
                                _FeatureChip('Accelerator Chests'),
                                _FeatureChip('Solar Bombs'),
                              ],
                            ),
                            const SizedBox(height: 18),
                            AnimatedBuilder(
                              animation: _floatCtrl,
                              builder: (_, __) => Transform.scale(
                                scale: 1.0 + (_floatCtrl.value - 0.5) * 0.06,
                                child: SizedBox(
                                  width: 220,
                                  child: _btn3D(
                                    'TAP TO START  ▸',
                                    () => setState(() => _screen = _Screen.title),
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Right silhouette teaser (Boss Titan)
                    Expanded(
                      flex: 2,
                      child: AnimatedBuilder(
                        animation: _floatCtrl,
                        builder: (_, __) => Transform.translate(
                          offset: Offset(6, (0.5 - _floatCtrl.value) * 10),
                          child: Opacity(
                            opacity: 0.85,
                            child: Image.asset('assets/images/boss_titan.png', height: 170, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleHub() {
    final hero = _activeHero;
    final totalStars = widget.save.stars.values.fold<int>(0, (a, b) => a + b);
    return Container(
      color: const Color(0x5A061324),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              // Active playable hero showcase
              Flexible(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _floatCtrl,
                      builder: (_, __) => Transform.translate(
                        offset: Offset(0, (_floatCtrl.value - 0.5) * 10),
                        child: ColorFiltered(
                          colorFilter: hero.tint != null
                              ? ColorFilter.mode(hero.tint!, BlendMode.srcATop)
                              : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                          child: Image.asset('assets/images/${hero.idleAsset}', height: 175, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _pill(Text(
                      hero.name,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: hero.glow),
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Main Menu Hub Card
              Flexible(
                flex: 7,
                child: SingleChildScrollView(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 460),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xE0091B30),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white30, width: 1.5),
                      boxShadow: const [BoxShadow(blurRadius: 30, color: Colors.black54)],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "HARI'S MARIO",
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFFEF08A),
                                    letterSpacing: 1.2,
                                    shadows: [Shadow(color: Color(0xFFB45309), offset: Offset(0, 3))],
                                  ),
                                ),
                                Text(
                                  'Developer: HRISHIKESH',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF7DD3FC)),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _pill(Text('● ${widget.save.coins}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFFDE047)))),
                                const SizedBox(height: 4),
                                _pill(Text('★ $totalStars/300  ◆ ${widget.save.shards.length}/10', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white))),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _btn3D(
                          widget.save.unlockedLevel > 1
                              ? 'CONTINUE STORY  ·  LEVEL ${widget.save.unlockedLevel}'
                              : 'PLAY STORY ADVENTURE',
                          () => _launchLevel(widget.save.unlockedLevel, mode: GameMode.story),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _btn3D(
                                'WORLD MAP',
                                () => setState(() => _screen = _Screen.levels),
                                top: const Color(0xFF99F6E4),
                                bot: const Color(0xFF14B8A6),
                                fg: const Color(0xFF042F2E),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _btn3D(
                                'MODES (3)',
                                () => setState(() => _screen = _Screen.modes),
                                top: const Color(0xFF93C5FD),
                                bot: const Color(0xFF2563EB),
                                fg: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _btn3D(
                                'HEROES (6)',
                                () => setState(() => _screen = _Screen.heroes),
                                top: const Color(0xFFFDBA74),
                                bot: const Color(0xFFEA580C),
                                fg: Colors.white,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _btn3D(
                                'TROPHIES',
                                () => setState(() => _screen = _Screen.trophies),
                                top: const Color(0x38FFFFFF),
                                bot: const Color(0x20FFFFFF),
                                fg: Colors.white,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _btn3D(
                                'SETTINGS',
                                () => setState(() {
                                  _settingsReturn = _Screen.title;
                                  _screen = _Screen.settings;
                                }),
                                top: const Color(0x38FFFFFF),
                                bot: const Color(0x20FFFFFF),
                                fg: Colors.white,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Floating Luma on right
              Flexible(
                flex: 2,
                child: AnimatedBuilder(
                  animation: _floatCtrl,
                  builder: (_, __) => Transform.translate(
                    offset: Offset(0, (0.5 - _floatCtrl.value) * 14),
                    child: Image.asset('assets/images/luma_guide.png', height: 112, fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModesModal() {
    return _modalShell(
      title: 'Choose Game Mode',
      maxWidth: 680,
      maxHeight: 310,
      onClose: () => setState(() => _screen = _Screen.title),
      child: Row(
        children: [
          Expanded(
            child: _modeCard(
              title: 'Story Mode',
              badge: '100 LEVELS',
              desc: '10 worlds, 10 Boss Titans, treasure chests & escalating stages.',
              meta: 'Unlocked: ${widget.save.unlockedLevel}/100',
              color: const Color(0xFFF59E0B),
              icon: Icons.auto_stories_rounded,
              onTap: () => _launchLevel(widget.save.unlockedLevel, mode: GameMode.story),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _modeCard(
              title: 'Time Attack',
              badge: 'MEDALS',
              desc: 'Race the countdown clock through boosted stages to earn Gold Medals!',
              meta: 'Medals Won: ${widget.save.timeAttackMedals}',
              color: const Color(0xFF0EA5E9),
              icon: Icons.timer_rounded,
              onTap: () => _launchLevel(
                ((widget.save.unlockedLevel - 1) % 20) + 1,
                mode: GameMode.timeAttack,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _modeCard(
              title: 'Endless Sky Run',
              badge: 'INFINITE',
              desc: 'Non-stop waves that grow tougher little by little. Set your record!',
              meta: 'Best Wave: ${widget.save.endlessBest}',
              color: const Color(0xFF10B981),
              icon: Icons.all_inclusive_rounded,
              onTap: () => _launchLevel(1, mode: GameMode.endless, wave: 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String badge,
    required String desc,
    required String meta,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xCC0D2340),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(180), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withAlpha(45),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(badge, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 4),
          Expanded(
            child: Text(desc, style: const TextStyle(fontSize: 11, color: Colors.white70, height: 1.3)),
          ),
          Text(meta, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 8),
          _btn3D('PLAY ▸', onTap, top: color, bot: color.withAlpha(190), fg: const Color(0xFF071321), fontSize: 12),
        ],
      ),
    );
  }

  Widget _pill(Widget child, {Color? borderColor, Color? bgColor}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor ?? const Color(0xB809172B),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: borderColor ?? Colors.white24),
        ),
        child: child,
      );

  Widget _buildHud() {
    final isTA = _hud.mode == GameMode.timeAttack;
    final rem = (_hud.timeLimit - _hud.time).clamp(0.0, 999.0);
    final stageLabel = _hud.mode == GameMode.endless
        ? 'WAVE ${_hud.wave}'
        : '${isTA ? "TA " : ""}W${_hud.worldIdx + 1}-${((_hud.levelNum - 1) % 10) + 1}';

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _pill(Text(stageLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFFFEF08A)))),
                          const SizedBox(width: 5),
                          _pill(Text('● ${_hud.coins}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFFFDE047)))),
                          const SizedBox(width: 5),
                          _pill(Text('♥ ${_hud.lives}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: Color(0xFFFB7185)))),
                          const SizedBox(width: 5),
                          _pill(
                            Text('💣 ${_hud.bombs}/${_hud.maxBombs}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Color(0xFFFDBA74))),
                            borderColor: const Color(0x88FB923C),
                          ),
                          if (_hud.hasShield) ...[
                            const SizedBox(width: 5),
                            _pill(
                              const Text('🛡 SHIELD', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Color(0xFF4ADE80))),
                              borderColor: const Color(0xAA4ADE80),
                            ),
                          ],
                          const SizedBox(width: 5),
                          _pill(Row(
                            children: List.generate(
                              3,
                              (i) => Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 1),
                                child: Icon(Icons.star_rounded, size: 14, color: _hud.stars[i] ? const Color(0xFFFDE047) : Colors.white24),
                              ),
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Row(
                    children: [
                      if (widget.save.showFps) ...[
                        _pill(Text('${_hud.fps.round()} FPS', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Color(0xFF7DD3FC)))),
                        const SizedBox(width: 5),
                      ],
                      _pill(Text('${_hud.score}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5))),
                      const SizedBox(width: 5),
                      _pill(
                        Text(
                          isTA ? '${rem.toStringAsFixed(1)}s' : '${_hud.time.toStringAsFixed(1)}s',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 11.5,
                            color: (isTA && rem < 15) ? const Color(0xFFFB7185) : Colors.white,
                          ),
                        ),
                        borderColor: (isTA && rem < 15) ? const Color(0xFFEF4444) : Colors.white24,
                      ),
                      const SizedBox(width: 5),
                      _iconBtn(Icons.refresh_rounded, () => _launchLevel(_hud.levelNum, mode: _hud.mode, wave: _hud.wave)),
                      const SizedBox(width: 5),
                      _iconBtn(Icons.pause_rounded, () {
                        _clearPressStates();
                        _game.pauseGame();
                        setState(() => _screen = _Screen.paused);
                      }),
                    ],
                  ),
                ],
              ),
              if (_hud.accelTime > 0) ...[
                const SizedBox(height: 5),
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xCC062038),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFF38BDF8), width: 1.4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('⚡ ACCELERATOR', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 72,
                          height: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: (_hud.accelTime / 22.0).clamp(0.0, 1.0),
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFEF08A)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('${_hud.accelTime.toStringAsFixed(0)}s', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {double size = 34}) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xBC09172B),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white30),
          ),
          child: Icon(icon, size: size * 0.54, color: Colors.white),
        ),
      );

  Widget _buildTouchControls() {
    final s = widget.save.touchScale;
    final op = widget.save.touchOpacity;
    final accelOn = _hud.accelTime > 0;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Opacity(
          opacity: op,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _MultiTouchDpad(
                  scale: s,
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
                    _padBtn(
                      '▼',
                      46 * s,
                      const Color(0x880F172A),
                      Colors.white38,
                      _btnDownPressed,
                      fontSize: 18 * s,
                      onDown: () {
                        _game.inDown = true;
                        setState(() => _btnDownPressed = true);
                      },
                      onUp: () {
                        _game.inDown = false;
                        setState(() => _btnDownPressed = false);
                      },
                    ),
                    SizedBox(width: 8 * s),
                    _padBtn(
                      '💣\n${_hud.bombs}',
                      52 * s,
                      _hud.bombs > 0 ? const Color(0xCCDC2626) : const Color(0x66334155),
                      _hud.bombs > 0 ? const Color(0xFFFDBA74) : Colors.white24,
                      _btnBombPressed,
                      fontSize: 11 * s,
                      onDown: () {
                        _game.pressBomb();
                        setState(() => _btnBombPressed = true);
                      },
                      onUp: () => setState(() => _btnBombPressed = false),
                    ),
                    SizedBox(width: 8 * s),
                    _padBtn(
                      accelOn ? '⚡\nBOOST' : 'DASH',
                      56 * s,
                      accelOn ? const Color(0xCC0284C7) : const Color(0xB80D9488),
                      accelOn ? const Color(0xFFFEF08A) : const Color(0xFF99F6E4),
                      _btnDashPressed,
                      fontSize: (accelOn ? 9.2 : 10.5) * s,
                      onDown: () {
                        _game.pressDash();
                        setState(() => _btnDashPressed = true);
                      },
                      onUp: () {
                        _game.releaseDash();
                        setState(() => _btnDashPressed = false);
                      },
                    ),
                    SizedBox(width: 10 * s),
                    _padBtn(
                      'JUMP',
                      74 * s,
                      const Color(0xD8F59E0B),
                      const Color(0xFFFEF08A),
                      _btnJumpPressed,
                      fontSize: 13.5 * s,
                      onDown: () {
                        _game.pressJump();
                        setState(() => _btnJumpPressed = true);
                      },
                      onUp: () {
                        _game.releaseJump();
                        setState(() => _btnJumpPressed = false);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _padBtn(
    String label,
    double size,
    Color bg,
    Color border,
    bool pressed, {
    double fontSize = 20,
    required VoidCallback onDown,
    required VoidCallback onUp,
  }) {
    return Listener(
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: AnimatedScale(
        scale: pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 55),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: pressed ? bg.withAlpha(248) : bg,
            shape: BoxShape.circle,
            border: Border.all(color: pressed ? Colors.white : border, width: 2.2),
            boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black45, offset: Offset(0, 4))],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: fontSize, height: 1.05, fontWeight: FontWeight.w900, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _btn3D(
    String label,
    VoidCallback onTap, {
    Color top = const Color(0xFFFEF08A),
    Color bot = const Color(0xFFF59E0B),
    Color fg = const Color(0xFF0F172A),
    double fontSize = 13.0,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bot]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: bot.withAlpha(140), offset: const Offset(0, 3), blurRadius: 8)],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: fg, letterSpacing: 0.4),
        ),
      ),
    );
  }

  Widget _modalShell({
    required String title,
    required double maxWidth,
    required double maxHeight,
    required VoidCallback onClose,
    Widget? headerRight,
    required Widget child,
  }) {
    return Container(
      color: const Color(0xC2061222),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xF50B1D33),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white30, width: 1.4),
              boxShadow: const [BoxShadow(blurRadius: 30, color: Colors.black87)],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A)),
                      ),
                    ),
                    Row(
                      children: [
                        if (headerRight != null) ...[headerRight, const SizedBox(width: 8)],
                        _iconBtn(Icons.close_rounded, onClose, size: 32),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorldMap() {
    final ch = kStoryChapters[_selWorld];
    final theme = kWorldThemes[_selWorld];
    final gotShard = widget.save.shards.contains(_selWorld);
    return _modalShell(
      title: 'Story World Map (100 Stages)',
      maxWidth: 760,
      maxHeight: 350,
      onClose: () => setState(() => _screen = _Screen.title),
      headerRight: TextButton(
        onPressed: () => _showStory('${ch.chapterLabel} · ${ch.title}', ch.intro, () {}),
        child: const Text('STORY', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 30,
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
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: active ? const Color(0xFFFBBF24) : Colors.white12,
                    ),
                    child: Text(
                      '${sh ? "◆ " : ""}W${i + 1} · ${kWorldThemes[i].name.split(" ").first}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: active ? const Color(0xFF0F172A) : Colors.white70),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '${ch.title}  ·  Villains: ${theme.puffName}, ${theme.beetleName}, ${theme.batName}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFFBAE6FD)),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${gotShard ? "◆" : "◇"} ${ch.shardName}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: gotShard ? ch.shardColor : Colors.white54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.55,
              ),
              itemCount: 10,
              itemBuilder: (_, idx) {
                final num = _selWorld * 10 + idx + 1;
                final isBoss = idx == 9;
                final st = widget.save.stars['$num'] ?? 0;
                return GestureDetector(
                  onTap: () => _launchLevel(num, mode: GameMode.story),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: isBoss ? const Color(0x66B91C1C) : Colors.white12,
                      border: Border.all(color: isBoss ? const Color(0xFFFBBF24) : Colors.white24),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${isBoss ? "👑 " : ""}$num', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                        Text(kLevelNames[num - 1], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: Colors.white70)),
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
    );
  }

  // 6 Distinct Playable 3D Characters
  Widget _buildHeroesShop() {
    return _modalShell(
      title: 'Playable Heroes (6 Distinct Characters)',
      maxWidth: 780,
      maxHeight: 330,
      onClose: () => setState(() => _screen = _Screen.title),
      headerRight: _pill(Text('● ${widget.save.coins}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFFFDE047)))),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kPlayableHeroes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final h = kPlayableHeroes[i];
          final owned = widget.save.skins.contains(h.id);
          final active = widget.save.activeSkin == h.id;
          final canAfford = widget.save.coins >= h.cost;
          return GestureDetector(
            onTap: () {
              if (owned) {
                setState(() => widget.save.activeSkin = h.id);
                widget.save.persist();
              } else if (canAfford) {
                setState(() {
                  widget.save.coins -= h.cost;
                  widget.save.skins.add(h.id);
                  widget.save.activeSkin = h.id;
                });
                widget.save.persist();
              }
            },
            child: Container(
              width: 150,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: active ? h.glow.withAlpha(42) : const Color(0xCC0D2340),
                border: Border.all(color: active ? const Color(0xFFFEF08A) : h.glow.withAlpha(110), width: active ? 2.2 : 1.3),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ColorFiltered(
                      colorFilter: h.tint != null
                          ? ColorFilter.mode(h.tint!, BlendMode.srcATop)
                          : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                      child: Image.asset('assets/images/${h.idleAsset}', fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(h.name, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: h.glow)),
                  Text(h.role, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white60)),
                  const SizedBox(height: 4),
                  Text(h.perk, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 9.5, color: Color(0xFFBAE6FD), height: 1.2)),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: active
                          ? const Color(0xFFFDE047)
                          : owned
                              ? const Color(0xFF14B8A6)
                              : canAfford
                                  ? const Color(0xFF2563EB)
                                  : Colors.white12,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      active ? 'EQUIPPED' : owned ? 'SELECT' : '● ${h.cost}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: (active || owned) ? const Color(0xFF071321) : (canAfford ? Colors.white : Colors.white54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingsModal() {
    final s = widget.save;
    return _modalShell(
      title: 'Game Settings',
      maxWidth: 680,
      maxHeight: 345,
      onClose: () => setState(() => _screen = _settingsReturn),
      child: SingleChildScrollView(
        child: Column(
          children: [
            _settingRow(
              'Game Speed',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _segChip('Slow 0.8×', (s.speedScale - 0.8).abs() < 0.05, () => _updateSave(() => s.speedScale = 0.8)),
                  const SizedBox(width: 6),
                  _segChip('Classic 1.0×', (s.speedScale - 1.0).abs() < 0.05, () => _updateSave(() => s.speedScale = 1.0)),
                  const SizedBox(width: 6),
                  _segChip('Brisk 1.2×', (s.speedScale - 1.2).abs() < 0.05, () => _updateSave(() => s.speedScale = 1.2)),
                ],
              ),
            ),
            _settingRow(
              'Difficulty',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _segChip('Relaxed (7♥)', s.difficulty == 0, () => _updateSave(() => s.difficulty = 0)),
                  const SizedBox(width: 6),
                  _segChip('Normal (5♥)', s.difficulty == 1, () => _updateSave(() => s.difficulty = 1)),
                  const SizedBox(width: 6),
                  _segChip('Heroic (3♥)', s.difficulty == 2, () => _updateSave(() => s.difficulty = 2)),
                ],
              ),
            ),
            _settingRow(
              'Touch Button Size',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _segChip('Compact', s.touchScale < 0.92, () => _updateSave(() => s.touchScale = 0.85)),
                  const SizedBox(width: 6),
                  _segChip('Medium', s.touchScale >= 0.92 && s.touchScale <= 1.08, () => _updateSave(() => s.touchScale = 1.0)),
                  const SizedBox(width: 6),
                  _segChip('Large', s.touchScale > 1.08, () => _updateSave(() => s.touchScale = 1.16)),
                ],
              ),
            ),
            _settingRow(
              'Button Opacity (${(s.touchOpacity * 100).round()}%)',
              SizedBox(
                width: 210,
                child: Slider(
                  value: s.touchOpacity,
                  min: 0.4,
                  max: 1.0,
                  activeColor: const Color(0xFFFBBF24),
                  onChanged: (v) => _updateSave(() => s.touchOpacity = v),
                ),
              ),
            ),
            _settingRow(
              'Sound Effects (${s.sfx ? "${(s.sfxVol * 100).round()}%" : "OFF"})',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 150,
                    child: Slider(
                      value: s.sfxVol,
                      min: 0.0,
                      max: 1.0,
                      activeColor: const Color(0xFF38BDF8),
                      onChanged: (v) => _updateSave(() {
                        s.sfxVol = v;
                        widget.audio.sfxVolume = v;
                      }),
                    ),
                  ),
                  Switch(
                    value: s.sfx,
                    activeThumbColor: const Color(0xFF38BDF8),
                    onChanged: (v) => _updateSave(() {
                      s.sfx = v;
                      widget.audio.sfxEnabled = v;
                    }),
                  ),
                ],
              ),
            ),
            _settingRow(
              'Music (${s.music ? "${(s.musicVol * 100).round()}%" : "OFF"})',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 150,
                    child: Slider(
                      value: s.musicVol,
                      min: 0.0,
                      max: 1.0,
                      activeColor: const Color(0xFF4ADE80),
                      onChanged: (v) => _updateSave(() {
                        s.musicVol = v;
                        widget.audio.musicVolume = v;
                        widget.audio.applyMusicVolume();
                      }),
                    ),
                  ),
                  Switch(
                    value: s.music,
                    activeThumbColor: const Color(0xFF4ADE80),
                    onChanged: (v) => _updateSave(() {
                      s.music = v;
                      widget.audio.musicEnabled = v;
                      if (v) {
                        widget.audio.applyMusicVolume();
                      } else {
                        widget.audio.stopMusic();
                      }
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _segChip('Haptics: ${s.haptics ? "ON" : "OFF"}', s.haptics, () => _updateSave(() => s.haptics = !s.haptics)),
                _segChip('Screen Shake: ${s.screenShake ? "ON" : "OFF"}', s.screenShake, () => _updateSave(() => s.screenShake = !s.screenShake)),
                _segChip('Particles: ${s.highParticles ? "HIGH" : "ECO"}', s.highParticles, () => _updateSave(() => s.highParticles = !s.highParticles)),
                _segChip('Show FPS: ${s.showFps ? "ON" : "OFF"}', s.showFps, () => _updateSave(() => s.showFps = !s.showFps)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 210,
              child: _btn3D(
                'RESET PROGRESS',
                _confirmResetProgress,
                top: const Color(0xFFEF4444),
                bot: const Color(0xFF991B1B),
                fg: Colors.white,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _updateSave(VoidCallback fn) {
    setState(fn);
    widget.save.persist();
  }

  Future<void> _confirmResetProgress() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B1D33),
        title: const Text('Reset All Progress?', style: TextStyle(color: Color(0xFFFEF08A), fontWeight: FontWeight.w900)),
        content: const Text('This resets unlocked levels, coins, stars, heroes, and records. Settings stay intact.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('RESET', style: TextStyle(color: Color(0xFFFB7185), fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (yes == true) {
      await widget.save.resetProgress();
      if (mounted) setState(() {});
    }
  }

  Widget _settingRow(String label, Widget control) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white))),
            control,
          ],
        ),
      );

  Widget _segChip(String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: active ? const Color(0xFFFBBF24) : Colors.white12,
            border: Border.all(color: active ? const Color(0xFFFEF08A) : Colors.white24),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: active ? const Color(0xFF071321) : Colors.white),
          ),
        ),
      );

  Widget _buildTrophiesModal() {
    final s = widget.save;
    final totalStars = s.stars.values.fold<int>(0, (a, b) => a + b);
    final items = <(String, String, Color)>[
      ('Sun Shards', '${s.shards.length} / 10', const Color(0xFFFEF08A)),
      ('Sun Stars', '$totalStars / 300', const Color(0xFFFBBF24)),
      ('Chests Opened', '${s.chestsOpened}', const Color(0xFFFB923C)),
      ('Enemies Defeated', '${s.enemiesDefeated}', const Color(0xFFFB7185)),
      ('Bombs Thrown', '${s.bombsThrown}', const Color(0xFFF97316)),
      ('Time Attack Medals', '${s.timeAttackMedals}', const Color(0xFF38BDF8)),
      ('Endless Best Wave', 'Wave ${s.endlessBest}', const Color(0xFF4ADE80)),
      ('Total Score', '${s.totalScore}', const Color(0xFFC4B5FD)),
    ];

    return _modalShell(
      title: 'Trophies & Player Stats',
      maxWidth: 680,
      maxHeight: 300,
      onClose: () => setState(() => _screen = _Screen.title),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.55,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final it = items[i];
          return Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xCC0D2340),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: it.$3.withAlpha(110)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(it.$2, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: it.$3)),
                const SizedBox(height: 3),
                Text(it.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white70)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStoryOverlay() {
    final line = _storyQueue.first;
    return Container(
      color: const Color(0xB807111E),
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
                  width: 92,
                  height: 92,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Image.asset(line.portraitAsset, fit: BoxFit.contain),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_storyMeta.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFFFDE047), letterSpacing: 1)),
                      const SizedBox(height: 2),
                      Text(line.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC))),
                      const SizedBox(height: 4),
                      Text(line.text, style: const TextStyle(fontSize: 13, height: 1.35)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: 82,
                            child: _btn3D(
                              'SKIP',
                              () {
                                final done = _storyDone;
                                setState(() {
                                  _storyQueue.clear();
                                  _storyDone = null;
                                });
                                done?.call();
                              },
                              top: const Color(0x28FFFFFF),
                              bot: const Color(0x18FFFFFF),
                              fg: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 118,
                            child: _btn3D(_storyQueue.length > 1 ? 'NEXT ▸' : 'GO! ▸', _advanceStory, fontSize: 12.5),
                          ),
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
      color: const Color(0xA607111E),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: Container(
          width: 330,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xF50B1D33),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('PAUSED', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
              const SizedBox(height: 12),
              _btn3D('RESUME', () {
                _game.resumeGame();
                setState(() => _screen = _Screen.playing);
                _focusNode.requestFocus();
              }),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _btn3D(
                      'SETTINGS',
                      () => setState(() {
                        _settingsReturn = _Screen.paused;
                        _screen = _Screen.settings;
                      }),
                      top: const Color(0xFF93C5FD),
                      bot: const Color(0xFF2563EB),
                      fg: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn3D(
                      'RESTART',
                      () => _launchLevel(_hud.levelNum, mode: _hud.mode, wave: _hud.wave),
                      top: const Color(0xFF99F6E4),
                      bot: const Color(0xFF14B8A6),
                      fg: const Color(0xFF042F2E),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _btn3D('WORLD MAP', () => setState(() => _screen = _Screen.levels), top: Colors.white24, bot: Colors.white12, fg: Colors.white, fontSize: 11.5),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn3D('MAIN MENU', () => setState(() => _screen = _Screen.title), top: Colors.white24, bot: Colors.white12, fg: Colors.white, fontSize: 11.5),
                  ),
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
    final isEndless = r.mode == GameMode.endless;
    final headline = isEndless
        ? 'WAVE ${_hud.wave} CLEAR!'
        : r.level.isBoss
            ? 'SHARD RECOVERED!'
            : 'STAGE ${r.level.levelNum} CLEAR!';

    return Container(
      color: const Color(0xB007111E),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: Container(
          width: 390,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xF60B1D33),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFBBF24), width: 1.6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(headline, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
              if (r.medalEarned) ...[
                const SizedBox(height: 4),
                _pill(
                  const Text('🏅 TIME ATTACK MEDAL +25 COINS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF38BDF8))),
                  borderColor: const Color(0xFF38BDF8),
                ),
              ],
              const SizedBox(height: 4),
              Text('${"★" * r.stars}${"☆" * (3 - r.stars)}', style: const TextStyle(fontSize: 32, color: Color(0xFFFBBF24))),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('SCORE\n${r.score}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  Text('COINS\n+${r.coins}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFFDE047))),
                  Text('CHESTS\n${r.chests}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFFB923C))),
                  Text('TIME\n${r.time.toStringAsFixed(1)}s', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 12),
              _btn3D(
                isEndless ? 'NEXT WAVE ▸' : 'NEXT LEVEL ▸',
                () => isEndless
                    ? _launchLevel(1, mode: GameMode.endless, wave: _hud.wave + 1)
                    : _launchLevel(r.level.levelNum < 100 ? r.level.levelNum + 1 : 1, mode: r.mode),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _btn3D(
                      'REPLAY',
                      () => _launchLevel(r.level.levelNum, mode: r.mode, wave: _hud.wave),
                      top: const Color(0xFF99F6E4),
                      bot: const Color(0xFF14B8A6),
                      fg: const Color(0xFF042F2E),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn3D('MENU', () => setState(() => _screen = _Screen.title), top: Colors.white24, bot: Colors.white12, fg: Colors.white, fontSize: 12),
                  ),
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
      color: const Color(0xB007111E),
      alignment: Alignment.center,
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xF60B1D33),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFB7185)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('TRY AGAIN!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFFB7185))),
            const SizedBox(height: 4),
            Text(
              _hud.mode == GameMode.endless
                  ? 'Reached Wave ${_hud.wave} · Best: ${_game.save.endlessBest}'
                  : 'Open Silver/Gold chests for Accelerator & Shield!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: Colors.white70),
            ),
            const SizedBox(height: 14),
            _btn3D(
              _hud.mode == GameMode.endless ? 'RETRY RUN' : 'RETRY LEVEL',
              () => _launchLevel(_hud.levelNum, mode: _hud.mode, wave: _hud.mode == GameMode.endless ? 1 : _hud.wave),
            ),
            const SizedBox(height: 8),
            _btn3D('MAIN MENU', () => setState(() => _screen = _Screen.title), top: Colors.white24, bot: Colors.white12, fg: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final String text;
  const _FeatureChip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x8807172A),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white70)),
    );
  }
}

/// Multi-touch slideable Left/Right thumb pad — zero stuck keys when sliding thumb between directions!
class _MultiTouchDpad extends StatefulWidget {
  final double scale;
  final void Function(bool left, bool right) onChanged;
  final bool leftPressed;
  final bool rightPressed;
  const _MultiTouchDpad({
    required this.scale,
    required this.onChanged,
    required this.leftPressed,
    required this.rightPressed,
  });

  @override
  State<_MultiTouchDpad> createState() => _MultiTouchDpadState();
}

class _MultiTouchDpadState extends State<_MultiTouchDpad> {
  final Map<int, Offset> _pointers = {};

  double get _width => 148 * widget.scale;
  double get _height => 68 * widget.scale;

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
      onPointerDown: (e) {
        _pointers[e.pointer] = e.localPosition;
        _emit();
      },
      onPointerMove: (e) {
        _pointers[e.pointer] = e.localPosition;
        _emit();
      },
      onPointerUp: (e) {
        _pointers.remove(e.pointer);
        _emit();
      },
      onPointerCancel: (e) {
        _pointers.remove(e.pointer);
        _emit();
      },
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
        duration: const Duration(milliseconds: 55),
        child: Container(
          width: 64 * widget.scale,
          height: 64 * widget.scale,
          decoration: BoxDecoration(
            color: active ? const Color(0xBB38BDF8) : const Color(0x880F172A),
            shape: BoxShape.circle,
            border: Border.all(color: active ? Colors.white : Colors.white38, width: 2.2),
            boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black45, offset: Offset(0, 4))],
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontSize: 21 * widget.scale, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
      );
}
