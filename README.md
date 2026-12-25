# Hari's Mario (v3.6.0)

**Developer: HRISHIKESH**

A production-level **2.5D platformer for Android**, built natively with **Flutter 3.50 + Flame 1.38 + Dart + Gradle** — featuring **5 completely unique 3D UI screen backdrops** (Loading, Welcome, Main Menu, Pause & Menus — zero biome reuse!), **10 unique biome Final Bosses with distinct crowns/halos/wings & signature attack powers**, **10 biome-signature Super Mario level architectures**, **escalating level lengths & 6+ brand-new biome obstacles**, **true non-stop Endless Sky Run (Score, Kills, Best Records & seamless shifting waves)**, **working abilities & articulated running leg animations for ALL 8 original 3D heroes**, **10/10 unique 3D biome panoramas**, and **real 44.1 kHz WAV audio**.

## Download Android APK

**[Download Hari's Mario v3.6.0 APK (SolaraHop.apk · Android 7.0–16 · Offline)](https://github.com/Hrishikeshjadav/solara-hop/raw/main/SolaraHop.apk)**

- Or open the file page on GitHub: [SolaraHop.apk on GitHub](https://github.com/Hrishikeshjadav/solara-hop/blob/main/SolaraHop.apk)
- Native ABIs included: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Install tip:** Tap the downloaded `SolaraHop.apk` on Android and allow *Install unknown apps* once for your browser or Files app. Works **100% offline**.

## What's New in v3.6.0
- **5 Completely Unique 3D Non-Biome Screen Backdrops** (no screen ever reuses `bg_0..bg_9`!):
  - **Loading Screen (`bg_loading.jpg`):** Golden floating sun-portal gateway in dawn clouds
  - **Welcome Screen (`bg_welcome.jpg`):** Celebratory golden-hour marble sky-terrace amphitheater with lanterns & rainbow (featuring `Developer: HRISHIKESH`)
  - **Main Menu Hub (`bg_menu.jpg`):** Cozy twilight adventurer's sky-harbor with moored wooden airship
  - **Pause Screen (`bg_pause.jpg`):** Upgraded 3D serene moonlit crystal fountain sanctuary with aurora ribbons
  - **Modes / World Map / Heroes / Settings / Trophies (`bg_modal.jpg`):** Royal celestial observatory & brass astrolabe map hall
- **10 Unique Final Bosses — Distinct Visuals & Unique Attack Power Per Biome!** (every boss shows its canonical name + power badge above its HP bar!):
  - **W1 Grove Titan:** Emerald leaf crown · **STOMP QUAKE** (green landing shockwaves)
  - **W2 Canyon Titan:** Golden desert horns · **DUNE CHARGE** (fast horizontal dash rush)
  - **W3 Crystal Warden:** Orbiting cyan prism spikes · **PRISM SHARDS** (twin diamond shots)
  - **W4 Yeti Sentinel:** Frost glacier crown · **FROST WAVE** (icy floor shockwaves)
  - **W5 Storm Colossus:** Lightning halo · **SKY BOLT** (telegraphed vertical lightning strike)
  - **W6 Ruin Guardian:** Ancient jade rune crest · **VINE QUAKE** (fast double-slam shockwaves)
  - **W7 Tide Crusher:** Coral pearl crest · **BUBBLE VOLLEY** (bouncing coral water orbs)
  - **W8 Clockwork Rex:** Giant rotating brass gear halo · **GEAR TOSS** (rolling spinning cogwheel)
  - **W9 Inferno Lord:** Blazing volcanic horns & ember ring · **MAGMA ORBS** (bouncing lava fireballs)
  - **W10 Eclipse Sovereign:** Golden-violet eclipse halo & cosmic wings · **ECLIPSE NOVA** (starlight spread + Sky Bolt + shockwave!)
- **Physics, Hero Abilities, Articulated Leg Animations & Endless Mode** from v3.5.0 kept intact!

## What's New in v3.5.0
- **Real Articulated Running & Jumping Leg Animations for ALL 6 Bipedal 3D Heroes:** Blaze Fox, Terra Frog, Volt Cat, Frost Cub, Ember Dragon & Nova Paladin now swing alternating legs with hip rotation, foot lift, mid-air kick poses, skid braces & wall-slide tucks — while Hari keeps his 3 native 3D poses and Luma floats gracefully! (Core 3D artwork unchanged!)
- **ALL 8 Hero Abilities Working & Clearly Labeled:**
  - **Hari:** Snappy Mario jump & 3 Bombs
  - **Blaze Fox:** Faster sprint ramp + **+22% bigger Solar Bomb blast radius** (5 Bombs)
  - **Terra Frog:** Super bouncy jump, **higher double-jump & spring bounce** (4 Bombs)
  - **Volt Cat:** Top speed + **Quick Air-Dash** (press `RUN` mid-air! 4 Bombs)
  - **Frost Cub:** Starting Aether Shield + **full ice traction on Frost Peak** (4 Bombs)
  - **Ember Dragon:** **Hold `JUMP` to glide smoothly** on wings (6 Bombs)
  - **Luma:** **Hold `JUMP` to glide** + **Quick Air-Dash** (press `RUN` mid-air! 4 Bombs)
  - **Nova Paladin:** Starting Shield + **always-on Solar Aura** (golden pulse ring, `150 px` coin magnet & `+20%` bomb radius! 6 Bombs)
- **Escalating Level Length & True Per-Stage Variation Across All 10 Biomes:**
  - Levels now grow smoothly from **6 chunks (`W1-1`) up to 13 chunks (`W10-9`, over 2× longer!)**.
  - Every stage inside a biome opens with a **different** signature obstacle and avoids repeats until the whole pool is cycled.
  - Added **6 brand-new biome obstacles**: `pipe_gauntlet`, `spike_gauntlet`, `bomb_vault` (cracked stone chamber hiding a Royal Gold Chest!), `lift_bridge`, `crumble_stairs`, and `double_firebar` (twin counter-rotating Firebars!).
- **True Non-Stop Endless Sky Run:**
  - Clearing a wave now rolls **seamlessly** right into the next wave in a **new biome** with a `+1000` Wave Bonus and live **Wave · Score · Kills (KO) · Best Score · Best Kills** tracking persisted across sessions!
- **Core Mario Physics & Graphics Kept 100% Unchanged** (exact same feel you loved in v3.4.1!).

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
