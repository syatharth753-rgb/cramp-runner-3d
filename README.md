# Cramp Runner 3D

A fast-paced 3D hoverboard obby game built in **Godot 4.7.2** using **GDScript** and the **Compatibility (`gl_compatibility`)** renderer.
Everything—from the sculpted hourglass hoverboard `ArrayMesh` and tangent-space normal maps to the wavy crimson liquid shader and 16-bit `AudioStreamWAV` sound effects—is generated procedurally with **zero external 3D or image assets**.

---

## Features

- **Procedural Sculpted Hoverboard (`scripts/pad_mesh_builder.gd`):** `@tool` builder generating a 2-surface hourglass `ArrayMesh` (`2.10 m` long) with planar top-down UVs, `256×256` procedural albedo, finite-difference tangent-space normal map (`normal_scale = 1.35`), `L8` roughness map, curved drooping wings, and a glowing pink hover rim skirt.
- **Responsive Hoverboard Physics (`scripts/player.gd`):** Frame-rate independent exponential smoothing, mid-air drag, coyote time (`0.15s`), jump buffering (`0.12s`), hoverboard bobbing, ±22° drift banking, 360° boost flips with FOV pulse, speed mist trail (`> 15.0 m/s`), camera shake, and post-respawn invulnerability pulse.
- **Complete Obstacle Course (`scenes/main.tscn`, `scripts/main.gd`, `scripts/boost_ramp.gd`):** Curved dark-charcoal cracked track inside a crimson cylinder arena featuring cyan mist boost ramps, irregular cracked islands, a `+1.0 m` step-up jump, a glowing pink bridge slope, 3 checkpoints with ring color state, and a `FINISH` portal.
- **Lightweight Liquid Shader (`shaders/red_liquid.gdshader`):** Integrated-GPU-friendly spatial shader with bounded vertex sine-wave displacement (`±0.18 m`), Fresnel sheen, and animated UV shimmer.
- **Biological Props, Collectibles & Guides (`scripts/collectible.gd`, `scripts/npc_guide.gd`):** `MultiMeshInstance3D` coral pillars and floating translucent cells, rising liquid bubble particles, spinning red/blue blood-cell pickups (`+25` / `+50`) placed along lanes and parabolic boost arcs, and low-poly NPC guides with proximity-faded billboard dialogue.
- **HUD, Game Loop & Procedural Vector Wipeout (`scripts/hud.gd`, `scripts/pad_silhouette.gd`):** `READY` → `PLAYING` → `WIPING_OUT` → `VICTORY` state machine with score, checkpoint progress, bonus/malus counters, run timer, tilted toast popups (`BONUS!` / `MALUS!`), and a custom `_draw()` winged pad silhouette wipeout overlay.
- **Pre-Baked Procedural Audio (`scripts/audio_manager.gd`):** Autoload singleton synthesizing 6 tiny 16-bit mono `22050 Hz` `AudioStreamWAV` clips (`jump`, `boost`, `collect`, `checkpoint`, `malus`, `victory`) once at startup into a 4-player pool (zero `AudioStreamGenerator` streaming overhead).

---

## Controls

Populated directly from `project.godot` `[input]` actions:

| Action | Keys | Purpose |
| --- | --- | --- |
| `move_forward` | `W` / `Up` | Accelerate forward |
| `move_back` | `S` / `Down` | Reverse / brake |
| `move_left` | `A` / `Left` | Steer left (yaw + bank) |
| `move_right` | `D` / `Right` | Steer right (yaw + bank) |
| `jump` | `Space` | Jump (with coyote time & jump buffer) |
| `restart` | `R` | Respawn at checkpoint (or reload after victory) |
| `mute` | `M` | Toggle master audio mute |

---

## Tech Stack

- **Engine:** Godot Engine `4.7.2` (GDScript)
- **Renderer:** `gl_compatibility` (OpenGL 3.3 Core Profile)
- **Display:** `1280×720` viewport, `canvas_items` stretch mode, borderless fullscreen (`mode = 3`), HDR output requested
- **Autoload:** `AudioManager` (`res://scripts/audio_manager.gd`)
- **Physics Layers:** `1: World`, `2: Player`, `3: Hazard`, `4: Trigger`

---

## Project Structure

```text
cramp-runner-3d/
├── .gitattributes
├── .gitignore
├── GAME_SPEC.md
├── LICENSE
├── README.md
├── project.godot
├── scenes/
│   ├── boost_ramp.tscn
│   ├── collectible.tscn
│   ├── hud.tscn
│   ├── main.tscn
│   ├── npc_guide.tscn
│   └── player.tscn
├── scripts/
│   ├── audio_manager.gd      (+ .uid)
│   ├── boost_ramp.gd         (+ .uid)
│   ├── collectible.gd        (+ .uid)
│   ├── hud.gd                (+ .uid)
│   ├── main.gd               (+ .uid)
│   ├── npc_guide.gd          (+ .uid)
│   ├── pad_mesh_builder.gd   (+ .uid)
│   ├── pad_silhouette.gd     (+ .uid)
│   └── player.gd             (+ .uid)
└── shaders/
    └── red_liquid.gdshader   (+ .uid)
```

---

## How to Run Locally

1. Clone the repository:
   ```bash
   git clone https://github.com/syatharth753-rgb/cramp-runner-3d.git
   ```
2. Open **Godot 4.7.2** and click **Import**.
3. Select `project.godot` inside the cloned folder and click **Import & Edit**.
4. Press **`F5`** to run the game.

---

## Author

**Yatharth Singh** ([@syatharth753-rgb](https://github.com/syatharth753-rgb))

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
