shader_type spatial;
render_mode cull_disabled;
// Trees, roofs, rocks and banners: vertex colours in two soft steps, the loose
// parts (UV.x) moving in the wind. COLOR.a is how much a part glows.
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
uniform float soft = 0.1;

void vertex() {
	VERTEX = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
}

void fragment() {
	// A leaf is lit the same from either side.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = COLOR.rgb * COLOR.a;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.45 - soft, 0.45 + soft, lit) * 0.8 + smoothstep(0.75, 0.9, lit) * 0.2;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
