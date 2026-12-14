# BLACKTRACE — Performance & Size Budget

## Current Measured Baseline (Milestone 1)
- **Repository Source + Assets Size:** `2.2 MB` (measured via `du -sh .`)
- **Automated Smoke Test (`tests/smoke_test.gd`):** `FAILURES: 0` on Godot 4.4.1 headless CI.
- **Known Exit Warning:** `ObjectDB instances leaked at exit` in `tests/smoke_test.gd` (to be cleaned up).
- **Real GPU Profiling (GTX 1650 / 8 GB RAM):** *Not yet measured on physical target hardware.*

## Engineering Budgets (Targets — Not Yet Benchmarked)
- **Installed Game Size:** `< 8 GB` (target `6–7.5 GB` max).
- **Process RAM Budget:** `2.0–3.5 GB` on 8 GB systems.
- **Frame Rate Target:** `30–45 FPS` at `1920x1080` Medium on GTX 1650 4 GB.

## Active Optimizations
- `Mobile` renderer (`project.godot`) for low VRAM/bandwidth overhead.
- Zone visibility culling (`zones[id].visible = id == to` in `scripts/travel.gd`).
- Procedural cached textures (`scripts/materials.gd`, 128×128–256×256) to avoid VRAM bloat.
- Scalable presets (`Low (iGPU)` 0.75× scale, `Medium` FXAA + shadows, `High` 2× MSAA).

## Planned Optimizations (Milestone 11)
- Scene streaming & chunk unloading for multi-neighborhood cities (never render entire city at once).
- Occlusion culling (`OccluderInstance3D`) and mesh LODs.
- NPC simulation distance culling & event-driven off-screen schedules.
- Object pooling for traffic, pedestrians, and particles.
- Texture/audio compression audit & live FPS / 1% low / RAM / VRAM telemetry overlay.
