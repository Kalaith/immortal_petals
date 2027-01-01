shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A tongue of fire on an upright quad: three flat tones, as the props are
// lit, licking upwards. `draught` is the bellows' breath, `seed` sets one
// sheet of it apart from the next.
uniform vec3 edge : source_color = vec3(0.93, 0.27, 0.08);
uniform vec3 body : source_color = vec3(1.0, 0.56, 0.14);
uniform vec3 heart : source_color = vec3(1.0, 0.93, 0.6);
uniform float draught = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float high = 1.0 - UV.y;
	float across = UV.x * 2.0 - 1.0;
	vec2 at = vec2(UV.x * 4.5 + seed * 7.3, high * 2.2 - TIME * 1.9 + seed * 3.1);
	float lick = noise(at) * 0.65 + noise(at * 2.1 + vec2(0.0, -TIME)) * 0.35;
	float heat = (1.0 - across * across) * 0.85 + lick * 0.75 - high * (1.35 - 0.3 * draught) - 0.18;
	// Nothing reaches the quad's own border.
	heat -= smoothstep(0.8, 1.0, abs(across)) + smoothstep(0.85, 1.0, high);
	ALBEDO = mix(mix(edge, body, smoothstep(0.28, 0.34, heat)), heart, smoothstep(0.62 - 0.1 * draught, 0.7, heat));
	ALPHA = smoothstep(0.1, 0.16, heat) * 0.95;
}
