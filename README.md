# Solara Hop

A vibrant **2.5D story platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **3D-rendered studio artwork**, **100 unique story levels across 10 worlds**, **10 escalating Boss Titan arenas**, and **real WAV SFX + soundtrack**.

## Download Android APK

**[Download SolaraHop.apk (50.9 MB · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## Features
- **Story Mode — *The Dawn of Solaria*:** 10 chapters with illustrated 3D portraits (**Sol**, **Luma**, and realm **Boss Titans**). Recover all 10 Sun Shards across Levels 1–100 to restore the Grand Solar Crown!
- **100 Unique, Tested Levels (10 Worlds × 10 Stages):** Verdant Meadow, Amber Canyon, Crystal Grotto, Frost Peak (slick ice physics), Cloud Citadel, Mossy Ruins, Coral Atoll (buoyant low-gravity hops), Clockwork Foundry, Magma Forge, and Astral Summit — culminating in 10 unique **Boss Arenas** (Levels 10, 20, …, 100).
- **3D-Rendered Assets:** High-res transparent cutouts for Sol (idle/run/jump), Luma, Puff-Chomp, Iron-Shell beetle, Shade-Wing bat, Boss Titan, golden `?` prize block, and 10 biome-graded floating-castle panoramas.
- **Crisp Platformer Mechanics:** Coyote time, jump buffer, variable jump height, double jump, blazing **Air-Dash**, **Solar Slam** shockwave dive, **Combo Chain → x5+ Solar Fever** (auto coin magnet, speed aura, 2× score), 5 outfits, checkpoints, springs, moving lifts, crumbling ledges, and persistent `SharedPreferences` saves.
- **Native Audio:** Real 44.1 kHz WAV sound effects and looping upbeat soundtrack via `audioplayers`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
