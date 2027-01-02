shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Small things in flight, each a quad that turns to the eye and lies along its
// own way: sparks, petals, snow, embers, leaves, dust and rain. INSTANCE_CUSTOM
// is where a copy is thrown (xyz, metres) and its delay (w). `age` 0..1 plays
// all. `pull` draws them in to the middle instead, `swirl` carries them round it.
// `shape`: 0 streak, 1 petal, 2 snowflake, 3 ember, 4 leaf, 5 dust, 6 rain.
#include "noise.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform float age = 0.0;
uniform int shape = 0;
uniform float wait = 0.25;
uniform float fall = 0.0;
uniform float swirl = 0.0;
uniform float pull = 0.0;
uniform float long = 1.0;
varying float mine;
varying float seed;

vec3 place(float t, vec3 from, vec3 throw, vec3 middle) {
	float eased = 1.0 - (1.0 - t) * (1.0 - t);
	vec3 at = from + throw * (shape == 6 ? t : eased) - vec3(0.0, fall * t * t, 0.0);
	vec2 out_by = (at.xz - middle.xz) * (1.0 - pull * t * t);
	float turn = swirl * eased;
	at.xz = middle.xz + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * out_by;
	return at;
}

void vertex() {
	seed = fract(INSTANCE_CUSTOM.w * 7.31 + float(INSTANCE_ID) * 0.618);
	mine = clamp((age - INSTANCE_CUSTOM.w * wait) / (1.0 - wait), 0.0, 1.0);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 from = MODEL_MATRIX[3].xyz;
	vec3 throw = mat3(MODEL_MATRIX) * INSTANCE_CUSTOM.xyz / max(size, 0.001);
	vec3 middle = NODE_POSITION_WORLD;
	vec3 at = place(mine, from, throw, middle);
	vec3 way = place(mine + 0.03, from, throw, middle) - at;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	way = length(way) < 0.0001 ? vec3(0.0, 1.0, 0.0) : normalize(way);
	if (shape == 1 || shape == 2 || shape == 4) {
		// These tumble, and do not point where they go.
		float turn = seed * TAU + mine * (4.0 + seed * 5.0);
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), eye));
		way = normalize(right * cos(turn) + cross(eye, right) * sin(turn));
	} else if (shape == 5) {
		way = vec3(0.0, 1.0, 0.0);
	}
	vec3 side = normalize(cross(way, eye) + vec3(0.00001));
	float now = shape == 5 ? 0.45 + mine * 0.8 : shape == 6 ? 1.0 : smoothstep(0.0, 0.08, mine) * (1.0 - smoothstep(0.5, 1.0, mine) * 0.85);
	float thin = shape == 1 || shape == 4 ? 0.35 + 0.65 * abs(cos(mine * 7.0 + seed * 9.0)) : 1.0;
	at += side * VERTEX.x * size * now * thin + way * VERTEX.y * size * now * long;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float there = step(0.0001, mine) * step(mine, 0.9999);
	float far = length(at);
	float solid = 0.0;
	float bright = 0.0;
	if (shape == 0 || shape == 6) {
		float taper = (1.0 - abs(at.y)) * (shape == 0 ? 0.5 - at.y * 0.5 + 0.25 : 0.5);
		solid = 1.0 - smoothstep(taper * 0.75, taper, abs(at.x));
		bright = 1.0 - smoothstep(taper * 0.25, taper * 0.6, abs(at.x));
	} else if (shape == 1) {
		float half_wide = 0.62 * sqrt(max(1.0 - at.y * at.y, 0.0)) * (0.75 + 0.25 * at.y);
		solid = step(abs(at.x), half_wide) * step(at.y, 0.88 + abs(at.x) * 0.5);
		bright = smoothstep(-0.1, 0.8, at.y);
	} else if (shape == 2) {
		float spoke = abs(sin(atan(at.y, at.x) * 3.0)) * far;
		solid = (1.0 - smoothstep(0.1, 0.18, spoke)) * step(far, 0.95) + step(far, 0.32);
		bright = 1.0 - far * 0.6;
	} else if (shape == 3) {
		solid = 1.0 - smoothstep(0.55, 0.7, abs(at.x) + abs(at.y));
		bright = 1.0 - smoothstep(0.1, 0.4, far);
	} else if (shape == 4) {
		solid = step(abs(at.x), 0.34 * (1.0 - at.y * at.y));
		bright = step(at.x, 0.0);
	} else {
		float puff = noise(at * 1.8 + seed * 40.0) * 0.6 + noise(at * 4.0 + seed * 20.0) * 0.3;
		solid = smoothstep(0.12, 0.3, 1.0 - far - puff * 0.55 - mine * 0.35) * 0.6;
		bright = smoothstep(-0.6, 0.8, -at.y) * 0.7;
	}
	ALBEDO = mix(tone, core, clamp(bright, 0.0, 1.0));
	ALPHA = clamp(solid, 0.0, 1.0) * there * (1.0 - smoothstep(0.7, 1.0, mine));
}
