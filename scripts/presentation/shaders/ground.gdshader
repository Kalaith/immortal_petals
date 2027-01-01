shader_type spatial;
// A painted battlefield: two grasses in broad soft washes, worn paths between
// the camps, trodden earth about their paving, a river across the ford and
// wooded slopes beyond. Kept quiet, so that the crowd and the effects stand out.
#include "res://scripts/presentation/shaders/lamplight.gdshaderinc"
const int MOST = 24;
uniform vec3 grass_a : source_color = vec3(0.45, 0.62, 0.35);
uniform vec3 grass_b : source_color = vec3(0.34, 0.52, 0.33);
uniform vec3 earth : source_color = vec3(0.72, 0.6, 0.42);
uniform vec3 stone : source_color = vec3(0.66, 0.64, 0.6);
uniform vec3 water : source_color = vec3(0.35, 0.62, 0.72);
uniform vec4 paths[MOST];
uniform int path_count = 0;
uniform vec3 camps[MOST];
uniform int camp_count = 0;
// Middle and half-width along z; no river when the width is 0.
uniform vec2 river = vec2(0.0);
// 1 when the paths are cut stone and the first round has a blossom laid in it.
uniform float paved = 0.0;

// A land whose ground is partly shut (lie.gd): 1 by cliffs, 2 by thickets, 3 by houses, 4 by a lake, 5 by cloud. The
// maps hold metres inside the open, from the middle of a road and from water.
uniform float shut = 0.0;
// 1 where the water is molten metal, and the rock about it cracked and red.
uniform float molten = 0.0;
uniform vec2 lie_corner = vec2(0.0);
uniform vec2 lie_size = vec2(1.0);
uniform sampler2D open_map : filter_linear, repeat_disable;
uniform sampler2D road_map : filter_linear, repeat_disable;
uniform sampler2D water_map : filter_linear, repeat_disable;

varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float to_line(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return distance(p, a + along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

// Water over the ground: `bank` is metres from its edge, below 0 in it.
vec3 flood(vec3 base, vec2 at, float bank, float clear, float time) {
	float ripple = noise(vec2(at.x * 0.5 + time * 0.9, at.y * 1.7)) * 0.6 + noise(vec2(at.x * 1.3 + time * 1.4, at.y * 3.1)) * 0.4;
	vec3 flow = mix(water, water * 1.25 + 0.08, smoothstep(0.55, 0.72, ripple));
	flow = mix(mix(vec3(0.95, 0.98, 1.0), vec3(1.0, 0.86, 0.42), molten), flow, smoothstep(0.0, 0.4, -bank + (ripple - 0.5) * 0.5));
	base = mix(base, earth * 0.85, smoothstep(1.1, 0.5, bank));
	return mix(base, mix(flow, base, clear), step(bank, 0.0));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float broad = noise(at * 0.07) * 0.65 + noise(at * 0.23) * 0.35;
	float fine = noise(at * 1.9);
	vec3 base = mix(grass_a, grass_b, smoothstep(0.25, 0.72, broad));
	// Short brush strokes, lost in the distance.
	float stroke = noise(vec2(at.x * 2.6 + at.y * 1.5, at.y * 1.7 - at.x * 1.1));
	base *= 0.96 + 0.045 * smoothstep(0.45, 0.8, stroke) + 0.05 * fine;
	float wander = (noise(at * 0.35) - 0.5) * 2.6 + (fine - 0.5) * 0.7;
	float path = 99.0;
	for (int i = 0; i < path_count; i++) path = min(path, to_line(at, paths[i].xy, paths[i].zw));
	vec2 lie = (at - lie_corner) / lie_size;
	if (shut > 0.5) path = min(path, texture(road_map, lie).r);
	float worn = path + wander * 0.5;
	base = mix(base, mix(base, earth, 0.55) * 0.9, smoothstep(3.9, 2.7, worn) * (1.0 - paved));
	base = mix(base, earth * (0.9 + 0.14 * fine), smoothstep(2.8, 2.1, worn) * (1.0 - paved));
	// Two ruts where the carts go.
	base *= 1.0 - 0.045 * smoothstep(0.3, 0.1, abs(path - 0.85 + (fine - 0.5) * 0.2)) * step(path, 2.0) * (1.0 - paved);
	float camp = 99.0;
	for (int i = 0; i < camp_count; i++) camp = min(camp, distance(at, camps[i].xy) - camps[i].z);
	// Staggered stone with a sunlit bevel and dust caught in narrow joints.
	vec2 slab = at * vec2(0.62, 0.94);
	vec2 blur = max(fwidth(slab), vec2(0.001));
	slab.x += 0.5 * mod(floor(slab.y), 2.0);
	vec2 edge = fract(slab);
	vec2 gap = vec2(0.012, 0.018) * (0.7 + fine * 0.6);
	vec2 inside = smoothstep(gap - blur, gap + blur, min(edge, 1.0 - edge));
	float fade = 1.0 - smoothstep(0.06, 0.32, max(blur.x, blur.y));
	float joint = mix(1.0, inside.x * inside.y, fade);
	vec2 bevel = 1.0 - smoothstep(gap * 2.6 - blur, gap * 2.6 + blur, edge);
	float grain = (fine - 0.5) * 0.1 + (stroke - 0.5) * 0.06;
	float finish = 1.0 + grain + 0.13 * max(bevel.x, bevel.y) * joint * fade;
	vec3 paving = stone * (0.84 + 0.14 * hash(floor(slab))) * mix(0.68, 1.0, joint) * finish;
	// Moss and dust creep in from the edge.
	paving = mix(paving, base * 0.95, 0.28 * smoothstep(-4.5, -0.5, camp + wander * 0.8));
	base = mix(base, earth * (0.84 + 0.12 * fine), 0.75 * smoothstep(2.6, 0.2, camp + wander * 0.7) * (1.0 - paved));
	if (paved > 0.5) {
		// Clean slabs between two pale kerbs.
		vec3 cut = stone * (0.98 + 0.12 * hash(floor(slab) + 7.0)) * mix(0.7, 1.0, joint) * finish;
		vec3 kerb = stone * 1.22;
		base = mix(base, kerb, smoothstep(2.3, 2.25, path));
		base = mix(base, cut, smoothstep(2.0, 1.95, path));
		base = mix(base, kerb, smoothstep(0.05, 0.0, camp));
		base = mix(base, cut * 0.97, smoothstep(-0.35, -0.4, camp));
		// Round the old tree: five petals, a ring, and lotus points to the edge.
		vec2 from = at - camps[0].xy;
		float far = length(from);
		float turn = atan(from.x, from.y);
		float petal = 4.2 + 2.1 * abs(cos(turn * 2.5));
		float soft = fwidth(far) + 0.02;
		vec3 rose = vec3(0.86, 0.6, 0.64) * (0.94 + 0.1 * hash(floor(slab))) * mix(0.86, 1.0, joint) * finish;
		base = mix(base, kerb, smoothstep(petal + 0.18 + soft, petal + 0.18, far));
		base = mix(base, rose, smoothstep(petal + soft, petal, far));
		base = mix(base, kerb, smoothstep(0.14 + soft, 0.14, abs(far - 7.1)));
		float point = 8.0 * (1.0 - abs(fract(turn * 12.0 / TAU) - 0.5) * 2.0);
		base = mix(base, stone * 0.74, smoothstep(soft, 0.0, far - 7.25 - point * 0.16) * step(7.25, far));
	} else {
		base = mix(base, paving, smoothstep(0.35, 0.0, camp + wander * 0.35 + 1.0));
	}
	// Broken slivers of straw and grit disappear before they can shimmer.
	vec2 brush = vec2(at.x + at.y * 0.47, at.y - at.x * 0.47) * vec2(4.0, 9.0);
	float detail = 1.0 - smoothstep(0.18, 0.65, length(fwidth(brush)));
	float dab = noise(brush);
	base *= 1.0 + detail * mix(1.0, 0.42, paved) * (0.095 * smoothstep(0.67, 0.85, dab) - 0.09 * smoothstep(0.68, 0.86, 1.0 - dab));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (river.y > 0.0) {
		base = flood(base, at, abs(at.y - river.x - sin(at.x * 0.07) * 3.0) - river.y + wander * 0.25, 0.0, TIME);
	}
	if (shut > 0.5) {
		float open = texture(open_map, lie).r + wander * 0.16;
		float wet = texture(water_map, lie).r + wander * 0.25;
		float dry = smoothstep(0.5, 2.5, wet);
		if (shut > 3.5) {
			// Causeways of worn slabs, moss on the islands, and a pale kerb at the water.
			base = mix(paving * mix(0.9, 1.02, fine), base, smoothstep(5.4, 6.8, path + wander * 0.4) * smoothstep(-0.4, 0.4, camp));
			base = mix(base, stone * (1.08 + 0.1 * hash(floor(at * 0.8))), smoothstep(0.75, 0.68, open));
			base *= 1.0 - 0.3 * smoothstep(0.06, 0.0, abs(open - 0.74));
		} else if (shut > 2.5) {
			// A town is paved from wall to wall, worn pale where the carts go.
			vec3 street = paving * mix(0.8, 1.04, smoothstep(4.5, 1.5, path + wander * 0.4));
			base = mix(earth * (0.62 + 0.1 * fine), mix(street, base, smoothstep(0.6, 0.0, camp)), smoothstep(-0.5, -0.2, open));
		}
		// The foot of it lies in shade, then bare rock, or the dark of the bushes.
		base *= 1.0 - 0.2 * smoothstep(1.5, 0.0, open) * smoothstep(-0.6, 0.0, open) * dry;
		float strata = noise(vec2((at.x + at.y) * 0.5, world.y * 3.4)) * 0.6 + noise(at * 1.1) * 0.4;
		vec3 rock = mix(earth, stone, 0.55) * (0.5 + 0.44 * strata);
		float face = smoothstep(0.1, -0.35, open) * smoothstep(-2.9, -1.9, open + (strata - 0.5)) * dry;
		base = mix(base, rock, face * (shut < 1.5 ? 0.92 : 0.0));
		base = mix(base, grass_b * 0.66, smoothstep(0.1, -1.0, open) * (shut < 1.5 ? 0.3 : shut < 2.5 ? 0.85 : 0.0) * (1.0 - face) * dry);
		if (shut > 3.5) {
			float bank = open > -3.0 ? open + 0.1 : (world.y + 0.3) * 5.0;
			// Deeper water is darker, and far off it takes the colour of the sky.
			if (shut > 4.5) {
				// Slow white heaps, blue in their hollows, and the bridge's shadow on them.
				vec2 drift = at * 0.11 + vec2(TIME * 0.035, TIME * 0.012);
				float heap = noise(drift) * 0.6 + noise(drift * 2.7 + 4.0) * 0.28 + fine * 0.12;
				vec3 cloud = mix(water, vec3(0.83, 0.85, 0.93), smoothstep(0.3, 0.66, heap));
				base = mix(base, cloud * mix(0.62, 1.0, smoothstep(0.0, -3.2, open)), step(bank, 0.0));
			} else {
				base = mix(base, mix(flood(base, at, bank, 0.0, TIME * 0.35), water * 0.72, 0.45 * smoothstep(-0.4, -3.5, bank)), step(bank, 0.0));
			}
		}
		base = flood(base, at, wet, 0.55 * smoothstep(-0.2, 0.5, open), TIME);
	}
	base = mix(base, grass_b * vec3(0.72, 0.8, 0.76) * (0.9 + 0.2 * broad), smoothstep(1.0, 12.0, world.y) * step(shut, 4.5));
	if (molten > 0.5 && shut > 0.5) {
		float away = texture(water_map, lie).r + wander * 0.25;
		float ground_open = texture(open_map, lie).r;
		float crack = abs(noise(at * 0.55) - 0.5) + abs(noise(at * 1.3 + 9.0) - 0.5) * 0.45;
		float seam = smoothstep(0.07, 0.015, crack) * smoothstep(0.6, -1.2, ground_open) * (0.65 + 0.35 * sin(TIME * 1.3 + at.x * 0.3));
		float flowing = step(away, 0.0) * smoothstep(0.3, -0.3, ground_open);
		EMISSION = base * flowing * 0.75 + vec3(1.0, 0.3, 0.07) * (seam * 0.9 + 0.22 * smoothstep(5.0, 0.0, away) * (1.0 - flowing));
	}
	ALBEDO = in_lamplight(base, lamplit(at));
}
