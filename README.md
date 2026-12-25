# Hari's Mario (v3.0.0)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **proper calm Mario-style physics**, **Treasure Chests with Accelerator Boots**, **Solar Bombs & Turbo Dash-Bomb throws**, **6 distinct playable 3D characters**, **10 biome-themed villain crews**, **3 game modes**, **100 unique story levels**, **full Settings menu**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.0.0 APK (SolaraHop.apk · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's New in v3.0.0
- **Loading Screen → Stylish Welcome Screen:** Prominent gleaming **`Developer: HRISHIKESH`** crest before entering the Main Menu Hub.
- **Refined Mario Physics (Zero Runaway Speed):** Calm walk speed (`155 px/s`), weighted acceleration, crisp turn braking, predictable jump arc, and strict speed cap.
- **Accelerator Boots Skill (Found in Silver & Gold Chests):** Smooth cubic ease-in sprint (`155 → 262 px/s`) while holding `BOOST`/`DASH`, accompanied by lightning aura and coin magnet.
- **Solar Bombs & Turbo Dash-Bomb:** Throw bouncing parabolic bombs (`BOMB` button or Dash + Bomb combo) to defeat enemies, blast cracked `'K'` stone walls & `'C'` crates, pop open chests, and damage Boss Titans.
- **3 Treasure Chest Tiers:** Wooden (`+15 coins, +1 bomb`), Silver (`+30 coins, +2 bombs, Shield, Accelerator Boots`), and Royal Golden Chests (`+60 coins, full bombs, Shield, long Accelerator Boots`).
- **6 Distinct Playable 3D Characters:** **Hari**, **Luma** (glide), **Shroomie** (5 bombs), **Iron Horn** (start shield), **Night Wing** (fast dash), and **Mini Titan** (shield + 6 bombs).
- **10 Biome Villain Crews & Scenery Props:** Every realm features custom-named/tinted enemies, boss auras, and unique props (trees, cactus, crystals, pines, pillars, vines, coral, spinning gears, embers, stars).
- **3 Game Modes:** **Story Mode** (100 levels & 10 bosses), **Time Attack** (countdown & medals), and **Endless Sky Run** (infinite escalating waves).
- **Comprehensive Settings & Trophies:** Adjust Game Speed (`0.8× / 1.0× / 1.2×`), Difficulty (`Relaxed / Normal / Heroic`), Touch Button Size & Opacity, SFX/Music toggles + volume sliders, Haptics, Screen Shake, High/Eco Particles, Show FPS, and Reset Progress.

## Adding Even More Custom 3D Characters
All playable sprites live as transparent PNGs inside `assets/images/`. You can design matching 3D characters for free using **Blender**, **Meshy / Tripo (free tier)**, **Mixamo**, **Kenney.nl (CC0)**, or **OpenGameArt.org**, export transparent PNG cutouts, and register them in `kPlayableHeroes` inside `lib/themes.dart`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
