shader_type spatial;
render_mode cull_disabled;
// Trees, roofs, rocks and banners: vertex colours in two soft steps, the loose
// parts (UV.x) moving in the wind. COLOR.a is how much a part glows. UV.y is
// what is painted on: 1 roof tiles, 2 masonry, 3 layered rock, 4 foliage, 5 bark. The painting
// fades where it would be finer than the pixels.
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
uniform float soft = 0.1;

varying vec3 spot;
varying vec3 side;

// 1 on the line between two of them, 0 elsewhere and in the distance.
float seam(float at, float width) {
	float blur = max(fwidth(at), 0.001);
	float off = abs(fract(at) - 0.5);
	return smoothstep(0.5 - width - blur, 0.5 - width + blur, off) * (1.0 - smoothstep(0.2, 0.6, blur));
}

float painted(float grain) {
	vec3 face = abs(side);
	float along = face.x > face.z ? spot.z : spot.x;
	if (grain > 4.5) {
		float ridge = (spot.x + spot.z) * 6.0 + sin(spot.y * 3.0 + spot.x * 5.0) * 0.34;
		return 1.05 - 0.19 * seam(ridge, 0.1) - 0.1 * seam(ridge * 0.53, 0.18);
	}
	if (grain > 3.5) {
		// Two sizes of overlapping brush marks, fixed to each tree.
		float detail = 1.0 - smoothstep(0.025, 0.14, length(fwidth(spot)));
		vec3 wave = sin(spot * vec3(24.0, 31.0, 27.0) + 1.7 * sin(spot.yzx * 16.0));
		float fleck = dot(wave, vec3(0.36)) + 0.28 * sin(dot(spot, vec3(43.0, -37.0, 54.0)));
		return 1.0 + detail * (0.12 * smoothstep(0.33, 0.55, fleck) - 0.12 * smoothstep(0.22, 0.6, -fleck));
	}
	if (grain < 1.5) {
		float rib = along * 2.4;
		float course = (face.x > face.z ? spot.x : spot.z) * 2.8;
		float roll = 0.16 * seam(rib - 0.075, 0.075) - 0.27 * seam(rib + 0.09, 0.095);
		float overlap = 0.09 * seam(course - 0.08, 0.05) - 0.18 * seam(course, 0.055);
		return face.y < 0.25 ? 0.68 + roll : 0.97 + roll + overlap;
	}
	if (grain < 2.5) {
		vec2 at = face.y > max(face.x, face.z) ? spot.xz : vec2(along, spot.y);
		float course = at.y * 1.9;
		float joint = max(seam(course, 0.05), seam(at.x * 0.95 + 0.5 * floor(course), 0.03));
		float block = fract(sin(dot(floor(vec2(at.x * 0.95 + 0.5 * floor(course), course)), vec2(17.3, 41.7))) * 1324.7);
		return 0.94 + 0.1 * block - 0.22 * joint + 0.09 * seam(course - 0.09, 0.045);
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
