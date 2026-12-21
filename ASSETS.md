# BLACKTRACE — Asset & Licence Ledger

Every asset bundled in this repository must allow commercial/non-commercial distribution in a public Git repository.

## 1. Currently Bundled Assets (`assets/`)

| Asset Group | Files | Source | Licence | Status |
|---|---|---|---|---|
| **KayKit City Builder Bits (1.0)** | `building_A..D`, `car_sedan`, `car_taxi`, `streetlight`, `bench`, `bush`, `citybits_texture.png` (`assets/LICENSE_0.txt`) | Kay Lousberg — https://kaylousberg.com | **CC0 1.0** | Temporary; replace with realistic photo-PBR assets below |
| **KayKit Furniture Bits (1.0)** | `armchair`, `bed_single_A`, `cactus_medium_A`, `chair_A`, `couch`, `lamp_standing`, `rug_rectangle_stripes_A`, `shelf_B_large_decorated`, `table_medium_long`, `furniturebits_texture.png` (`assets/LICENSE_1.txt`) | Kay Lousberg — https://kaylousberg.com | **CC0 1.0** | Temporary; replace with realistic furniture below |
| **Procedural Shaders & Audio** | `scripts/materials.gd`, `scripts/world/water_mat.gd`, `scripts/sound.gd` | Original BLACKTRACE code | Repo licence | Active |

## 2. Recommended Realistic Art Packs to Download (Phase 4)

Because this build environment cannot fetch external binary packs directly, **no primitive mesh has been substituted and called finished realistic art**. Download these CC0 assets and drop them into the listed paths:

| Category | Recommended Asset (CC0) | Source URL | Target Path | Resolution (Win / Web) |
|---|---|---|---|---|
| **Rainy Night HDRI Sky** | `kloppenheim_02` or `st_peters_square_night` | https://polyhaven.com/hdris/night | `assets/textures/sky_night.hdr` | 2K / 1K |
| **Wet Asphalt PBR** | `Asphalt 026 C` (or `Asphalt 010`) | https://ambientcg.com/list?category=Asphalt | `assets/textures/asphalt/` | 2K / 512 px |
| **Concrete Sidewalk PBR** | `Concrete 034` | https://ambientcg.com/list?category=Concrete | `assets/textures/sidewalk/` | 2K / 512 px |
| **Interior Plaster PBR** | `Plaster 007` | https://ambientcg.com/list?category=Plaster | `assets/textures/plaster/` | 1K / 512 px |
| **Apartment Wood Floor PBR** | `Wood Floor 051` | https://ambientcg.com/list?category=WoodFloor | `assets/textures/wood_floor/` | 2K / 512 px |
| **Rigged Realistic Humans** | MakeHuman Community base mesh + CC0 clothing (export `.glb` with skeleton & idle/walk/run/sit/type/talk) | https://static.makehumancommunity.org/makehuman.html | `assets/characters/` | 1K / 512 px |
| **Realistic Cars** | Search CC0 rigged/low-poly sedan & taxi `.glb` | https://sketchfab.com/features/free-3d-models (filter CC0) | `assets/vehicles/` | 1K / 512 px |
| **Ambient Rain & City Audio** | CC0 night rain loop & distant city ambience (`.ogg`) | https://freesound.org (filter CC0) | `assets/audio/` | OGG Vorbis 128 kbps |

When adding any new asset, record its exact file name, author, source URL, and licence in the table above.
