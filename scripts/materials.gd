extends RefCounted
## Cached procedural PBR materials with normal maps (low-VRAM for < GTX 1650 GPUs).

static var _cache := {}

static func _noise_tex(seed_val: int, freq: float, c1: Color, c2: Color, size := 256) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			img.set_pixel(x, y, c1.lerp(c2, clampf(t, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

static func _normal_tex(seed_val: int, freq: float, strength := 2.0, size := 128) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var h_l := noise.get_noise_2d(float(x - 1), float(y))
			var h_r := noise.get_noise_2d(float(x + 1), float(y))
			var h_u := noise.get_noise_2d(float(x), float(y - 1))
			var h_d := noise.get_noise_2d(float(x), float(y + 1))
			var n := Vector3((h_l - h_r) * strength, (h_u - h_d) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return ImageTexture.create_from_image(img)

static func wood_floor() -> StandardMaterial3D:
	if _cache.has("wood"):
		return _cache.wood
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.08
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var plank := (y / 32) % 2
		for x in size:
			var v_seam := (y % 32 == 0) or ((x + plank * 64) % 128 == 0)
			var g := (noise.get_noise_2d(float(x) * 0.35, float(y) * 2.2) + 1.0) * 0.5
			var col := Color(0.28, 0.18, 0.11).lerp(Color(0.42, 0.27, 0.16), g)
			if v_seam:
				col = col.darkened(0.45)
			img.set_pixel(x, y, col)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(11, 0.12, 1.2)
	mat.normal_scale = 0.55
	mat.uv1_scale = Vector3(4, 4, 1)
	mat.roughness = 0.55
	_cache.wood = mat
	return mat

static func wall_plaster(tint := Color(0.76, 0.74, 0.70)) -> StandardMaterial3D:
	var key := "wall_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _noise_tex(23, 0.12, tint.darkened(0.06), tint.lightened(0.04), 128)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(23, 0.18, 1.0)
	mat.normal_scale = 0.35
	mat.uv1_scale = Vector3(3, 2, 1)
	mat.roughness = 0.85
	_cache[key] = mat
	return mat

static func asphalt() -> StandardMaterial3D:
	if _cache.has("asphalt"):
		return _cache.asphalt
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _noise_tex(42, 0.35, Color(0.11, 0.11, 0.13), Color(0.19, 0.19, 0.21), 256)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(42, 0.45, 1.6)
	mat.normal_scale = 0.65
	mat.uv1_scale = Vector3(6, 8, 1)
	mat.roughness = 0.68
	_cache.asphalt = mat
	return mat

static func sidewalk() -> StandardMaterial3D:
	if _cache.has("sidewalk"):
		return _cache.sidewalk
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.25
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var col := Color(0.36, 0.36, 0.38).lerp(Color(0.45, 0.45, 0.47), t)
			if x % 64 == 0 or y % 64 == 0:
				col = col.darkened(0.28)
			img.set_pixel(x, y, col)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(77, 0.3, 1.2)
	mat.normal_scale = 0.45
	mat.uv1_scale = Vector3(3, 8, 1)
	mat.roughness = 0.78
	_cache.sidewalk = mat
	return mat

static func metal(tint := Color(0.48, 0.50, 0.54)) -> StandardMaterial3D:
	var key := "metal_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.55
	mat.roughness = 0.35
	_cache[key] = mat
	return mat

static func flat(color: Color, rough := 0.75) -> StandardMaterial3D:
	var key := "flat_%s_%.2f" % [color.to_html(false), rough]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	_cache[key] = mat
	return mat

static func emissive(albedo: Color, glow_color: Color, energy := 1.6) -> StandardMaterial3D:
	var key := "em_%s_%s_%.1f" % [albedo.to_html(false), glow_color.to_html(false), energy]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = glow_color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.3
	_cache[key] = mat
	return mat
