shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Small things in flight, each a quad that turns to the eye and lies along its
// own way: sparks, petals, snow, embers, leaves, dust and rain. INSTANCE_CUSTOM
// is where a copy is thrown (xyz, metres) and its delay (w). `age` 0..1 plays
// all. `pull` draws them in to the middle instead, `swirl` carries them round it.
// `shape`: 0 streak, 1 petal, 2 snowflake, 3 ember, 4 leaf, 5 dust, 6 rain.
uniform sampler2D motes_sheet : repeat_disable, filter_linear;
uniform sampler2D dust_puffs : repeat_disable, filter_linear;
uniform sampler2D hit_star : repeat_disable, filter_linear;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform float age = 0.0;
uniform int shape = 0;
uniform float wait = 0.25;
uniform float fall = 0.0;
uniform float swirl = 0.0;
uniform float pull = 0.0;
uniform float long = 1.0;
uniform bool impact = false;
varying float star;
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
	star = impact && INSTANCE_ID == 0 ? 1.0 : 0.0;
	// The stationary impact quad uses its throw channel for the atlas index.
	seed = star > 0.5 ? INSTANCE_CUSTOM.x * 0.25 : fract(INSTANCE_CUSTOM.w * 7.31 + float(INSTANCE_ID) * 0.618);
	mine = clamp((age - INSTANCE_CUSTOM.w * wait) / (1.0 - wait), 0.0, 1.0);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 from = MODEL_MATRIX[3].xyz;
	vec3 throw = mat3(MODEL_MATRIX) * INSTANCE_CUSTOM.xyz / max(size, 0.001);
	vec3 middle = NODE_POSITION_WORLD;
	vec3 at = place(mine, from, throw, middle);
	vec3 way = place(mine + 0.03, from, throw, middle) - at;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at);
	way = length(way) < 0.0001 ? vec3(0.0, 1.0, 0.0) : normalize(way);
	if (star > 0.5) {
		at = middle;
		way = vec3(0.0, 1.0, 0.0);
	} else if (shape == 1 || shape == 2 || shape == 4) {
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
	if (star > 0.5) {
		at += (side * VERTEX.x + way * VERTEX.y) * size * (1.0 + mine);
	} else {
		at += side * VERTEX.x * size * now * thin + way * VERTEX.y * size * now * long;
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

vec2 frame_uv(float frame, vec2 grid, vec2 uv) {
	return (vec2(mod(frame, grid.x), floor(frame / grid.x)) + uv) / grid;
}

void fragment() {
	float ink;
	float fade = step(0.0001, mine) * (1.0 - smoothstep(0.7, 1.0, mine));
	if (star > 0.5) {
		ink = texture(hit_star, frame_uv(floor(seed * 4.0), vec2(2.0), UV)).r;
		fade *= 1.0 - smoothstep(0.15, 0.48, mine);
	} else if (shape == 5) {
		ink = texture(dust_puffs, frame_uv(min(7.0, floor(mine * 8.0)), vec2(4.0, 2.0), UV)).r;
		fade *= 0.55;
	} else {
		float frame = 7.0;
		if (shape == 1) frame = seed < 0.25 ? 1.0 : 0.0;
		if (shape == 2) frame = seed < 0.35 ? 3.0 : 2.0;
		if (shape == 3) frame = 4.0;
		if (shape == 4) frame = seed < 0.3 ? 6.0 : 5.0;
		ink = texture(motes_sheet, frame_uv(frame, vec2(4.0, 2.0), UV)).r;
	}
	ALBEDO = mix(tone, core, smoothstep(0.55, 1.0, ink));
	ALPHA = smoothstep(0.08, 0.52, ink) * fade;
}
