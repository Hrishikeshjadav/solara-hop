# Hari's Mario (v3.2.0)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **classic Mario walk + permanent SPRINT + Hyper Accelerator Boots**, **Wall-Slide & Wall-Jump climbing**, **forgiving pipe/tunnel jumping**, **Solar Bombs & Turbo Dash-Bomb throws**, **8 original 3D playable heroes** (*zero reused villains!*), **10/10 completely unique 3D biome panoramas**, **3 game modes**, **100 unique story levels**, **distinct Loading / Welcome / Menu / Pause screens**, **full Settings menu**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.2.0 APK (SolaraHop.apk · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's New in v3.2.0
- **8 Original 3D Playable Heroes (Zero Villains Reused!):**
  - **Hari** *(free)* — Sky Adventurer, snappy Mario jump & 3 Solar Bombs
  - **Blaze Fox** — Ember Runner, fast sprint + 5 Solar Bombs
  - **Terra Frog** *(new!)* — Forest Explorer, super bouncy jump + 4 Bombs
  - **Volt Cat** *(new!)* — Lightning Acrobat, top speed + quick air-dash + 4 Bombs
  - **Frost Cub** — Crystal Knight, free Aether Shield + 4 Bombs
  - **Ember Dragon** *(new!)* — Sky Drake, floaty wings + 6 Solar Bombs
  - **Luma** — Star Guardian, floaty glide + quick air-dash + 4 Bombs
  - **Nova Paladin** *(new!)* — Cosmic Champion, Aether Shield + 6 Solar Bombs + Solar Aura
- **10/10 Completely Unique 3D Biome Panoramas:** Every world has its own dedicated Pixar/Nintendo-tier 3D panorama — **Verdant Meadow**, **Amber Canyon**, **Crystal Grotto**, **Frost Peak**, **Cloud Citadel**, **Mossy Ruins**, **Coral Atoll**, **Clockwork Foundry**, **Magma Forge**, and **Astral Summit**!
- **Permanent Sprint + Wall-Jump Climbing + Crisp L/R Control:**
  - **Normal Walk:** `220 px/s` (symmetric Left & Right with tight air-steering: `900` air accel, `1500` air turn-brake!)
  - **Hold `RUN / SPRINT` anytime:** Classic Mario Sprint (`220 → 310 px/s`) + extra running jump height!
  - **Accelerator Boots (from Silver/Gold Chests):** Hyper Sprint (`→ 375 px/s`) with lightning aura & coin magnet!
  - **Wall-Slide & Wall-Jump:** Push into any tall wall/pipe to slide slowly, press `JUMP` to kick cleanly up & away — plus **20 px pipe/ledge lip hop** so climbing never snags!
- **Distinct, Calmer Screens:** Loading (`bg_0` Meadow), Welcome `Developer: HRISHIKESH` (`bg_4` Cloud Citadel + 5-hero lineup), Main Menu (`bg_9` Astral Summit), Pause (`bg_pause` Midnight Aurora).

## Adding Even More Custom 3D Characters
All playable sprites live as transparent PNGs inside `assets/images/`. You can design matching 3D characters for free using **Blender**, **Meshy / Tripo (free tier)**, **Mixamo**, **Kenney.nl (CC0)**, or **OpenGameArt.org**, export transparent PNG cutouts, and register them in `kPlayableHeroes` inside `lib/themes.dart`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
