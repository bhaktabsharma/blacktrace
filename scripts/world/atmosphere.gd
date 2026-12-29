extends RefCounted
## Cinematic atmosphere: ACES tonemapping, dynamic color grading LUTs, HDR emissive bloom,
## volumetric fog (desktop), and WebGL2-safe volumetric light-shaft cones.

static var _luts := {}

static func configure_environment(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0

	# HDR Emissive Bloom
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.62
	env.glow_strength = 0.92
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 0.85
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, true)
	env.set_glow_level(1, true)
	env.set_glow_level(2, true)
	env.set_glow_level(4, true)

	# Atmospheric distance + height fog
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0085
	env.fog_aerial_perspective = 0.65
	env.fog_height = -1.5
	env.fog_height_density = 0.045

	# Volumetric fog (applied on Mobile/Desktop High+Medium via Settings)
	env.volumetric_fog_density = 0.016
	env.volumetric_fog_albedo = Color(0.58, 0.70, 0.84)
	env.volumetric_fog_emission = Color(0.03, 0.05, 0.08)
	env.volumetric_fog_emission_energy = 0.25
	env.volumetric_fog_anisotropy = 0.58
	env.volumetric_fog_length = 85.0
	env.volumetric_fog_detail_spread = 2.0

	# Color grading adjustments
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.10
	env.adjustment_color_correction = _get_lut("day")

static func _get_lut(mood: String) -> GradientTexture1D:
	if _luts.has(mood):
		return _luts[mood]
	var grad := Gradient.new()
	match mood:
		"night":
			# Cool cyber-noir shadows (indigo/teal) -> crisp silver highlights
			grad.colors = PackedColorArray([Color(0.01, 0.02, 0.05), Color(0.18, 0.28, 0.42), Color(0.62, 0.72, 0.84), Color(0.96, 0.99, 1.0)])
			grad.offsets = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
		"golden":
			# Warm amber-copper golden hour grading
			grad.colors = PackedColorArray([Color(0.03, 0.02, 0.04), Color(0.38, 0.25, 0.22), Color(0.86, 0.68, 0.50), Color(1.0, 0.94, 0.86)])
			grad.offsets = PackedFloat32Array([0.0, 0.28, 0.70, 1.0])
		"rain":
			# Desaturated steel-cyan neo-noir overcast
			grad.colors = PackedColorArray([Color(0.02, 0.03, 0.04), Color(0.24, 0.30, 0.36), Color(0.64, 0.70, 0.76), Color(0.92, 0.96, 1.0)])
			grad.offsets = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
		_:
			# Filmic daylight contrast
			grad.colors = PackedColorArray([Color(0.02, 0.025, 0.035), Color(0.30, 0.32, 0.36), Color(0.75, 0.77, 0.79), Color(1.0, 0.99, 0.97)])
			grad.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	var tex := GradientTexture1D.new()
	tex.gradient = grad
	tex.width = 128
	_luts[mood] = tex
	return tex

static func apply_mood(env: Environment, mood: String, heat: int = 0) -> void:
	if env == null:
		return
	env.adjustment_color_correction = _get_lut(mood)
	match mood:
		"night":
			env.adjustment_contrast = 1.15
			env.adjustment_saturation = 1.12
			env.fog_density = 0.011
			env.volumetric_fog_density = 0.022
			env.volumetric_fog_albedo = Color(0.22, 0.34, 0.52)
			env.glow_intensity = 0.72
		"golden":
			env.adjustment_contrast = 1.10
			env.adjustment_saturation = 1.16
			env.fog_density = 0.008
			env.volumetric_fog_density = 0.018
			env.volumetric_fog_albedo = Color(0.88, 0.64, 0.44)
			env.glow_intensity = 0.64
		"rain":
			env.adjustment_contrast = 1.12
			env.adjustment_saturation = 0.96
			env.fog_density = 0.016
			env.volumetric_fog_density = 0.028
			env.volumetric_fog_albedo = Color(0.45, 0.54, 0.64)
			env.glow_intensity = 0.75
		_:
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 1.08
			env.fog_density = 0.0055
			env.volumetric_fog_density = 0.010
			env.volumetric_fog_albedo = Color(0.68, 0.76, 0.86)
			env.glow_intensity = 0.55
	if heat >= 4:
		env.adjustment_contrast += 0.06

static func make_light_cone(color := Color(1.0, 0.85, 0.58), height := 3.3, radius := 1.45) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 14
	cyl.cap_top = false
	cyl.cap_bottom = false
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 cone_color : source_color = vec3(1.0, 0.85, 0.58);
uniform float intensity = 0.12;
void fragment() {
	float vfade = smoothstep(0.0, 0.85, 1.0 - UV.y) * smoothstep(0.0, 0.18, UV.y);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	ALBEDO = cone_color * intensity * vfade * edge;
	ALPHA = clamp(vfade * edge * intensity * 2.2, 0.0, 0.45);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("cone_color", color)
	smat.set_shader_parameter("intensity", 0.11)
	cyl.material = smat
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
