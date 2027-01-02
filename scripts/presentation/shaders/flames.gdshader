shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Tongues of fire on upright quads that turn to the eye: three flat tones,
// licking upwards. Each copy's INSTANCE_CUSTOM is its delay (x), its seed (y)
// and how far the blow bends it along the ground (z, w). `age` 0..1 plays all.
uniform sampler2D flame_sheet : repeat_disable, filter_linear;
uniform sampler2D noise_erode : repeat_enable, filter_linear_mipmap;
uniform vec3 edge : source_color = vec3(0.88, 0.2, 0.06);
uniform vec3 body : source_color = vec3(1.0, 0.52, 0.12);
uniform vec3 heart : source_color = vec3(1.0, 0.93, 0.6);
uniform float age = 0.0;
// Share of the whole that the last copy waits.
uniform float wait = 0.35;
varying float mine;
varying float seed;

void vertex() {
	mine = clamp((age - INSTANCE_CUSTOM.x * wait) / (1.0 - wait), 0.0, 1.0);
	seed = INSTANCE_CUSTOM.y;
	vec3 foot = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz) * smoothstep(0.0, 0.22, mine);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - foot));
	vec3 at = foot + side * VERTEX.x * size + vec3(0.0, VERTEX.y * tall, 0.0);
	at.xz += INSTANCE_CUSTOM.zw * VERTEX.y * VERTEX.y * tall * 0.5;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	float high = 1.0 - UV.y;
	float frame = min(15.0, floor(mine * 16.0));
	vec2 uv = vec2(seed > 0.5 ? UV.x : 1.0 - UV.x, UV.y);
	vec2 cell = vec2(mod(frame, 4.0), floor(frame * 0.25));
	float heat = texture(flame_sheet, (cell + uv) * 0.25).r;
	float grain = texture(noise_erode, uv * 0.75 + vec2(seed, age)).r;
	heat *= 1.0 - smoothstep(0.58, 1.0, mine) * (1.4 - grain);
	ALBEDO = mix(mix(edge, body, smoothstep(0.42, 0.56, heat)), heart, smoothstep(0.76, 0.88, heat));
	ALPHA = smoothstep(0.06, 0.13, heat) * (0.96 - 0.24 * high) * (1.0 - smoothstep(0.9, 1.0, mine));
}
