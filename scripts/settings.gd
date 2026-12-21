extends RefCounted
## Persistent graphics, camera, and audio settings with feature-tag separation:
## Windows (Forward+): Low / Medium / High tuned for i5-1240P + GTX 1650 4 GB.
## Web (Compatibility / WebGL 2): Lightweight defaults targeting >= 30 FPS & < 80 MB.

const PATH := "user://settings.json"

enum Quality { LOW = 0, MEDIUM = 1, HIGH = 2 }

static func is_web() -> bool:
	return OS.has_feature("web")

static func load_data() -> Dictionary:
	var data := {
		"quality": Quality.LOW if is_web() else Quality.MEDIUM,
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
			"draw_dist": 95.0,
		}
	match clampi(quality, Quality.LOW, Quality.HIGH):
		Quality.LOW:
			return {
				"scale": 0.75,
				"msaa": Viewport.MSAA_DISABLED,
				"fxaa": false,
				"shadows": false,
				"glow": false,
				"fog": false,
				"ssao": false,
				"ssr": false,
				"volumetric_fog": false,
				"draw_dist": 90.0,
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
				"draw_dist": 220.0,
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
				"volumetric_fog": false,
				"draw_dist": 135.0,
			}

static func apply(tree: SceneTree, data: Dictionary = {}) -> Dictionary:
	if data.is_empty():
		data = load_data()
	var vp := tree.root
	var q := int(data.get("quality", Quality.MEDIUM))
	var cfg := preset_config(q, is_web())

	vp.scaling_3d_scale = float(cfg.scale)
	vp.msaa_3d = int(cfg.msaa)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(cfg.fxaa) else Viewport.SCREEN_SPACE_AA_DISABLED
	Engine.max_fps = int(data.get("fps_cap", 60))
	AudioServer.set_bus_mute(0, bool(data.get("mute", false)))
	vp.content_scale_factor = 1.2 if bool(data.get("largetext", false)) else 1.0

	for light in vp.find_children("*", "Light3D", true, false):
		if light is DirectionalLight3D:
			light.shadow_enabled = bool(cfg.shadows)
		elif light is OmniLight3D and light.has_meta("cast_shadow"):
			light.shadow_enabled = bool(cfg.shadows)
	for we in vp.find_children("*", "WorldEnvironment", true, false):
		if we.environment:
			we.environment.glow_enabled = bool(cfg.glow)
			we.environment.fog_enabled = bool(cfg.fog)
			we.environment.ssao_enabled = bool(cfg.ssao)
			we.environment.ssr_enabled = bool(cfg.ssr)
			we.environment.volumetric_fog_enabled = bool(cfg.volumetric_fog)
	for cam in vp.find_children("*", "Camera3D", true, false):
		cam.far = float(cfg.draw_dist)
	return data
