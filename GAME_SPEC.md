# Cramp Runner 3D — Architecture Blueprint (`GAME_SPEC.md`)

**Engine:** Godot 4.7.2 (GDScript)  
**Renderer:** Compatibility (`gl_compatibility`)  
**Target Display:** 1280×720, stretch mode `canvas_items`  
**Hardware Target:** Smooth performance on integrated GPUs (e.g., AMD Radeon)

---

## 1. Folder Layout

```text
res://
├── GAME_SPEC.md
├── project.godot
├── scenes/
│   └── main.tscn
├── scripts/
│   └── main.gd
└── shaders/
    └── red_liquid.gdshader
```

- `scenes/` — Scene files (`.tscn`) for the world, player, obstacles, UI, and modular segments (added in later phases).
- `scripts/` — GDScript logic files (`.gd`) kept decoupled from scene structure.
- `shaders/` — Lightweight `.gdshader` files compatible with `gl_compatibility`.

---

## 2. Physics Constants

| Constant | Value | Units / Notes |
| --- | --- | --- |
| `SPEED` | `14.0` | m/s max horizontal cruising speed |
| `ACCEL` | `10.0` | m/s² ground/control acceleration |
| `AIR_DRAG` | `0.8` | 1/s horizontal damping while airborne |
| `TURN_SPEED` | `2.8` | rad/s steering/turn rate |
| `GRAVITY` | `28.0` | m/s² downward acceleration |
| `JUMP_VELOCITY` | `11.5` | m/s upward impulse on normal jump |
| `BOOST_VELOCITY` | `18.0` | m/s upward impulse on boost ramp |
| `BOOST_FORWARD` | `20.0` | m/s forward impulse on boost ramp |
| `COYOTE_TIME` | `0.15` | s grace window to jump after leaving a ledge |
| `JUMP_BUFFER` | `0.12` | s early jump press buffer before landing |
| `FLIP_DURATION` | `0.95` | s duration of trick/flip animation |

---

## 3. Safe Level-Design Gap Envelope

Derived from the physics constants above:

| Jump / Gap Type | Recommended Gap | Theoretical Max Reach / Notes |
| --- | --- | --- |
| Flat cracked gaps | **5.0 – 7.5 m** | Max reach: `11.50 m` (with coyote time: `13.20 m`) |
| Step-up (+1.0 m elevation) | **≤ 6.0 m** | Max reach: `10.12 m` |
| Boost ramp gap | **14.0 – 18.0 m** | Ideal reach: `25.71 m`; with drag: `22.82 m`; apex: `5.79 m` at `t = 0.64 s` |

---

## 4. Collision Layer Matrix

| Layer | Bitmask Value | Name | Purpose |
| --- | --- | --- | --- |
| Layer 1 | `1` (`1 << 0`) | `World` | Solid platforms, static geometry, ramps |
| Layer 2 | `2` (`1 << 1`) | `Player` | Player hoverboard character body |
| Layer 3 | `4` (`1 << 2`) | `Hazard` | Red liquid kill/respawn volume (`HazardArea`) |
| Layer 4 | `8` (`1 << 3`) | `Trigger` | Boost pads, checkpoints, finish zones, pickups |

---

## 5. Input Map

| Action | Keys |
| --- | --- |
| `move_forward` | `W`, `Up` |
| `move_back` | `S`, `Down` |
| `move_left` | `A`, `Left` |
| `move_right` | `D`, `Right` |
| `jump` | `Space` |
| `restart` | `R` |
| `mute` | `M` |

---

## 6. Arena Elevation Standards (Phase 1)

- **Starter platform top surface:** `Y = 0.0` (thickness `0.6 m`, center `Y = -0.3`).
- **`HazardArea` trigger box:** `BoxShape3D(300, 1, 300)` centered at `Y = -2.1` → top face at `Y = -1.6` (1.0 m thick to prevent high-speed tunneling).
- **`RedLiquidFloor` visual plane:** `PlaneMesh(260×260, subdivide 32×32)` at `Y = -2.0` with max vertex wave amplitude `0.18` → highest crest stays at `Y = -1.82` (safely below the hazard top face).
- **`ArenaWall`:** Large open-ended crimson curved cylinder enclosing the playfield.

---

## 7. Phase Roadmap

- **Phase 1 (Complete):** Project scaffold, `GAME_SPEC.md`, `project.godot`, `red_liquid.gdshader`, `main.tscn` arena shell, and minimal `main.gd`.
- **Phase 2+ (Pending):** Player hoverboard controller, obby platforms & boost ramps, NPCs/hazards, HUD, audio, checkpoints, and finish loop.
