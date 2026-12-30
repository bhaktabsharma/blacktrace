extends RefCounted
## Persistent graphics, camera, and audio settings with feature-tag separation:
## Windows (Mobile / Forward+): Low / Medium / High tuned for realistic visuals.
## Web (Compatibility / WebGL 2): Balanced defaults with bloom, color grading, fog, and optional planar reflections.

const Caps := preload("res://scripts/graphics/graphics_caps.gd")
const PATH := "user://settings.json"

enum Quality { LOW = 0, MEDIUM = 1, HIGH = 2 }

static func is_web() -> bool:
	return OS.has_feature("web")

static func load_data() -> Dictionary:
	var data := {
		"quality": Quality.MEDIUM,
		"fov": 78.0,
		"sensitivity": 0.0022,
		"mute": false,
		"largetext": false,
		"fps_cap": 60,
	}
	if FileAccess.file_exists("user://performance"):
		data.quality = Quality.LOW
	if FileAccess.file_exists("user://mute"):
		data.mute = true
	if FileAccess.file_exists("user://largetext"):
		data.largetext = true
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			for k in data:
				if parsed.has(k):
					data[k] = parsed[k]
	return data

static func save_data(data: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()

static func preset_config(quality: int, web_build: bool) -> Dictionary:
	if web_build:
		return {
			"scale": 0.85 if quality <= Quality.LOW else 1.0,
			"msaa": Viewport.MSAA_DISABLED,
			"fxaa": quality >= Quality.MEDIUM,
			"shadows": quality >= Quality.MEDIUM,
			"glow": quality >= Quality.MEDIUM,
			"fog": true,
			"ssao": false,
			"ssr": false,
			"volumetric_fog": false,
			"planar_reflections": quality >= Quality.MEDIUM,
			"color_grading": true,
			"draw_dist": 120.0 if quality >= Quality.MEDIUM else 95.0,
		}
	match clampi(quality, Quality.LOW, Quality.HIGH):
		Quality.LOW:
			return {
				"scale": 0.8,
				"msaa": Viewport.MSAA_DISABLED,
				"fxaa": false,
				"shadows": false,
				"glow": false,
				"fog": true,
				"ssao": false,
				"ssr": false,
				"volumetric_fog": false,
				"planar_reflections": false,
				"color_grading": true,
				"draw_dist": 100.0,
			}
		Quality.HIGH:
			return {
				"scale": 1.0,
				"msaa": Viewport.MSAA_2X,
				"fxaa": true,
				"shadows": true,
				"glow": true,
				"fog": true,
				"ssao": true,
				"ssr": true,
				"volumetric_fog": true,
				"planar_reflections": true,
				"color_grading": true,
				"draw_dist": 240.0,
			}
		_:
			return {
				"scale": 1.0,
				"msaa": Viewport.MSAA_DISABLED,
				"fxaa": true,
				"shadows": true,
				"glow": true,
				"fog": true,
				"ssao": true,
				"ssr": false,
				"volumetric_fog": true,
				"planar_reflections": true,
				"color_grading": true,
				"draw_dist": 155.0,
			}

static func apply(tree: SceneTree, data: Dictionary = {}) -> Dictionary:
	if data.is_empty():
		data = load_data()
	var vp := tree.root
	var q := int(data.get("quality", Quality.MEDIUM))
	var cfg := Caps.mask(preset_config(q, is_web()))

	vp.scaling_3d_scale = float(cfg.scale)
	vp.msaa_3d = int(cfg.msaa)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(cfg.fxaa) else Viewport.SCREEN_SPACE_AA_DISABLED
	Engine.max_fps = int(data.get("fps_cap", 60))
	AudioServer.set_bus_mute(0, bool(data.get("mute", false)))
	vp.content_scale_factor = 1.2 if bool(data.get("largetext", false)) else 1.0

	for light in vp.find_children("*", "Light3D", true, false):
		if light is DirectionalLight3D:
			light.shadow_enabled = bool(cfg.shadows)
			light.directional_shadow_max_distance = 100.0 if q >= Quality.HIGH else 60.0
		elif light is OmniLight3D and light.has_meta("cast_shadow"):
			light.shadow_enabled = bool(cfg.shadows)
	for we in vp.find_children("*", "WorldEnvironment", true, false):
		if we.environment:
			we.environment.glow_enabled = bool(cfg.glow)
			we.environment.fog_enabled = bool(cfg.fog)
			we.environment.ssao_enabled = bool(cfg.ssao)
			we.environment.ssr_enabled = bool(cfg.ssr)
			we.environment.volumetric_fog_enabled = bool(cfg.volumetric_fog)
			we.environment.adjustment_enabled = bool(cfg.color_grading)
	for pr in vp.find_children("*", "Node3D", true, false):
		if pr.has_method("register_material") and pr.has_method("set_enabled"):
			pr.set_enabled(bool(cfg.planar_reflections), 0.5 if q < Quality.HIGH else 0.65, 2 if q < Quality.HIGH else 1)
	for cam in vp.find_children("*", "Camera3D", true, false):
		if cam.get_parent() is SubViewport:
			continue
		cam.far = float(cfg.draw_dist)
	return data
