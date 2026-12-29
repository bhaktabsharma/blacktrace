extends RefCounted
## Animated water shader with multi-octave ripples, Fresnel sky glint, and planar reflection support.

static func create() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D reflection_tex : source_color, hint_default_black;
uniform float use_reflection = 0.0;
uniform vec3 sky_reflect_color : source_color = vec3(0.18, 0.28, 0.38);
uniform vec3 deep_color : source_color = vec3(0.02, 0.11, 0.16);
uniform vec3 shallow_color : source_color = vec3(0.07, 0.28, 0.34);

float wave_h(vec2 p, float t) {
	return sin(p.x * 1.6 + t * 1.4) * 0.35 + cos(p.y * 2.1 - t * 1.1) * 0.35 + sin((p.x + p.y) * 3.2 + t * 2.0) * 0.18;
}

void fragment() {
	vec2 uv = UV * 24.0;
	float t = TIME;
	float h0 = wave_h(uv, t);
	float hx = wave_h(uv + vec2(0.14, 0.0), t);
	float hy = wave_h(uv + vec2(0.0, 0.14), t);
	vec2 slope = vec2((h0 - hx), (h0 - hy));
	vec3 n = normalize(vec3(slope.x * 1.9, slope.y * 1.9, 1.0));
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.6;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	vec3 water_base = mix(deep_color, shallow_color, clamp(h0 * 0.5 + 0.5, 0.0, 1.0));
	vec3 refl_col = sky_reflect_color * (0.55 + 0.65 * fresnel);
	if (use_reflection > 0.5) {
		vec2 refl_uv = clamp(vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + slope * 0.04, vec2(0.002), vec2(0.998));
		refl_col = mix(refl_col, texture(reflection_tex, refl_uv).rgb, 0.85);
	}

	ALBEDO = mix(water_base, refl_col, clamp(0.18 + fresnel * 0.78, 0.0, 0.92));
	ROUGHNESS = mix(0.05, 0.16, fresnel);
	METALLIC = 0.22;
	SPECULAR = 0.95;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
