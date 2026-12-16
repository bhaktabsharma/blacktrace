# BLACKTRACE — Architecture

## Engine & Renderer
- **Engine:** Godot 4.4.1 (GDScript)
- **Renderer:** `Mobile` (`renderer/rendering_method="mobile"` in `project.godot`), chosen for sub-GTX 1650 / 8 GB RAM compatibility with real-time shadows, ACES tonemapping, bloom, and procedural sky.

## Current Implemented Modules (`scripts/`)
| Module | File | Responsibility | Status |
|---|---|---|---|
| Main Menu | `scripts/main_menu.gd` | Entry screen, save/load slots, basic settings | Implemented |
| Player Controller | `scripts/player.gd` | First-person movement, raycast interaction, pause menu | Implemented |
| Interactable | `scripts/action.gd` | Generic 3D `StaticBody3D` prompt + callback | Implemented |
| Apartment Hub | `scripts/apartment.gd` | Apartment geometry, lighting, sky, HUD | Implemented |
| World & Travel | `scripts/travel.gd` | 4 cities (1 street block each), train travel, day/night cycle, shop | Prototype / Monolith (needs splitting into World, Vehicles, NPCs, Economy) |
| Art Loader | `scripts/art.gd` | Loads & auto-scales KayKit `.gltf` models | Implemented |
| Procedural PBR | `scripts/materials.gd` | Cached procedural textures (wood, plaster, asphalt, sidewalk, emissive) | Implemented |
| Computer Bridge | `scripts/computer.gd` | Connects 3D computer/laptop to 2D OS overlay | Implemented |
| Audio Synth | `scripts/sound.gd` | Procedural `AudioStreamWAV` (ambience, rumble, chime, steps) | Prototype |
| Settings | `scripts/settings.gd` | Low/Medium/High quality presets, FOV, sensitivity, mute | Implemented |
| UI Theme | `scripts/ui_theme.gd` | Dark cyber-noir `StyleBoxFlat` theme & HUD pills | Implemented |
| Save Slots | `scripts/slots.gd` | JSON file copy across 3 manual slots | Implemented |
| Linux Desktop | `scripts/os/desktop.gd` | Terminal, File Manager, Fictional Browser UI | Implemented |
| Linux Shell | `scripts/os/shell.gd` | Command parser, pipes, redirects, env, `ssh`, `sudo`, forensics | Implemented |
| Linux VFS | `scripts/os/vfs.gd` | In-memory Unix tree with owner/group/mode permissions | Implemented |
| Virtual Network | `scripts/os/network.gd` | Fictional subnet, `scan`, `ping`, `enum`, `curl`, flags | Implemented |
| Fictional Web | `scripts/os/web.gd` | Vulnerable shop app (SQLi, IDOR, XSS, path traversal) | Implemented |
| Missions & Mail | `scripts/os/missions.gd` | 12 sequential contracts, client mail, news, reputation | Implemented |

## Target Modular Architecture (19 Systems)
As milestones progress, `travel.gd` and `os/` will be cleanly separated into dedicated subsystems under `scripts/core/`, `scripts/world/`, `scripts/vehicles/`, `scripts/npc/`, `scripts/os/linux/`, `scripts/os/windows/`, and `scripts/ui/`:
1. Core game management (`GameState` / `EventBus`)
2. Player controller (1st/3rd person, crouch, vehicles)
3. Character & animation system
4. World & city streaming manager
5. Vehicle & transport systems (cars, buses, trains, metro, taxis)
6. NPC simulation (schedules, dialogue, LOD distance culling)
7. Economy & banking
8. Mission engine (authored + templated contracts)
9. Story engine & consequences
10. Linux virtual OS (expanded desktop, packages, services)
11. Windows virtual OS (CMD, PowerShell, Registry, Event Viewer, NTFS)
12. Terminal interpreter
13. Virtual filesystem
14. Virtual network (routers, switches, firewalls, dynamic hosts)
15. Computer desktop
16. Save & persistence (autosave, slots, backups, migration)
17. Audio manager
18. Graphics settings
19. Performance monitor (FPS, 1% lows, RAM/VRAM telemetry)
