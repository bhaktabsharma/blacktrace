# BLACKTRACE — Development Roadmap

Status legend:
- **Fully implemented**: Complete, tested, and playable.
- **Partially implemented**: Working core, needs expansion to meet full spec.
- **Prototype**: Basic playable stub; requires major refactor/expansion.
- **Planned**: Not yet started.

## Milestone Tracker

| # | Milestone | Status | Notes |
|---|---|---|---|
| **1** | **Audit & Stabilize Repository** | **Fully implemented** | CI tests & Windows `.exe` export verified; studio docs & baseline established. |
| **2** | **Player Controller, Camera & Apartment** | **Fully implemented** | 1st/3rd-person toggle (`V`), crouch, jump, sit, articulated character rig, wardrobe customizer, inventory, workstation hardware tiers. |
| **3** | **Polished Explorable 3D City District** | **Partially implemented** | Northbridge expanded (Boulevard + East Cafe/Internet Cafe Ave + West Courtyard), traffic/pedestrian pool, weather; full 4-city streaming in Milestone 10–11. |
| **4** | **Vehicles & Public Transport** | **Partially implemented** | Drivable car (`car.gd` with chase cam, fuel, enter/exit), Taxi fast travel, Intercity Bus + Train with journey skip; Metro & vehicle dealer spawning planned. |
| **5** | **Complete Linux Desktop & Terminal** | **Fully implemented** | Terminal, VFS, permissions, SSH, forensics, `apt`, `systemctl`, `man`, File Manager, Browser, NetMap & Process Monitor apps. |
| **6** | **Windows Virtual Operating System** | **Fully implemented** | Separate Windows VM (`win_desktop.gd`, `win_shell.gd`, `win_vfs.gd`) with CMD/PowerShell, Explorer, Task Mgr, Event Viewer, Registry, NTFS ACLs. |
| **7** | **Dynamic Virtual Network Simulation** | **Partially implemented** | 6-host lab incl. `win01` IIS/WinRM, `nslookup`, pivoting, firewall segmentation; procedural topology generator planned. |
| **8** | **Hacking + Open-World Mission Integration** | **Partially implemented** | 8 contracts + web lab + `skills.gd` XP/ranks + Investigation Heat; dynamic contract templates planned. |
| **9** | **NPCs, Economy, Phone & Internet** | **Partially implemented** | Smartphone `[P]` (`phone_ui.gd`: Bank, Contacts, News, Skills, Map), fictional internet (`search.lab`, `bakery.lab`, `ironvale.lab`, `secforum.lab`), cafe/tech shops; full NPC schedules planned. |
| **10** | **Expand All 4 Cities & Storylines** | **Planned** | Full Northbridge, Ironvale, Westhaven, Blackmoor neighborhoods + law/consequence system. |
| **11** | **Optimize for 8 GB RAM & GTX 1650** | **Partially implemented** | Mobile renderer + Low/Med/High presets done; city streaming, LODs, occlusion culling, real GPU profiling planned. |
| **12** | **Comprehensive QA & Playable Release** | **Planned** | Expanded automated test suite, memory/FPS soak tests, final release packaging (< 8 GB). |
