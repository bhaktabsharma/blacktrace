# BLACKTRACE — Development Guide

## Target Hardware Baseline
- **Primary Target:** Intel Core i5-1240P (or equivalent), NVIDIA GTX 1650 (4 GB VRAM), 8 GB System RAM, SSD, `1920x1080` Medium preset at **30–45 FPS**.
- **Secondary Targets:** 4 GB RAM / integrated GPU (`Low (iGPU)` preset), 16 GB+ (`High` preset).
- **Install Size Budget:** Strictly `< 8 GB` (target `6.0–7.5 GB` max).

## Running & Testing Locally
Requires **Godot 4.4.1+**:
```bash
godot --path .                                  # Launch game
godot --headless --path . --import              # Import assets (first time)
godot --headless --path . -s tests/smoke_test.gd  # Run automated smoke tests
```

## Development Workflow
1. Inspect existing scripts and scenes before editing.
2. Keep systems modular—do not add new unrelated mechanics into `travel.gd`.
3. Never execute commands on the host OS; all Linux/Windows/network features are isolated in-game simulations.
4. Run `tests/smoke_test.gd` after every change (verified automatically via GitHub Actions on every push).
5. Update `CHANGELOG.md` and `ROADMAP.md` honestly when milestones or features change state.

## Smoke test warning
`tests/smoke_test.gd` wipes saves. Back them up, then run it with the environment variable `CI=1`.
