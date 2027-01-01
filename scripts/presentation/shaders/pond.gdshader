shader_type spatial;
// Still water: deep in the middle, pale at the rim, slow glints moving over it.
// The mesh is a disc of radius 1, stretched by the node.
uniform vec3 deep : source_color = vec3(0.16, 0.42, 0.5);
uniform vec3 shallow : source_color = vec3(0.45, 0.72, 0.72);
varying vec2 disc;
varying vec2 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	disc = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float rim = length(disc);
	float ripple = noise(world * vec2(0.9, 2.2) + vec2(TIME * 0.25, TIME * 0.1)) * 0.6 + noise(world * vec2(2.1, 4.3) - vec2(TIME * 0.3, 0.0)) * 0.4;
	vec3 tone = mix(deep, shallow, smoothstep(0.45, 1.0, rim));
	tone = mix(tone, vec3(0.93, 0.9, 0.95), 0.35 * smoothstep(0.62, 0.72, ripple));
	ALBEDO = tone;
	EMISSION = tone * 0.12;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
