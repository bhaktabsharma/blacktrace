extends RefCounted
## Lightweight animated water shader with specular sun glints and Fresnel reflection (GTX 1650 friendly).

static func create() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.03, 0.14, 0.18);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.32, 0.36);

float wave_h(vec2 p, float t) {
	return sin(p.x * 1.6 + t * 1.4) * 0.35 + cos(p.y * 2.1 - t * 1.1) * 0.35 + sin((p.x + p.y) * 3.2 + t * 2.0) * 0.15;
}

void fragment() {
	vec2 uv = UV * 24.0;
	float t = TIME;
	float h0 = wave_h(uv, t);
	float hx = wave_h(uv + vec2(0.15, 0.0), t);
	float hy = wave_h(uv + vec2(0.0, 0.15), t);
	vec3 n = normalize(vec3((h0 - hx) * 1.8, (h0 - hy) * 1.8, 1.0));
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.65;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color, shallow_color, clamp(h0 * 0.5 + 0.5, 0.0, 1.0)) + vec3(0.18, 0.25, 0.30) * fresnel;
	ROUGHNESS = mix(0.08, 0.18, fresnel);
	METALLIC = 0.15;
	SPECULAR = 0.9;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
