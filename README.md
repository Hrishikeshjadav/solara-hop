# Hari's Mario (v3.4.1)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **10 biome-signature Super Mario level architectures**, **underground cave roofs & molten lava pits**, **spinning Firebar hazards**, **ascending 4-step victory staircases**, **sharper Mario jump physics (apex hang, variable short-tap release, 16 px ceiling corner correction)**, **glued moving lifts**, **Wall-Slide & Wall-Jump climbing**, **Solar Bombs**, **8 original 3D playable heroes**, **all 10/10 unique 3D biome panoramas**, **3 game modes**, **100 unique story levels**, **distinct Loading / Welcome / Menu / Pause screens**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.4.1 APK (SolaraHop.apk · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's Fixed in v3.4.1
- **FIXED Magma Forge (W9, L81–L90) & Astral Summit (W10, L91–L100) Not Loading / Blank Frame Crash:** Found and fixed **4 fatal `ui.Gradient.radial` calls** that passed 3 colors without `colorStops`, throwing `Invalid argument(s)` inside `render()` on every single frame:
  - Magma Forge `ember` prop glow (crashed every W9 level!)
  - Astral Summit `star` prop glow (crashed every W10 level!)
  - Spinning Firebar chain orbs (crashed whenever visible in W8, W9 & W10!)
  - Terra Frog lantern glow (crashed whenever playing as Terra Frog!)
- **FIXED 10 Boss Arena Placement Overlaps (`L60`, `L70`, `L80`, `L100`):** Ensured Bosses, props, and coins never spawn inside pillars or cracked crates.
- **FIXED Lava Pit Death Timing (W9 Magma):** Touching the glowing molten lava surface now triggers a fiery splash & instant hazard death instead of falling below the lava first.
- **Verified with Full Headless Render & Geometry Test Suite:** All 100 levels × all 8 playable heroes now load, simulate, and render to canvas with zero errors!

## What's New in v3.4.0
- **10 Completely Distinct Biome Level Archetypes (Zero Generic Cookie-Cutter Patterns!):** Every world now teaches its own signature Mario set-pieces right from Beat 1:
  - **W1 Meadow:** Ascending 1-2-3 pipe trios, block arches, stair bridges & springs
  - **W2 Amber Canyon:** Desert pyramids, dune crumble bridges, bomb caches & canyon lifts
  - **W3 Crystal Grotto:** **True underground cave roofs**, low crystal tunnels & vertical spring shafts
  - **W4 Frost Peak:** Slippery ice runways, glacier peaks & mid-air crate climbs
  - **W5 Cloud Citadel:** True **floating sky-islands** (open air below!), vertical lifts & spring chains
  - **W6 Mossy Ruins:** Tall **wall-jump temple towers** topped with Gold Chests & ruin courtyards
  - **W7 Coral Atoll:** Island-hopping coral reefs, bouncy spring chains & sky decks
  - **W8 Clockwork Foundry:** Conveyor lifts, **spinning Firebar gears** & factory stacks
  - **W9 Magma Forge:** **Castle roofs, bubbling molten lava pits**, crumbling stone bridges & spinning Firebars
  - **W10 Astral Summit:** Grand finale medley mixing every biome mechanic & boss arena Firebars
- **Iconic Mario Ending Staircase & Unique Boss Arenas:** Every level culminates in a 4-step ascending victory staircase into the goal portal, and all 10 Boss Arenas feature unique ceilings, moving battle lifts, wall-jump pillars, crumbling ledges, or spinning Firebars.
- **Sharper Super Mario Physics:** Tuned asymmetric jump gravity (`rise 1100`, **`apex hang 740`** for precision mid-air control, **variable short-tap cut `2350`**, **`fall 1540`**), **16 px ceiling corner correction** (smoothly slides past block corners when jumping up!), juicy `1.24×0.78` landing squash, **glued moving lift riding** (player inherits lift displacement smoothly), and warning-flashing crumbling blocks.
- **Endless Sky Run Fixed Across All 10 Biomes:** Now cycles properly through all 10 unique worlds instead of repeating early palettes.
- **Biome-Specific Tile Surface Art:** Grass tufts (W1/W6), sandstone stripes (W2), diagonal ice sheen (W4), brass rivets (W8), molten basalt veins (W9), and astral gold trim (W10).

## Adding Even More Custom 3D Characters
All playable sprites live as transparent PNGs inside `assets/images/`. You can design matching 3D characters for free using **Blender**, **Meshy / Tripo (free tier)**, **Mixamo**, **Kenney.nl (CC0)**, or **OpenGameArt.org**, export transparent PNG cutouts, and register them in `kPlayableHeroes` inside `lib/themes.dart`.

## Build From Source
```bash
flutter pub get
flutter test
flutter build apk --release
```
