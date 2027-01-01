shader_type spatial;
// A painted battlefield: two grasses in broad patches, worn paths between the
// camps, paving inside them, and a river across the ford.
const int MOST = 10;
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

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float broad = noise(at * 0.07) * 0.65 + noise(at * 0.23) * 0.35;
	float fine = noise(at * 1.9);
	vec3 base = mix(grass_a, grass_b, smoothstep(0.42, 0.56, broad));
	base *= 0.93 + 0.12 * step(0.62, fine) + 0.05 * noise(at * 7.0);
	float wander = (noise(at * 0.35) - 0.5) * 2.6 + (fine - 0.5) * 0.7;
	float path = 99.0;
	for (int i = 0; i < path_count; i++) path = min(path, to_line(at, paths[i].xy, paths[i].zw));
	base = mix(base, earth * (0.92 + 0.14 * fine), smoothstep(2.9, 2.3, path + wander * 0.5));
	float camp = 99.0;
	for (int i = 0; i < camp_count; i++) camp = min(camp, distance(at, camps[i].xy) - camps[i].z);
	vec2 slab = vec2(at.x + step(0.5, fract(at.y * 0.25)) * 1.0, at.y) * vec2(0.5, 0.5);
	float joint = step(0.045, fract(slab.x)) * step(0.045, fract(slab.y));
	vec3 paving = stone * (0.86 + 0.16 * hash(floor(slab))) * mix(0.72, 1.0, joint);
	base = mix(base, paving, smoothstep(0.35, 0.0, camp + wander * 0.35 + 1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (river.y > 0.0) {
		float bank = abs(at.y - river.x - sin(at.x * 0.07) * 3.0) - river.y + wander * 0.25;
		float ripple = noise(vec2(at.x * 0.5 + TIME * 0.9, at.y * 1.7)) * 0.6 + noise(vec2(at.x * 1.3 + TIME * 1.4, at.y * 3.1)) * 0.4;
		vec3 flow = mix(water, water * 1.25 + 0.08, smoothstep(0.55, 0.72, ripple));
		flow = mix(vec3(0.95, 0.98, 1.0), flow, smoothstep(0.0, 0.4, -bank + (ripple - 0.5) * 0.5));
		base = mix(base, earth * 0.85, smoothstep(1.1, 0.5, bank));
		base = mix(base, flow, step(bank, 0.0));
	}
	ALBEDO = base;
}
