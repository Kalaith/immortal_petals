shader_type spatial;
// Everything a figure is made of: vertex colours lit in two soft steps with a
// bright rim. COLOR.a is how much a part glows of itself. `flash` whitens a
// body that was just struck; `tint` lays frost, fire or a fading ghost on it.
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
uniform float flash = 0.0;
uniform vec4 tint : source_color = vec4(0.0);
uniform vec3 rim : source_color = vec3(1.0, 0.95, 0.85);
uniform float rim_power = 0.35;
uniform float glow = 1.0;
uniform float material_exposure = 1.0;
uniform float soft_shading = 0.0;

void vertex() {
	VERTEX = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
}

void fragment() {
	vec3 base = mix(COLOR.rgb, tint.rgb, tint.a);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = base * material_exposure;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = base * COLOR.a * glow + rim * edge * rim_power + vec3(flash) + tint.rgb * tint.a * 0.35;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.42, 0.52, lit) * 0.75 + smoothstep(0.72, 0.82, lit) * 0.25;
	DIFFUSE_LIGHT += mix(band, 0.28 + 0.72 * smoothstep(0.15, 0.9, lit), soft_shading) * ATTENUATION * LIGHT_COLOR / PI;
}
