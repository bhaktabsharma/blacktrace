# BLACKTRACE

First-person cyber-investigation & Linux hacking game built with Godot 4.4, tuned for low-to-mid PCs (< GTX 1650 / integrated GPUs).

## Features
- **Dynamic GTA-style Atmosphere**: Procedural day/golden-hour/night sky, rotating sun/moon shadows, ACES tonemapping, subtle bloom, and distance fog.
- **Tuned for Low-Spec PCs**: Runs on Godot 4 `Mobile` renderer with 3 graphics presets (`Low (iGPU)`, `Medium (< GTX 1650)`, `High`) and adjustable FOV, mouse sensitivity, and FPS cap.
- **Interactive World**: 4 cities (`Northbridge`, `Westhaven`, `Ironvale`, `Blackmoor`), train travel, articulated NPCs, shops, and an upgraded apartment.
- **In-Game BLACKTRACE OS**: Working Linux terminal, VFS & permissions, virtual network pivoting, web exploitation lab, 8 contracts, forensics, and malware analysis.

## Controls
- `WASD` — Move
- `Shift` — Sprint
- `E` — Interact
- `Esc` — Pause & Settings (or exit computer)
- `F3` — Toggle FPS counter
- `F10` — Main Menu

## Development & Testing
Requires Godot 4.4+:
```bash
godot --path .                                  # Play
godot --headless --path . --import              # Import assets
godot --headless --path . -s tests/smoke_test.gd  # Run automated tests
```
