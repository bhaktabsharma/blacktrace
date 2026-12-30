# BLACKTRACE Phase A audit (v6.0.0, commit 964b0d7)

## Architecture and features
- About 7k lines. GDScript in scripts/ (os, network, world, ui, vehicles, missions).
- Present: menu, save slots, apartment, Linux and Windows VMs, virtual network, city/train travel, weather, car, planar reflections.
- travel.gd (582 lines) mixes city building, sky, traffic, HUD and saving. Split it gradually.
- Baseline on Godot 4.4.1 headless: 178 checks pass. Exit warning: leaked ObjectDB instances.

## Rendering
- Desktop uses Mobile, web uses Compatibility. Neither draws SSAO, SSR or volumetric fog, yet Medium/High requested them (now masked).
- PERFORMANCE.md says Low scale is 0.75; code uses 0.8.

## Gaps (searched by node type/name in scripts/)
- No MultiMesh, occluders, visibility ranges, reflection probes, NavigationAgent or 3D positional audio.
- Car does not use VehicleBody3D.
- One GPU particle system (rain).

## Performance risks (not measured on a GPU)
- Planar reflection SubViewport updates every frame while enabled, including on Medium.
- Forward+ costs more GPU time and VRAM than Mobile; iGPU systems need testing.

## Campaign
- data/missions holds one act. No "hint" text in missions.gd or story_engine.gd.
- Ten phases need a shared mission schema (scope, objectives, 3 hints, evidence, grading) before content.
- Mission logic was not reviewed line by line.

## Plan (in order, with files)
1. Benchmark Mobile vs Forward+ on the GTX 1650 (F3), then choose. Changing the default also means updating project.godot and tests/validate_data.py.
2. Reflections: quality-based update rate (world/planar_reflection.gd), ReflectionProbe (travel.gd).
3. MultiMesh and visibility ranges (world/city_builder.gd).
4. Lighting and material profiles (world/atmosphere.gd, materials.gd).
5. Mission schema and hints (scripts/missions/, data/missions/), then phases C to H.
