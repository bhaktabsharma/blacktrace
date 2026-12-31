# Changelog

## Unreleased
- Campaign: third mission (web security) on the shop01 training app.
- Campaign: second mission (enumeration), proven from command output.
- Campaign: first data-driven recon mission (`campaign` command, evidence checks, hints, report).
- Night: lighter asphalt so streetlamps show on a dry road.
- Night: added a cool ambient fill so buildings and streets are readable.
- Create the station FogVolume only on Forward+ (stops the OpenGL fog shader error).
- Landing page no longer advertises volumetric fog.

## Unreleased
- Renderer guard: SSAO, SSR and volumetric fog are only enabled on Forward+.
- F3 readout adds frame time, objects, triangles, VRAM and renderer.
- Medium reflections redraw every second frame; sun shadow range is set per preset.
- Small city props are distance culled.
- The smoke test refuses to wipe saves unless CI is set.
- Weather adds storm and fog; roads soak and dry gradually.
- Buildings from the shared generator get floor ledges and end-wall windows (MultiMesh).
- Six pedestrians per street; crowds thin at night and in bad weather, and rain changes movement speeds.
- Street traffic lights cycle, and cars stop on amber and red.
- Named characters face a nearby player and comment on the hour and weather.
- Ops Map has a Net Map view built from discovered and owned hosts.
- The virtual shell has sort, uniq -c and cut for log correlation.
- New hint command: three levels for each of the 18 contracts, saved with progress.
- Contracts are graded on hints used and wrong reports (grades command).
- Briefs for contracts 10 and 13-18 give goal, scope and intel instead of commands.
- The grades command shows an investigator rank based on contract grades.
- Rain and thunder audio, silent indoors.
- Footsteps differ on wood, train floor, dry pavement and wet streets.
- Fixed mirrored contact name tags and TAXI/BUS signs; added tests/visual_capture.gd.
- Warmer daylight, dimmer daytime windows, and a distant skyline instead of visible end walls.
- Brighter nights, fewer puddles in clear weather, and two more mirrored signs fixed.
- Stronger streetlamps and a drier road on clear nights.
- Phase 01 recon drill: dig, crt and recon commands with three-level hints.
- Landing page has a Windows download button.
- Phase 02 network enumeration drill (netdrill).
- Added docs/AUDIT.md and three smoke checks.

## [5.0.0] — Two-Build Pipeline, Trace/Heat, Seeded Networks, Tools & Story Slice
- **Phase 2 (Fixes):** Removed ceiling blotch normal map (`wall_plaster()`), fixed `car.gd` velocity-based collision damage, added `StaticBody3D` collision to moving traffic, fixed `whois` password leak & `netmap` undiscovered host leak, wired `skills.add_heat()`, and un-hardcoded `exploit`/`decipher`.
- **Phase 3 (Two-Build Pipeline):** Switched Windows desktop renderer to `forward_plus` while keeping Web on `gl_compatibility`, added `OS.has_feature("web")` preset separation in `scripts/settings.gd` (SSAO/SSR/volumetric fog on Windows High, lightweight Web defaults), and added CI build-size reporting.
- **Phase 4 (Art Ledger):** Added `ASSETS.md` listing all CC0 KayKit assets and exact Poly Haven / ambientCG / MakeHuman URLs & target paths for manual realistic photo-PBR drop-in (no primitives misrepresented as finished realistic art).
- **Phase 5 (Hacking Systems):** Added Hacknet-style `TraceSystem` (`trace`, `cleanlogs` + HUD countdown), deterministic `NetworkSeed`, and upgradeable `Tools` (`tools`, `tools upgrade <id>`).
- **Phase 6 (Story Slice):** Added data-driven `data/missions/act1_slice.json`, `data/dialogue/characters.json`, and `scripts/missions/story_engine.gd` (`story`, `story choose <branch>`) with 3 endings.
- **Phase 7 (Verification):** Expanded `tests/smoke_test.gd` with trace, cleanup, tools, story branch, seeded network, and two-build feature-tag tests.

## [5.0.0-dev] — Phase 2: Bug Fixes
- Fixed black ceiling blotches by removing the non-seamless normal map from `wall_plaster()` in `scripts/materials.gd`.
- Fixed dead car collision damage in `scripts/vehicles/car.gd` by comparing real horizontal `velocity` before and after `move_and_slide()`.
- Added `StaticBody3D` + `CollisionShape3D` to moving traffic cars in `scripts/world/city_builder.gd`.
- Fixed `whois` password leak (`bm-router-26`) and `netmap` undiscovered host leak in `scripts/os/network.gd`.
- Wired `skills.add_heat(1)` into failed `sudo`, failed `ssh`, and `exploit` (locking `ssh`/`exploit` at heat 5/5 until sleeping, which cools heat by 2).
- Removed hardcoded `exploit`/`decipher` outputs (reading host `files`/`pages` and matching host MD5/SHA-256 hashes) and required `freight01` compromise state for contract 10.
- Added 6 Phase 2 verification checks to `tests/smoke_test.gd`.

## [Unreleased] — Playable Site & Game Guide
- Reworked the README with the current campaign, controls, browser instructions, and honest platform/performance notes.
- Added a responsive BLACKTRACE landing page with an embedded, click-to-load Godot Web build and game guide.
- Updated the Web export and Pages workflow to publish the custom site at the project root and the game under `/game/`.
- Corrected the documented campaign length to 12 contracts.

## [4.0.0-dev] — Phase 3: Windows/Linux DFIR, Realistic Characters & Web Export
- **Realistic Human Characters (`character_visual.gd`, `city_builder.gd`, `travel.gd`):** Replaced boxy limbs with smooth, anatomically proportioned `CapsuleMesh`/`CylinderMesh`/`SphereMesh` human rigs (neck, collar, hands, shoes, hair cap, realistic PBR roughness).
- **Windows VM Expansion (`win_shell.gd`):** Added `hostname`, `systeminfo`, `findstr`, `where`, `schtasks`, and PowerShell cmdlets (`Get-ComputerInfo`, `Get-ChildItem`, `Get-EventLog`, `Get-WinEvent`, `Get-ScheduledTask`, `Get-NetIPAddress`, `Get-ItemProperty`).
- **Linux DFIR Expansion (`shell.gd`):** Added `top`, `journalctl`, `file`, and `xxd`.
- **Web Export Fix (`project.godot`, `export_presets.cfg`):** Enabled `import_etc2_astc=true` and `for_desktop=true` on Web preset for GitHub Pages deployment.

## [4.0.0-dev] — Phase 2: Deep Hacking Engine & GitHub Pages Web Build
- **Vulnerability DB (`scripts/network/vuln_db.gd`):** Added structured fictional CVE advisories (`BT-CVE-2026-0101`, `0204`, `0418`, `0509`) with severity, prerequisites, detection, and remediation.
- **Stateful Hacking & Recon (`scripts/os/network.gd`, `shell.gd`):** Added persistent `compromised` host state, structured exploit prerequisites (must scan target port before exploiting), and recon commands (`ifconfig`, `ip route`, `ss`, `netstat`, `arp`, `dig`, `wget`, `vulndb`).
- **GitHub Pages Web Export (`export_presets.cfg`, `project.godot`, `.github/workflows/build.yml`):** Added single-threaded WebAssembly export (`gl_compatibility` on Web) + automated GitHub Pages deployment on `main` and release tags.
- **Phase 1 Fixes:** Fixed `slots.gd` file handle flush before copy (`meta.close()`), Windows VFS R/W/X ACLs, Registry ACLs, and added negative exploit prerequisite + recon tests.

## [3.0.1] — Grey Hack Story Campaign, Exploit Chain & Godot Skills Polish
- **Grey Hack Network & Tools (`network.gd`, `shell.gd`):** Added `nmap`, `whois`, `traceroute`, `searchsploit`, `exploit`, `decipher`, multi-city ASCII `netmap`, and new Blackmoor hosts (`gw-blackmoor`, `freight01`, `vault01`).
- **12-Contract Story Campaign (`missions.gd`):** Expanded from 8 to 12 contracts culminating in the Blackmoor Freight exploit -> `decipher` -> Syndicate Vault (`vault01`) investigation.
- **Unified City & Subnet Map (`phone_ui.gd`):** Linked all 4 3D cities directly to their Grey Hack IP subnets (`10.10.0.0/24` through `10.40.0.0/24`).
- **Godot Skills Applied (`awesome-gamedev-agent-skills`):** Switched to `TONE_MAPPER_AGX` (`apartment.gd`) and added strict `SCRIPT ERROR` / `SHADER ERROR` CI log gating (`.github/workflows/build.yml`).
- Expanded `tests/smoke_test.gd` to test all 12 contracts, `whois`, `searchsploit`, `exploit`, `decipher`, and `vault01` pivoting.

## [2.0.0] — Milestones 10–12: City Landmarks, Optimization & Release
- **Milestone 10:** Added `scripts/world/city_landmarks.gd` with Westhaven University & Forensics Lab Terminal, Ironvale Capital Tower, and Blackmoor Freight Yard.
- **Milestone 11:** Added preset-based camera draw-distance culling (`90m`/`135m`/`220m`), `PROCESS_MODE_DISABLED` on inactive city zones, and live `F3` FPS + RAM (MB) + Draw Calls telemetry.
- **Milestone 12:** Expanded `tests/smoke_test.gd` and published `v2.0.0` Windows release.

## [v1.2.0] — Milestones 7, 8 & 9: Network, Skills, Smartphone & Fictional Internet
- Fixed GDScript 4.4 strict type-inference warnings in `northbridge_district.gd`, `player.gd`, and `tests/smoke_test.gd`.
- **Milestone 7:** Added `win01` (`10.10.0.60`, IIS 10.0 + WinRM) and `nslookup` DNS resolution to `scripts/os/network.gd`.
- **Milestone 8:** Added `scripts/os/skills.gd` for skill XP/levels (Linux, Windows, Networking, Web, Forensics, Malware), career ranks, and Investigation Heat, plus `skills` terminal command.
- **Milestone 9:** Added interactive Smartphone `[P]` (`scripts/ui/phone_ui.gd`) with Banking, Contacts, News, Skills, and Map apps, and expanded `scripts/os/web.gd` with `search.lab`, `bakery.lab`, `ironvale.lab`, and `secforum.lab`.
- Expanded `tests/smoke_test.gd` with DNS, Windows IIS, fictional internet, skill XP, and smartphone tests.

## [v1.1.0] — Milestones 5 & 6: Linux Desktop + Windows Virtual OS + Visual Polish
- **Milestone 5 (Linux OS):** Added `apt` (`update`, `list`, `install`) and `systemctl` (`status`, `start`, `stop`, `restart`) to `scripts/os/shell.gd`, plus `NetMap` and `Processes` GUI apps to `scripts/os/desktop.gd`.
- **Milestone 6 (Windows VM):** Added `scripts/os/windows/win_vfs.gd`, `win_shell.gd`, and `win_desktop.gd` with separate Windows VFS, NTFS-style ACLs, Registry, Event Log, CMD/PowerShell (`dir`, `type`, `whoami`, `ipconfig`, `netstat`, `tasklist`, `sc`, `reg`, `wevtutil`, `icacls`, `powershell`), File Explorer, Task Manager, Event Viewer, and Registry Viewer.
- **Visual Polish:** Added procedural normal maps + specular highlights to `scripts/materials.gd`, animated specular/Fresnel water shader (`scripts/world/water_mat.gd`), and Northbridge Riverfront Pier + distant hillside silhouettes.
- Added Linux `apt`/`systemctl` and Windows VM assertions to `tests/smoke_test.gd`.

## [Milestone 4] — Drivable Cars, Taxi & Intercity Bus
- Added `scripts/vehicles/car.gd`: drivable car (`W/A/S/D`, `Space` handbrake, `E/F` exit) with chase `SpringArm3D` camera, fuel, and collision damage.
- Added `scripts/vehicles/transport_ui.gd`: destination selector overlay for Taxi (`$25` instant travel) and Intercity Bus (`$12`).
- Added drivable car in Northbridge, Taxi stands and Bus stops in all 4 cities, and purchasable `personal sedan` in Ironvale Tech Shop.
- Added car enter/exit and taxi fast-travel assertions to `tests/smoke_test.gd`.

## [Milestone 3] — Explorable Northbridge District & World Systems
- Added `scripts/world/city_builder.gd` modular city geometry, traffic pool, and pedestrian pool (active-city ticked only).
- Added `scripts/world/weather.gd` lightweight Clear/Overcast/Rain particle system.
- Added `scripts/world/northbridge_district.gd` expanding Northbridge with East Commercial/Cafe Avenue (Park Plaza, walk-in Northbridge Cafe, walk-in NetPulse Internet Cafe with public terminals) and West Residential Courtyard (Alex Lin NPC).
- Expanded `tests/smoke_test.gd` with Northbridge traffic, pedestrians, weather, and cafe tests.

## [Milestone 2] — Player Controller, Camera, Character & Apartment Hub
- Added `scripts/player_profile.gd` for persistent appearance customization, inventory, and workstation hardware tiers (`user://profile.json`).
- Added `scripts/character_visual.gd` lightweight articulated 3D character rig with procedural idle, walk, run, crouch, and sit animations.
- Upgraded `scripts/player.gd` with 1st/3rd-person camera toggle (`V` + `SpringArm3D`), crouch (`C`/`Ctrl`), jump (`Space`), sitting, and Profile/Inventory (`I`) + Wardrobe overlays.
- Upgraded `scripts/apartment.gd` and `scripts/travel.gd` with interactive Wardrobe, Storage Locker, Couch sitting, and purchasable Dual-Monitor (`rig`) + Home Security Lab (`server`) workstation upgrades.
- Expanded `tests/smoke_test.gd` with tests for 3rd-person camera, crouch, sit/stand, and workstation hardware upgrades.

## [1.0.2] — Milestone 1: Audit & Stabilization
- Fixed `.github/workflows/build.yml` export template path for `barichello/godot-ci:4.4.1` so Windows `.exe` builds succeed in CI.
- Audited all 18 scripts, 2 scenes, assets, and `tests/smoke_test.gd`.
- Added studio documentation: `ARCHITECTURE.md`, `ROADMAP.md`, `DEVELOPMENT.md`, `PERFORMANCE.md`, and `CHANGELOG.md`.

## [1.0.0] — Initial Visual & Low-Spec Upgrade
- Switched from `gl_compatibility` to Godot 4 `Mobile` renderer (`1920x1080`, FXAA, directional shadows).
- Added `scripts/settings.gd` with `Low (iGPU)`, `Medium (< GTX 1650)`, and `High` presets, FOV, and mouse sensitivity.
- Added `scripts/materials.gd` procedural PBR textures and `scripts/ui_theme.gd` dark cyber-noir theme.
- Upgraded `apartment.gd` and `travel.gd` with `ProceduralSkyMaterial` day/golden-hour/night cycle, ACES tonemapping, bloom, fog, streetlights, articulated NPCs, and multi-part trees.
- Added Pause Menu (`Esc`), sprint FOV kick, head-bob, and footsteps in `player.gd` and `sound.gd`.
