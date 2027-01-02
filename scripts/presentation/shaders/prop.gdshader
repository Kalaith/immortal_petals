shader_type spatial;
render_mode cull_disabled;
// Trees, roofs, rocks and banners: vertex colours in two soft steps, the loose
// parts (UV.x) moving in the wind. COLOR.a is how much a part glows. UV.y is
// what is painted on: 1 roof tiles, 2 masonry, 3 layered rock, 4 foliage, 5 bark,
// 6 brick, 7 planks, 8 worked metal. The painting fades where it would be finer than the pixels.
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
#include "res://scripts/presentation/shaders/lamplight.gdshaderinc"
uniform float soft = 0.1;

varying vec3 spot;
varying vec3 side;
varying float lit_here;

// 1 on the line between two of them, 0 elsewhere and in the distance.
float seam(float at, float width) {
	float blur = max(fwidth(at), 0.001);
	float off = abs(fract(at) - 0.5);
	return smoothstep(0.5 - width - blur, 0.5 - width + blur, off) * (1.0 - smoothstep(0.2, 0.6, blur));
}

// UV.y holds 9 plus the height of the lantern panel's centre.
float lantern_paper(float centre) {
	float across = abs(side.x) > abs(side.z) ? spot.z : spot.x;
	vec2 p = vec2(across, spot.y - centre) / vec2(0.21, 0.18);
	float edge = max(abs(p.x), abs(p.y));
	float blur = max(fwidth(edge), 0.001);
	float frame = smoothstep(0.87 - blur, 0.87 + blur, edge);
	float diamond = abs(p.x) + abs(p.y);
	float lattice = seam((diamond - 0.58) / 2.0, 0.022);
	float ribs = seam(p.y * 4.0 + 0.5, 0.07);
	float paper = 1.0 - 0.34 * dot(p, p) - 0.12 * ribs;
	return mix(paper * (1.0 - 0.62 * lattice), 0.13, frame);
}

float painted(float grain) {
	vec3 face = abs(side);
	float along = face.x > face.z ? spot.z : spot.x;
	if (grain < -1.5) {
		// Small slate tiles follow the four slopes up to the peak.
		vec2 span = abs(spot.xz);
		float depth = max(span.x, span.y);
		float rib = min(span.x, span.y) * 10.5;
		float row = depth * 8.4;
		float ridge = seam((span.x - span.y) * 1.5, 0.035);
		float tile = 0.87 + 0.15 * seam(rib - 0.1, 0.1) - 0.29 * seam(rib, 0.08);
		tile += 0.12 * seam(row + 0.09, 0.06) - 0.28 * seam(row, 0.055);
		return mix(tile, 0.57, ridge);
	}
	if (grain < -0.5) {
		// Mottled granite with a recessed border around the foot.
		vec3 p = spot * 48.0;
		float vein = sin(p.y + 0.65 * p.x + sin(p.z + sin(p.x)));
		float fleck = sin(p.x * 2.7 + p.z) * sin(p.y * 3.1 - p.z * 2.4);
		float fade = 1.0 - smoothstep(0.35, 1.6, length(fwidth(p)));
		float border = face.y > 0.7 ? max(abs(spot.x), abs(spot.z)) - 0.25 : spot.y - 0.15;
		float trim = spot.y <= 0.201 ? seam(border * 2.0, 0.022) : 0.0;
		return 0.89 + fade * (0.095 * vein + 0.16 * fleck) - 0.32 * trim;
	}
	if (grain > 7.5) {
		// Hammer marks; the sheen is added where the eye is known.
		float marks = sin(spot.x * 31.0 + 2.0 * sin(spot.y * 19.0)) * sin(spot.z * 29.0 + 2.0 * sin(spot.y * 23.0));
		return 1.0 + 0.07 * marks * (1.0 - smoothstep(0.02, 0.1, length(fwidth(spot))));
	}
	if (grain > 6.5) {
		float over = face.y > max(face.x, face.z) ? spot.z : spot.y;
		float board = floor(over * 4.5);
		float vein = over * 34.0 + 1.6 * sin(along * 2.7 + board * 2.1);
		return 0.95 + 0.12 * fract(sin(board * 17.3) * 91.7) - 0.3 * seam(over * 4.5, 0.05) - 0.1 * seam(vein, 0.16);
	}
	if (grain > 5.5) {
		vec2 at = face.y > max(face.x, face.z) ? spot.xz : vec2(along, spot.y);
		float course = at.y * 5.6;
		vec2 brick = vec2(at.x * 2.7 + 0.5 * floor(course), course);
		float joint = max(seam(brick.y, 0.07), seam(brick.x, 0.035));
		float tone = fract(sin(dot(floor(brick), vec2(17.3, 41.7))) * 1324.7);
		return 0.88 + 0.24 * tone - 0.26 * joint;
	}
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
	lit_here = lamplit((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	VERTEX = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
}

void fragment() {
	// A leaf is lit the same from either side.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float paper = UV.y > 8.5 ? lantern_paper(UV.y - 9.0) : 1.0;
	ALBEDO = COLOR.rgb * (abs(UV.y) > 0.5 && UV.y < 8.5 ? painted(UV.y) : paper);
	if (UV.y > 7.5 && UV.y < 8.5) {
		// Metal keeps a hard streak of sky that moves as one walks by.
		vec3 back = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		ALBEDO *= 0.9 + 0.45 * smoothstep(0.1, 0.25, back.y) * (1.0 - smoothstep(0.55, 0.7, back.y));
	}
	ALBEDO = in_lamplight(ALBEDO, lit_here);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Windows and lamps are out where it is dark.
	EMISSION = COLOR.rgb * COLOR.a * paper * clamp(lit_here * 2.6, 0.04, 1.0);
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.45 - soft, 0.45 + soft, lit) * 0.8 + smoothstep(0.75, 0.9, lit) * 0.2;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
