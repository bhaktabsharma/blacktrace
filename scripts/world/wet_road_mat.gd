extends RefCounted
## PBR Wet Asphalt shader with procedural puddles, rain ripples, and planar reflection sampling.

static func create() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D reflection_tex : source_color, hint_default_black;
uniform float use_reflection = 0.0;
uniform float wetness = 0.58;
uniform vec3 sky_reflect_color : source_color = vec3(0.10, 0.16, 0.24);
uniform vec3 dry_asphalt : source_color = vec3(0.11, 0.12, 0.14);
uniform vec3 wet_asphalt : source_color = vec3(0.04, 0.045, 0.055);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float grain = vnoise(wp * 28.0) * 0.65 + vnoise(wp * 75.0) * 0.35;
	float puddle_noise = fbm(wp * 0.22 + vec2(3.1, 7.4));
	float puddle = smoothstep(0.68 - wetness * 0.34, 0.80 - wetness * 0.28, puddle_noise);

	// Subtle tire tracks along main road (x around +/- 2.6)
	float track = exp(-pow(abs(v_world_pos.x) - 2.6, 2.0) * 1.4) * 0.25;
	puddle = clamp(puddle + track * wetness * 0.4, 0.0, 1.0);

	// Raindrop ripples inside puddles when wetness is high
	float ripple = 0.0;
	if (wetness > 0.68 && puddle > 0.15) {
		vec2 rp = wp * 2.4;
		vec2 cell = floor(rp);
		vec2 local = fract(rp) - 0.5;
		float phase = fract(TIME * 1.6 + hash21(cell));
		float dist = length(local);
		ripple = sin((dist - phase * 0.48) * 38.0) * exp(-dist * 7.0) * (1.0 - phase) * 0.22 * puddle;
	}

	float gx = vnoise((wp + vec2(0.03, 0.0)) * 28.0);
	float gz = vnoise((wp + vec2(0.0, 0.03)) * 28.0);
	vec2 bump = mix(vec2(grain - gx, grain - gz) * 1.6, vec2(ripple), puddle);
	NORMAL_MAP = normalize(vec3(bump.x, bump.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.65, 0.18, puddle);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec2 refl_uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + bump * 0.025;
	refl_uv = clamp(refl_uv, vec2(0.002), vec2(0.998));

	vec3 base_col = mix(dry_asphalt + (grain - 0.5) * 0.045, wet_asphalt, clamp(wetness * 0.7 + puddle * 0.5, 0.0, 1.0));
	vec3 env_refl = sky_reflect_color * (0.45 + 0.85 * fresnel);
	if (use_reflection > 0.5) {
		vec3 planar = texture(reflection_tex, refl_uv).rgb;
		env_refl = mix(env_refl, planar, 0.82);
	}

	float refl_strength = clamp(puddle * (0.38 + 0.55 * fresnel) + wetness * fresnel * 0.25, 0.0, 0.92);
	ALBEDO = mix(base_col, env_refl, refl_strength * 0.75);
	ROUGHNESS = mix(0.80 - wetness * 0.16, 0.05, puddle);
	METALLIC = mix(0.04, 0.18, puddle);
	SPECULAR = mix(0.45, 0.95, puddle);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
