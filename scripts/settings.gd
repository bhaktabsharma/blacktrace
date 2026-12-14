extends RefCounted
## Persistent graphics, camera, and audio settings tuned for low-to-mid PCs (< GTX 1650).

const PATH := "user://settings.json"

enum Quality { LOW = 0, MEDIUM = 1, HIGH = 2 }

static func load_data() -> Dictionary:
	var data := {
		"quality": Quality.MEDIUM,
		"fov": 78.0,
		"sensitivity": 0.0022,
		"mute": false,
		"largetext": false,
		"fps_cap": 60,
	}
	# Migrate legacy flag files if present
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

static func apply(tree: SceneTree, data: Dictionary = {}) -> Dictionary:
	if data.is_empty():
		data = load_data()
	var vp := tree.root
	var q := int(data.get("quality", Quality.MEDIUM))
	match q:
		Quality.LOW:
			vp.scaling_3d_scale = 0.75
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		Quality.MEDIUM:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		Quality.HIGH:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	Engine.max_fps = int(data.get("fps_cap", 60))
	AudioServer.set_bus_mute(0, bool(data.get("mute", false)))
	vp.content_scale_factor = 1.2 if bool(data.get("largetext", false)) else 1.0
	# Update shadows & glow dynamically on active scene
	for light in vp.find_children("*", "Light3D", true, false):
		if light is DirectionalLight3D:
			light.shadow_enabled = q >= Quality.MEDIUM
		elif light is OmniLight3D and light.has_meta("cast_shadow"):
			light.shadow_enabled = q >= Quality.MEDIUM
	for we in vp.find_children("*", "WorldEnvironment", true, false):
		if we.environment:
			we.environment.glow_enabled = q >= Quality.MEDIUM
			we.environment.fog_enabled = q >= Quality.MEDIUM
	var draw_dist: float = [90.0, 135.0, 220.0][clampi(q, 0, 2)]
	for cam in vp.find_children("*", "Camera3D", true, false):
		cam.far = draw_dist
	return data
