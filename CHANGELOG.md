# Changelog

## [Unreleased] — Milestone 1: Audit & Stabilization
- Fixed `.github/workflows/build.yml` export template path for `barichello/godot-ci:4.4.1` so Windows `.exe` builds succeed in CI.
- Audited all 18 scripts, 2 scenes, assets, and `tests/smoke_test.gd`.
- Added studio documentation: `ARCHITECTURE.md`, `ROADMAP.md`, `DEVELOPMENT.md`, `PERFORMANCE.md`, and `CHANGELOG.md`.

## [1.0.0] — Initial Visual & Low-Spec Upgrade
- Switched from `gl_compatibility` to Godot 4 `Mobile` renderer (`1920x1080`, FXAA, directional shadows).
- Added `scripts/settings.gd` with `Low (iGPU)`, `Medium (< GTX 1650)`, and `High` presets, FOV, and mouse sensitivity.
- Added `scripts/materials.gd` procedural PBR textures and `scripts/ui_theme.gd` dark cyber-noir theme.
- Upgraded `apartment.gd` and `travel.gd` with `ProceduralSkyMaterial` day/golden-hour/night cycle, ACES tonemapping, bloom, fog, streetlights, articulated NPCs, and multi-part trees.
- Added Pause Menu (`Esc`), sprint FOV kick, head-bob, and footsteps in `player.gd` and `sound.gd`.
