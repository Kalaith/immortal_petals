shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Water so still that she walks on it: a clear sheet over a sunken floor, pale
// where it is looked along and clear where it is looked into. Only what moves
// on it marks it, by rings (x, z, when it began, how strong).
const int MOST = 16;
uniform vec3 sky : source_color = vec3(0.82, 0.89, 0.93);
uniform vec3 deep : source_color = vec3(0.2, 0.36, 0.44);
uniform vec4 rings[MOST];
uniform float now = 0.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float along = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float line = 0.0;
	for (int i = 0; i < MOST; i++) {
		float age = now - rings[i].z;
		if (rings[i].w <= 0.0 || age < 0.0 || age > 1.8) continue;
		float away = distance(world, rings[i].xy);
		float reach = 0.3 + age * 2.1;
		float fade = (1.0 - age / 1.8) * rings[i].w;
		line += fade * (smoothstep(0.13, 0.0, abs(away - reach)) + 0.5 * smoothstep(0.1, 0.0, abs(away - reach * 0.6)));
	}
	// Long faint bands, as of a sky nobody is looking at.
	float band = 0.5 + 0.5 * sin(world.y * 0.55 + sin(world.x * 0.21) * 1.4);
	ALBEDO = mix(deep, sky, 0.35 + 0.55 * along + 0.07 * band) + vec3(0.5) * min(line, 1.0);
	ALPHA = clamp(0.3 + 0.55 * along + 0.55 * min(line, 1.0), 0.0, 0.94);
}
