shader_type spatial;
render_mode cull_disabled;
// Trees, roofs, rocks and banners: vertex colours in two soft steps, the loose
// parts (UV.x) moving in the wind. COLOR.a is how much a part glows. UV.y is
// what is painted on: 1 roof tiles, 2 masonry, 3 layered rock. The painting
// fades where it would be finer than the pixels.
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
uniform float soft = 0.1;

varying vec3 spot;
varying vec3 side;

// 1 on the line between two of them, 0 elsewhere and in the distance.
float seam(float at, float width) {
	float blur = fwidth(at);
	float off = abs(fract(at) - 0.5);
	return smoothstep(0.5 - width - blur, 0.5 - width + blur, off) * (1.0 - smoothstep(0.2, 0.6, blur));
}

float painted(float grain) {
	vec3 face = abs(side);
	float along = face.x > face.z ? spot.z : spot.x;
	if (grain < 1.5) return 1.0 - 0.3 * seam(along * 2.4, 0.16) - 0.12 * seam(spot.y * 3.0, 0.12);
	if (grain < 2.5) {
		vec2 at = face.y > max(face.x, face.z) ? spot.xz : vec2(along, spot.y);
		float course = at.y * 1.9;
		float joint = max(seam(course, 0.05), seam(at.x * 0.95 + 0.5 * floor(course), 0.03));
		return 1.0 - 0.2 * joint;
	}
	float layer = spot.y * 0.16 + sin(spot.x * 0.3) * 0.12 + sin(spot.z * 0.24) * 0.12;
	return 0.9 + 0.1 * smoothstep(0.35, 0.5, abs(fract(layer) - 0.5)) + 0.06 * sin(layer * 2.1);
}

void vertex() {
	spot = VERTEX;
	side = NORMAL;
	VERTEX = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
}

void fragment() {
	// A leaf is lit the same from either side.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb * (UV.y > 0.5 ? painted(UV.y) : 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = COLOR.rgb * COLOR.a;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.45 - soft, 0.45 + soft, lit) * 0.8 + smoothstep(0.75, 0.9, lit) * 0.2;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
