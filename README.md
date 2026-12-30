<div align="center">

# Cramp Runner 3D

**A tongue-in-cheek 3D hoverboard obby built in Godot 4.7.2 with 100% procedural geometry, textures, shaders, and audio — zero external 3D or image assets.**

[![Godot Engine](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=flat-square&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/Language-GDScript-355570?style=flat-square)](https://docs.godotengine.org/)
[![Renderer](https://img.shields.io/badge/Renderer-gl__compatibility-E05D44?style=flat-square)](https://docs.godotengine.org/)
[![License](https://img.shields.io/badge/License-MIT-2EA44F?style=flat-square)](./LICENSE)

[Features](#features) · [Architecture](#architecture) · [Controls](#controls) · [Engineering Notes](#engineering-notes) · [Run Locally](#getting-started)

</div>

---

## Overview

Cramp Runner 3D puts the player on a sculpted winged hoverboard racing across cracked charcoal islands, neon-pink bridge slopes, and cyan-mist boost ramps suspended over a wavy crimson sea. Designed from the ground up to run smoothly on integrated GPUs (tested on AMD Radeon Graphics under OpenGL 3.3 Core Profile Compatibility), every mesh, normal map, surface texture, particle puff, UI silhouette, and sound effect is generated at runtime from compact GDScript and GLSL code.

## Features

- **Sculpted Procedural Hoverboard (`scripts/pad_mesh_builder.gd`):** `@tool` mesh builder producing a watertight 2-surface hourglass `ArrayMesh` with planar top-down UVs, `256×256` quilted cotton albedo/normal/roughness textures, drooping curved wings, and a glowing pink hover rim skirt.
- **Tuned Hoverboard Controller (`scripts/player.gd`):** Exponential ground smoothing, mid-air drag, coyote time (`0.15 s`), jump buffering (`0.12 s`), ±22° drift banking, sinusoidal hover bob, 5-segment trailing string animation, 360° flip tween + FOV pulse on boost, speed mist trail above `15.0 m/s`, camera shake, and post-respawn invulnerability pulse.
- **Obstacle Course & Progression (`scenes/main.tscn`, `scripts/main.gd`, `scripts/boost_ramp.gd`):** Curved dark-charcoal track inside a `128 m` crimson cylinder arena featuring 2 cyan-mist boost ramps (`16.0 m` and `17.0 m` gaps), 6 cracked islands (including a `+1.0 m` step-up jump), a sloped pink glow bridge, 3 checkpoints with pink→cyan ring indicators, and a `FINISH` portal.
- **Lightweight Liquid Shader (`shaders/red_liquid.gdshader`):** Spatial shader for `gl_compatibility` with strictly bounded vertex sine-wave displacement (`±0.18 m`), Fresnel sheen, and animated UV shimmer.
- **Atmospheric Props, Pickups & Guides (`scripts/collectible.gd`, `scripts/npc_guide.gd`):** `MultiMeshInstance3D` coral pillars (`24` pillars, `72` rib rings) and `30` floating translucent spheres, `36` rising liquid bubbles, `28` spinning red/blue blood-cell pickups (`+25` / `+50`, including parabolic arcs over both boost ramps), and 2 low-poly NPC guides with proximity-faded billboard dialogue (`≤ 22.0 m`).
- **HUD, Wipeout Overlay & Audio (`scripts/hud.gd`, `scripts/pad_silhouette.gd`, `scripts/audio_manager.gd`):** Score/checkpoint/bonus/malus counters, run timer, tilted `BONUS!` / `MALUS!` toast popups, a custom `_draw()` winged pad wipeout flash, and an autoloaded pool of 4 `AudioStreamPlayer` nodes playing 6 startup-synthesized `AudioStreamWAV` clips.

## Controls

Exact bindings from `project.godot` `[input]`:

| Action | Keys | Effect |
| --- | --- | --- |
| `move_forward` | `W` / `Up` | Accelerate forward along board heading |
| `move_back` | `S` / `Down` | Reverse / brake |
| `move_left` | `A` / `Left` | Steer left (yaw + bank) |
| `move_right` | `D` / `Right` | Steer right (yaw + bank) |
| `jump` | `Space` | Jump (coyote time + jump buffer) |
| `restart` | `R` | Respawn at active checkpoint (reload after victory) |
| `mute` | `M` | Toggle master audio bus mute |

---

## Engineering Notes

<details>
<summary><b>Procedural Hoverboard (<code>PadMeshBuilder</code>) — Geometry, Triangles &amp; Texture RAM</b></summary>

`scripts/pad_mesh_builder.gd` (`@tool class_name PadMeshBuilder extends Node3D`) generates the board parametrically over `u ∈ [-1, 1]`, `z = u * half_length` (`half_length = 1.05 m`, total length `2.10 m`):

```gdscript
func _pad_half_width(u: float) -> float:
    var uc: float = clampf(u, -1.0, 1.0)
    return maxf(0.008, sqrt(maxf(0.0, 1.0 - pow(uc, 4.0))) * (max_half_width - waist_pinch * exp(-pow(uc / 0.42, 2.0))))
```

- **Watertight 2-Surface `ArrayMesh`:** Built via `SurfaceTool` with explicit CW front-face winding (`generate_normals()` + `generate_tangents()` on Surface 0 for tangent-space normal mapping; Surface 1 wraps bottom cushion, side edges, and tip caps). Thickness tapers from `0.095 m` (`top_center_y = 0.060`, `bot_center_y = -0.035`) to `0.025 m` at the seam (`edge_half_height = ±0.0125`).
- **Default Triangle Breakdown (`len_segs = 24`, `rad_segs = 20`, wing `12×6`, rim `side_segs = 24`):**

| Mesh Part | Triangles | Notes |
| --- | ---: | --- |
| `PadBody` Surface 0 (top shell) | `960` | Planar top-down UVs `[0..1]`, normal-mapped |
| `PadBody` Surface 1 (bottom + edges + caps) | `1,136` | `960` bottom + `96` side wrap + `80` tip caps |
| `LeftWing` + `RightWing` | `624` | `312` each (`144` top + `144` bottom + `24` rim), `8°` droop |
| `HoverGlowRim` | `100` | `50`-point closed contour loop (`cull_mode = DISABLED`) |
| **Total** | **`2,820`** | Rebuilt live in Editor when `@export_range` props change |

- **Procedural Texture RAM Footprint (`0 KiB` on disk):**
  - `256×256` `RGBA8` albedo (`#F0E8EC` cotton base, cyan quilted oval, pink leak channels & rim dots): **`256.0 KiB`**
  - `256×256` `RGB8` finite-difference normal map (`normal_scale = 1.35`, `normal_strength = 3.2`): **`192.0 KiB`**
  - `256×256` `L8` roughness map (`0.88` cotton center, `0.50` pressed seams): **`64.0 KiB`**
  - `64×8` `RGBA8` wing pink-edge gradient (`wing_pink_rim = true`): **`2.0 KiB`**
  - **Total raw texture memory:** **`514.0 KiB` (`526,336` bytes)**

</details>

<details>
<summary><b>Physics Constants, Jump Kinematics &amp; Safe Track Gap Budgets</b></summary>

Exact constants exported in `scripts/player.gd` (`SPEED = 14.0`, `ACCEL = 10.0`, `AIR_DRAG = 0.8`, `TURN_SPEED = 2.8`, `GRAVITY = 28.0`, `JUMP_VELOCITY = 11.5`, `BOOST_VELOCITY = 18.0`, `BOOST_FORWARD = 20.0`, `COYOTE_TIME = 0.15`, `JUMP_BUFFER = 0.12`, `FLIP_DURATION = 0.95`, `MAX_BANK_ANGLE = deg_to_rad(22.0)`):

| Jump Type | Air Time | Apex Height | Theoretical Max Reach | Actual Course Gaps |
| --- | ---: | ---: | ---: | --- |
| Flat jump (`v_y = 11.5`, `v_h = 14.0`) | `0.821 s` | `2.36 m` @ `0.41 s` | `11.50 m` (`13.60 m` w/ coyote*) | `5.6 – 6.0 m` (spec: `5.0 – 7.5 m`) |
| Step-up (`+1.0 m` elevation) | `0.723 s` | `2.36 m` @ `0.41 s` | `10.12 m` | `5.0 m` (spec: `≤ 6.0 m`) |
| Boost ramp (`v_y = 18.0`, `v_h = 20.0`) | `1.286 s` | `5.79 m` @ `0.64 s` | `25.71 m` ideal / `22.82 m` w/ drag | `16.0 m` & `17.0 m` (spec: `14.0 – 18.0 m`) |

<sub>*`11.50 + 14.0 × 0.15 = 13.60 m` computed directly from `player.gd` constants (`GAME_SPEC.md` records `13.20 m`). Boost arc pickups follow `y(t) = y₀ + 18.0t - 14.0t²` for `t ∈ [0.2, 0.4, 0.6, 0.8, 1.0]` at `17.5 m/s` effective forward speed.</sub>

</details>

<details>
<summary><b>Collision Layer Matrix (<code>project.godot</code>)</b></summary>

| Layer | Bitmask | Name | Assigned Nodes |
| --- | ---: | --- | --- |
| Layer 1 | `1` | `World` | `StartPlatform`, `CrackedIslands`, `PinkGlowPads`, `SolidSegments`, `BoostRamp/RampBody` |
| Layer 2 | `2` | `Player` | `Player` (`CharacterBody3D`, mask `1`) |
| Layer 3 | `4` | `Hazard` | `Arena/HazardArea` (`Area3D`, mask `2`, `300×1×300` centered at `Y = -2.1`) |
| Layer 4 | `8` | `Trigger` | `BoostRamps`, `Checkpoints`, `FinishPortal`, `Collectibles` (all mask `2`) |

</details>

<details>
<summary><b>Lightweight Rendering &amp; Procedural Audio Budgets</b></summary>

- **Liquid Shader (`shaders/red_liquid.gdshader`):** `PlaneMesh(260×260, 32×32)` at `Y = -2.0` using 3 trig waves weighted `0.45 + 0.35 + 0.20 = 1.0` so peak amplitude stays strictly within `±0.18 m` (crest `≤ Y = -1.82`), keeping clear vertical separation below `HazardArea`'s top face (`Y = -1.6`). Uses single-pass Fresnel + animated UV shimmer with zero texture lookups.
- **Instancing & Particle Caps:** `CoralPillars` (`24` pillars + `72` rib rings) draw in **2** `MultiMeshInstance3D` calls; `FloatingCells` (`30` translucent spheres) draw in **1** call; `CyanMist` (`24`), `SpeedTrail` (`20`), and `RedLiquidBubbles` (`36`) stay lightweight for integrated GPUs.
- **Procedural Audio (`scripts/audio_manager.gd`):** Pre-bakes 6 mono 16-bit `22050 Hz` `AudioStreamWAV` clips once in `_ready()` into a **4-player pool** (`0 KiB` on disk, **`77.52 KiB` / `79,380` bytes** total PCM):

| Clip | Duration | Samples | PCM Size |
| --- | ---: | ---: | ---: |
| `jump` | `0.16 s` | `3,528` | `6.89 KiB` |
| `boost` | `0.28 s` | `6,174` | `12.06 KiB` |
| `collect` | `0.14 s` | `3,087` | `6.03 KiB` |
| `checkpoint` | `0.24 s` | `5,292` | `10.34 KiB` |
| `malus` | `0.38 s` | `8,379` | `16.37 KiB` |
| `victory` | `0.60 s` | `13,230` | `25.84 KiB` |
| **Total** | **`1.80 s`** | **`39,690`** | **`77.52 KiB`** |

</details>

---

## Architecture

```mermaid
flowchart LR
  Main["Main (main.gd)"] --> Player["Player (player.gd)"]
  Player --> Pad["PadMeshBuilder (pad_mesh_builder.gd)"]
  Main --> Track["Track (Start, CrackedIslands, PinkGlowPads, SolidSegments)"]
  Track --> Ramps["BoostRamps (boost_ramp.gd)"]
  Main --> Arena["Arena (ArenaWall, RedLiquidFloor shader, HazardArea, Bubbles)"]
  Main --> Props["Props (MultiMesh CoralPillars & FloatingCells)"]
  Main --> NPCs["NPCs (npc_guide.gd)"]
  Main --> Pickups["Collectibles (collectible.gd)"]
  Main --> Checkpoints["Checkpoints & FinishPortal"]
  Main --> HUD["HUD (hud.gd + pad_silhouette.gd)"]
  Main --> Audio["AudioManager autoload (audio_manager.gd)"]
  Player --> Audio
  HUD --> Audio
```

```mermaid
stateDiagram-v2
  [*] --> READY
  READY --> PLAYING: Play button pressed
  PLAYING --> WIPING_OUT: HazardArea or Y below -3.0
  WIPING_OUT --> PLAYING: 0.8s timer or R restart
  PLAYING --> VICTORY: FinishPortal entered
  VICTORY --> [*]: Play Again or R reload
```

## Engineering Challenges & Fixes

- **Eliminating Z-Fighting on the Hoverboard:** The original flat box deck clipped against flat wing strips and rear string dots. Replacing it with `PadMeshBuilder` offsets sculpted wings to `wing_base_y = -0.015`, tucks `HoverGlowRim` to `y ∈ [-0.058, -0.028]`, and shifts `TrailingString` behind the rear edge at `z = 1.05`.
- **Preventing Blown-Out Cotton Surfaces:** Pure white albedo under high ambient light clipped `#FFFFFF` with flat shading. Lowering `DirectionalLight3D.light_energy` to `0.9` (`#FFF2F5`), setting `WorldEnvironment` to ACES (`tonemap_mode = 2`, `tonemap_exposure = 0.88`, `ambient_light_energy = 0.45`), and using `#F0E8EC` cotton albedo preserves quilted normal-map depth.
- **Anti-Tunneling Hazard Volume:** Fast falls can skip thin trigger planes. `HazardArea` uses a `1.0 m` thick `BoxShape3D(300, 1, 300)` centered at `Y = -2.1` (top face at `Y = -1.6`, strictly above the `-1.82` liquid wave crest), backed by a `position.y < -3.0` failsafe in `main.gd`.
- **Zero-Crackle Laptop Audio:** Instead of real-time `AudioStreamGenerator` frame callbacks (prone to buffer underruns on integrated laptops), `AudioManager` synthesizes all 6 `AudioStreamWAV` clips once during `_ready()` and dispatches them across a 4-node `AudioStreamPlayer` pool.

---

## Project Structure

```text
cramp-runner-3d/
├── .github/workflows/
│   └── deploy-web.yml         # Single-threaded Web export to Pages
├── .gitattributes             # LF line endings for Godot text files
├── .gitignore                 # Ignores .godot/, builds, and presets
├── GAME_SPEC.md               # Architecture constants & gap envelope
├── LICENSE                    # MIT License
├── README.md                  # Project documentation
├── project.godot              # Engine config, inputs, layers, autoload
├── scenes/
│   ├── boost_ramp.tscn        # Angled ramp slab + cyan mist trigger
│   ├── collectible.tscn       # Red/blue blood-cell pickup prefab
│   ├── hud.tscn               # Counters, timer, toasts, overlays
│   ├── main.tscn              # Arena, track, checkpoints, portals
│   ├── npc_guide.tscn         # Low-poly guide + billboard label
│   └── player.tscn            # Hoverboard rig, avatar, spring camera
├── scripts/
│   ├── audio_manager.gd       # Procedural WAV synthesizer & pool
│   ├── boost_ramp.gd          # Cooldown-guarded boost trigger
│   ├── collectible.gd         # Spin, bob, pop tween, variant switch
│   ├── hud.gd                 # UI state, toast & wipeout tweens
│   ├── main.gd                # Game loop, props, arcs, checkpoints
│   ├── npc_guide.gd           # Proximity-faded dialogue controller
│   ├── pad_mesh_builder.gd    # @tool hourglass ArrayMesh & textures
│   ├── pad_silhouette.gd      # Custom _draw() wipeout silhouette
│   └── player.gd              # Movement, banking, flip, camera shake
└── shaders/
    └── red_liquid.gdshader    # Bounded sine-wave crimson liquid
```

<sub>Each script and shader also includes its Godot 4 `.uid` sidecar file in the repository to preserve resource IDs across clones.</sub>

---

## Getting Started

1. **Clone the repository:**
   ```bash
   git clone https://github.com/syatharth753-rgb/cramp-runner-3d.git
   ```
2. **Open in Godot 4.7.2:** Launch the Project Manager, click **Import**, and select `project.godot`.
3. **Run:** Click **Import & Edit**, then press **`F5`**.

- **Hardware target:** Uses `gl_compatibility` (OpenGL 3.3 Core Profile) with a `1280×720` `canvas_items` viewport (borderless fullscreen by default in `project.godot`).
- **Live tweaking:** Select `VisualRoot/Hoverboard/PadMeshBuilder` inside `scenes/player.tscn` to adjust pad dimensions, wing droop, glow color, and texture resolution directly in the Inspector (`@tool` rebuilds in real time). Physics constants are exposed as `@export` properties on `Player`.

## Roadmap

- [x] Procedural hoverboard mesh, normal/roughness maps, liquid shader, and synthesized WAV audio
- [x] Full playable course with boost ramps, cracked islands, checkpoints, NPC guides, HUD, and victory loop
- [x] Automated single-threaded HTML5/Web GitHub Pages workflow (`.github/workflows/deploy-web.yml`)
- [ ] Publish live Web build & release builds (Windows `.zip`) plus gameplay GIFs/screenshots

## License & Author

Licensed under the [MIT License](./LICENSE).
Created by **Yatharth Singh** ([@syatharth753-rgb](https://github.com/syatharth753-rgb)).
