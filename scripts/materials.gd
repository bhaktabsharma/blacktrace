extends RefCounted
## Cached procedural PBR materials with albedo, normal, roughness & metallic maps + HDR emissive bloom.

static var _cache := {}

static func _tex(img: Image, mipmaps := true) -> ImageTexture:
	if mipmaps:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _noise_tex(seed_val: int, freq: float, c1: Color, c2: Color, size := 256) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	noise.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			img.set_pixel(x, y, c1.lerp(c2, clampf(t, 0.0, 1.0)))
	return _tex(img)

static func _normal_tex(seed_val: int, freq: float, strength := 2.0, size := 128) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = freq
	noise.fractal_octaves = 3
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var h_l := noise.get_noise_2d(float(x - 1), float(y))
			var h_r := noise.get_noise_2d(float(x + 1), float(y))
			var h_u := noise.get_noise_2d(float(x), float(y - 1))
			var h_d := noise.get_noise_2d(float(x), float(y + 1))
			var n := Vector3((h_l - h_r) * strength, (h_u - h_d) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return _tex(img)

static func _normal_from_heights(heights: PackedFloat32Array, size: int, strength: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var yu := (y - 1 + size) % size
		var yd := (y + 1) % size
		for x in size:
			var xl := (x - 1 + size) % size
			var xr := (x + 1) % size
			var hl := heights[y * size + xl]
			var hr := heights[y * size + xr]
			var hu := heights[yu * size + x]
			var hd := heights[yd * size + x]
			var n := Vector3((hl - hr) * strength, (hu - hd) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return _tex(img)

static func wood_floor() -> StandardMaterial3D:
	if _cache.has("wood"):
		return _cache.wood
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.08
	noise.fractal_octaves = 4
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		var plank := (y / 32) % 2
		var board_var := float(((y / 32) * 37) % 10) * 0.02 - 0.1
		for x in size:
			var seam := (y % 32 == 0) or ((x + plank * 64) % 128 == 0)
			var g := (noise.get_noise_2d(float(x) * 0.35, float(y) * 2.4) + 1.0) * 0.5
			var col := Color(0.26, 0.17, 0.10).lerp(Color(0.43, 0.28, 0.16), clampf(g + board_var, 0.0, 1.0))
			var rv := lerpf(0.36, 0.58, 1.0 - g)
			var h := g * 0.4
			if seam:
				col = col.darkened(0.48)
				rv = 0.88
				h = -0.7
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
			heights[y * size + x] = h
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 1.8)
	mat.normal_scale = 0.65
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(4, 4, 1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache.wood = mat
	return mat

static func wall_plaster(tint := Color(0.76, 0.74, 0.70)) -> StandardMaterial3D:
	var key := "wall_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _noise_tex(23, 0.12, tint.darkened(0.05), tint.lightened(0.04), 128)
	mat.uv1_scale = Vector3(3, 2, 1)
	mat.roughness = 0.88
	_cache[key] = mat
	return mat

static func asphalt() -> StandardMaterial3D:
	if _cache.has("asphalt"):
		return _cache.asphalt
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.35
	noise.fractal_octaves = 4
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var col := Color(0.09, 0.10, 0.12).lerp(Color(0.18, 0.19, 0.21), t)
			var rv := lerpf(0.54, 0.86, t)
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_tex(42, 0.45, 1.8, 128)
	mat.normal_scale = 0.7
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(6, 8, 1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache.asphalt = mat
	return mat

static func sidewalk() -> StandardMaterial3D:
	if _cache.has("sidewalk"):
		return _cache.sidewalk
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.22
	noise.fractal_octaves = 4
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var seam := (x % 64 <= 1) or (y % 64 <= 1)
			var col := Color(0.32, 0.33, 0.36).lerp(Color(0.44, 0.45, 0.47), t)
			var rv := lerpf(0.66, 0.88, t)
			var h := t * 0.35
			if seam:
				col = col.darkened(0.32)
				rv = 0.94
				h = -0.65
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
			heights[y * size + x] = h
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 1.5)
	mat.normal_scale = 0.55
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(3, 8, 1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache.sidewalk = mat
	return mat

static func brick_facade(tint := Color(0.48, 0.24, 0.20)) -> StandardMaterial3D:
	var key := "brick_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 91
	noise.frequency = 0.24
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		var row := y / 16
		var offset := 16 if (row % 2 == 1) else 0
		for x in size:
			var mortar := (y % 16 < 2) or ((x + offset) % 32 < 2)
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var bseed := float(((row * 13 + ((x + offset) / 32) * 7) % 11)) * 0.02 - 0.1
			var col := tint.darkened(0.14).lerp(tint.lightened(0.12), clampf(t + bseed, 0.0, 1.0))
			var rv := lerpf(0.60, 0.82, t)
			var h := 0.5 + t * 0.25
			if mortar:
				col = Color(0.56, 0.55, 0.52).darkened(0.25 * (1.0 - t))
				rv = 0.94
				h = -0.5
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
			heights[y * size + x] = h
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 2.2)
	mat.normal_scale = 0.75
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(2, 2, 1)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat

static func concrete_panel(tint := Color(0.42, 0.44, 0.47)) -> StandardMaterial3D:
	var key := "conc_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 109
	noise.frequency = 0.18
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		for x in size:
			var t := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var seam := (x % 64 == 0) or (y % 64 == 0)
			var bolt := ((x % 64 == 8 or x % 64 == 56) and (y % 64 == 8 or y % 64 == 56))
			var col := tint.darkened(0.08).lerp(tint.lightened(0.08), t)
			var rv := lerpf(0.68, 0.90, t)
			var h := t * 0.25
			if seam:
				col = col.darkened(0.35)
				h = -0.6
			elif bolt:
				col = col.darkened(0.25)
				h = -0.3
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
			heights[y * size + x] = h
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 1.5)
	mat.normal_scale = 0.5
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(2, 2, 1)
	_cache[key] = mat
	return mat

static func corrugated_steel(tint := Color(0.26, 0.30, 0.36)) -> StandardMaterial3D:
	var key := "corr_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var noise := FastNoiseLite.new()
	noise.seed = 203
	noise.frequency = 0.2
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		for x in size:
			var rib := sin(float(x) * TAU / 16.0)
			var t := (noise.get_noise_2d(float(x), float(y) * 0.3) + 1.0) * 0.5
			var col := tint.darkened(0.12 * (1.0 - rib * 0.5)).lerp(tint.lightened(0.1), t * 0.4)
			var rv := lerpf(0.32, 0.58, t)
			alb.set_pixel(x, y, col)
			rgh.set_pixel(x, y, Color(rv, rv, rv))
			heights[y * size + x] = rib * 0.8 + t * 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 2.2)
	mat.normal_scale = 0.75
	mat.roughness_texture = _tex(rgh)
	mat.roughness = 1.0
	mat.metallic = 0.72
	mat.uv1_scale = Vector3(2, 2, 1)
	_cache[key] = mat
	return mat

static func glass_curtain(tint := Color(0.08, 0.16, 0.24), glow_color := Color(0.25, 0.68, 0.88), glow_energy := 0.85) -> StandardMaterial3D:
	var key := "glass_%s_%s_%.2f" % [tint.to_html(false), glow_color.to_html(false), glow_energy]
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var em := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rgh := Image.create(size, size, false, Image.FORMAT_L8)
	var met := Image.create(size, size, false, Image.FORMAT_L8)
	for y in size:
		var wy := y / 32
		for x in size:
			var wx := x / 32
			var frame := (x % 32 < 3) or (y % 32 < 4)
			var lit := not frame and ((wx * 7 + wy * 13) % 5 != 0)
			if frame:
				alb.set_pixel(x, y, Color(0.09, 0.11, 0.14))
				em.set_pixel(x, y, Color.BLACK)
				rgh.set_pixel(x, y, Color(0.35, 0.35, 0.35))
				met.set_pixel(x, y, Color(0.85, 0.85, 0.85))
			else:
				alb.set_pixel(x, y, tint)
				em.set_pixel(x, y, glow_color * (0.85 if ((wx + wy) % 2 == 0) else 0.45) if lit else Color.BLACK)
				rgh.set_pixel(x, y, Color(0.08, 0.08, 0.08))
				met.set_pixel(x, y, Color(0.25, 0.25, 0.25))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.roughness_texture = _tex(rgh)
	mat.metallic_texture = _tex(met)
	mat.roughness = 1.0
	mat.metallic = 1.0
	if glow_energy > 0.0:
		mat.emission_enabled = true
		mat.emission_texture = _tex(em)
		mat.emission_energy_multiplier = glow_energy
	mat.uv1_scale = Vector3(2, 3, 1)
	_cache[key] = mat
	return mat

static func marble_tile(tint := Color(0.74, 0.76, 0.78)) -> StandardMaterial3D:
	var key := "marble_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = 313
	noise.frequency = 0.04
	noise.fractal_octaves = 4
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(float(x), float(y))
			var vein := pow(1.0 - absf(sin(float(x) * 0.04 + n * 4.5)), 6.0)
			var col := tint.lerp(tint.darkened(0.28), vein * 0.55)
			if x % 64 == 0 or y % 64 == 0:
				col = col.darkened(0.22)
			alb.set_pixel(x, y, col)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.roughness = 0.16
	mat.metallic = 0.08
	mat.uv1_scale = Vector3(3, 3, 1)
	_cache[key] = mat
	return mat

static func server_chassis() -> StandardMaterial3D:
	if _cache.has("server_chassis"):
		return _cache.server_chassis
	var size := 128
	var alb := Image.create(size, size, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for y in size:
		for x in size:
			var vent := (y % 8 < 3) and (x % 16 > 2 and x % 16 < 14)
			var col := Color(0.05, 0.06, 0.08) if vent else Color(0.11, 0.12, 0.15)
			alb.set_pixel(x, y, col)
			heights[y * size + x] = -0.6 if vent else 0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(alb)
	mat.normal_enabled = true
	mat.normal_texture = _normal_from_heights(heights, size, 1.5)
	mat.metallic = 0.72
	mat.roughness = 0.34
	_cache.server_chassis = mat
	return mat

static func metal(tint := Color(0.48, 0.50, 0.54)) -> StandardMaterial3D:
	var key := "metal_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.68
	mat.roughness = 0.30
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

static func emissive(albedo: Color, glow_color: Color, energy := 1.8) -> StandardMaterial3D:
	var key := "em_%s_%s_%.1f" % [albedo.to_html(false), glow_color.to_html(false), energy]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = glow_color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.25
	_cache[key] = mat
	return mat
