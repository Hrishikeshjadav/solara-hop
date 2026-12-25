# Hari's Mario (v3.1.0)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **snappy Mario-style physics**, **forgiving pipe/tunnel jumping**, **Treasure Chests with Accelerator Boots**, **Solar Bombs & Turbo Dash-Bomb throws**, **4 original 3D playable heroes** (*zero reused villains!*), **10 biome-themed villain crews**, **3 game modes**, **100 unique story levels**, **distinct Loading / Welcome / Menu / Pause screens**, **full Settings menu**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.1.0 APK (SolaraHop.apk · 53.5 MB · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's New in v3.1.0
- **2 Brand-New Original 3D Heroes (Zero Villains Reused as Heroes!):** **Hari**, **Blaze Fox** *(fast sprint + 5 Solar Bombs)*, **Frost Cub** *(crystal armor + free Aether Shield + 4 Bombs)*, and **Luma** *(floaty glide + quick air-dash)*.
- **Snappy Speed & Fixed Pipe/Tunnel Jumping:** Raised walk speed (`155 → 225 px/s`, Accelerator Boots `→ 335 px/s`), fixed the 120 Hz jump-cut bug with smooth variable gravity, boosted jump height (`-685`), and added **16 px pipe-lip corner forgiveness** + `0.16s` coyote time / `0.18s` jump buffer.
- **Distinct, Calmer Screens:**
  - **Loading:** Verdant Meadow 3D (`bg_0.jpg`)
  - **Welcome (`Developer: HRISHIKESH`):** Amber Canyon 3D (`bg_1.jpg`) + **Hari / Blaze Fox / Frost Cub** hero trio
  - **Main Menu Hub:** Crystal Grotto 3D waterfall (`bg_2.jpg`)
  - **Pause:** Calm Midnight Aurora sky (`bg_pause.jpg`)
- **All v3.0 Features Included:** Accelerator Boots chests (Wood / Silver / Gold), Solar Bombs & Dash-Bomb Turbo Throw, cracked `'K'` bombable stone walls, 3 Game Modes (Story 100 / Time Attack / Endless Sky Run), 10 biome villain crews & custom scenery props, full Settings & Trophies.

## Adding Even More Custom 3D Characters
All playable sprites live as transparent PNGs inside `assets/images/`. You can design matching 3D characters for free using **Blender**, **Meshy / Tripo (free tier)**, **Mixamo**, **Kenney.nl (CC0)**, or **OpenGameArt.org**, export transparent PNG cutouts, and register them in `kPlayableHeroes` inside `lib/themes.dart`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
