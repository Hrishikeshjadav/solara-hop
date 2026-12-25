# Hari's Mario (v3.3.0)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **calm, precise Mario walk + smooth SPRINT + Hyper Accelerator Boots**, **Wall-Slide & Wall-Jump climbing**, **forgiving pipe/tunnel jumping**, **Solar Bombs & Turbo Bomb throws**, **8 original 3D playable heroes with lively animated rigs & unique trails**, **all 10/10 preloaded 3D biome panoramas**, **3 game modes**, **100 unique story levels**, **distinct Loading / Welcome / Menu / Pause screens**, **full Settings menu**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.3.0 APK (SolaraHop.apk · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's Fixed in v3.3.0
- **All 10/10 Biomes Preloaded (Including W9 Magma Forge & W10 Astral Summit):** Fixed lazy-loading fallback where Worlds 6–10 weren't preloaded at startup, and added a subtle atmospheric contrast veil so foreground tiles, enemies, coins & chests pop crisply in every realm.
- **Fixed Runaway Left/Right Speed & Rocket Launch Bug:**
  - Removed the bug where holding `RUN / SPRINT` also triggered an explosive `395 px/s` dash launch!
  - Calibrated **Normal Walk** to a calm, exact **`148 px/s`** (`460 px/s²` progressive accel, `980 px/s²` stop brake, `1380 px/s²` turn brake) so quick taps nudge smoothly.
  - Holding **`RUN / SPRINT`** smoothly eases **`148 → 235 px/s`** (`→ 285 px/s` with Accelerator Boots from chests), and clamped the physics accumulator (`step * 5`) so dropped frames never teleport you.
- **Lively Non-Sticker Animation Rig for All 8 Heroes:** Real `Matrix4` forward-lean shear/skew, jump rise/apex/fall stretch, juicy landing squash, turn-skid lean-back, wall-slide cling, classic death tumble, plus **unique living FX per hero** (Ember Dragon flapping wings, Terra Frog glowing lantern firefly, Volt Cat electric boot arcs, Blaze Fox ember wisps, Frost Cub orbiting ice flakes, Nova Paladin flowing starry cape, Luma orbiting mini-stars!).
- **Grounded Chests & Boss Realm Badges:** Snapped every treasure chest onto solid ground (zero floating chests!) and added biome Boss names above HP bars.

## Adding Even More Custom 3D Characters
All playable sprites live as transparent PNGs inside `assets/images/`. You can design matching 3D characters for free using **Blender**, **Meshy / Tripo (free tier)**, **Mixamo**, **Kenney.nl (CC0)**, or **OpenGameArt.org**, export transparent PNG cutouts, and register them in `kPlayableHeroes` inside `lib/themes.dart`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
