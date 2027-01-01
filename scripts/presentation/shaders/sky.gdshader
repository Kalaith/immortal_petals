shader_type sky;
// A painted sky: three bands of colour, a pale sun and long brushed clouds.
uniform vec3 high : source_color = vec3(0.35, 0.58, 0.82);
uniform vec3 low : source_color = vec3(0.85, 0.9, 0.9);
uniform vec3 cloud : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 sun : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 towards = vec3(0.4, 0.45, -0.8);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 base = mix(low, high, pow(up, 0.55));
	float near = dot(EYEDIR, normalize(towards));
	base += sun * (smoothstep(0.9965, 0.998, near) * 0.5 + pow(max(near, 0.0), 24.0) * 0.28);
	if (EYEDIR.y > 0.02) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.18);
		float drift = noise(vec2(at.x * 0.9 + TIME * 0.012, at.y * 2.6)) * 0.6 + noise(vec2(at.x * 2.3 + TIME * 0.02, at.y * 6.0)) * 0.3 + noise(at * 9.0) * 0.1;
		base = mix(base, cloud, smoothstep(0.52, 0.68, drift) * smoothstep(0.02, 0.2, EYEDIR.y) * 0.8);
	}
	COLOR = base;
}
