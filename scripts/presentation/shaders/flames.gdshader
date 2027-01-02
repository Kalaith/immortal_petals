shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Tongues of fire on upright quads that turn to the eye: three flat tones,
// licking upwards. Each copy's INSTANCE_CUSTOM is its delay (x), its seed (y)
// and how far the blow bends it along the ground (z, w). `age` 0..1 plays all.
#include "noise.gdshaderinc"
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
	float across = UV.x * 2.0 - 1.0;
	vec2 at = vec2(UV.x * 3.6 + seed * 37.3, high * 2.0 - age * 3.6 + seed * 13.1);
	float lick = noise(at) * 0.65 + noise(at * 2.3 + vec2(0.0, -age * 2.0)) * 0.35;
	// A drop with its round end down, its point drawn about by the draught.
	float middle = (noise(vec2(seed * 9.0 - age * 3.0, high * 1.6)) - 0.5) * high * 1.1;
	float half_wide = 0.72 * sqrt(clamp(high * 5.0, 0.0, 1.0)) * (1.0 - high * 0.85);
	float body_of = 1.0 - abs(across - middle) / max(half_wide, 0.01);
	float heat = body_of * 0.8 + (lick - 0.5) * 1.1 - high * 0.22 + 0.12;
	heat -= smoothstep(0.75, 1.0, abs(across)) + smoothstep(0.85, 1.0, high);
	// Eaten away from the top as it dies.
	heat -= smoothstep(0.45, 1.0, mine) * (0.55 + high) + step(mine, 0.0) * 9.0;
	ALBEDO = mix(mix(edge, body, smoothstep(0.26, 0.34, heat)), heart, smoothstep(0.68, 0.78, heat));
	ALPHA = smoothstep(0.06, 0.13, heat) * (0.92 - 0.35 * high);
}
