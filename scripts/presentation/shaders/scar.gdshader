shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What a blow leaves on the ground for a moment, on a disc one metre out that is
// scaled to `size` metres. `age` 0..1 spreads it from the middle and wears it off.
// `kind`: 0 cracked ground, 1 frost, 2 scorched, 3 wind, 4 thunder, 5 a casting circle.
#include "noise.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform int kind = 0;
uniform float size = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;
// Radians of the disc, about +Z, that are marked.
uniform float wide = 6.3;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

// How near the line between two cells of a broken sheet is: 0 on it.
float cracks(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_by = vec2(float(x), float(y));
			vec2 spot = step_by + vec2(hash(cell + step_by), hash(cell + step_by + 17.0)) - inside;
			float far = dot(spot, spot);
			if (far < nearest) {
				second = nearest;
				nearest = far;
			} else if (far < second) {
				second = far;
			}
		}
	}
	return sqrt(second) - sqrt(nearest);
}

float line(float value, float half_wide) {
	float soft = fwidth(value) + 0.0005;
	return 1.0 - smoothstep(half_wide, half_wide + soft, abs(value));
}

void fragment() {
	float far = length(at);
	float turn = atan(at.x, at.y);
	vec2 ground = at * size + seed * 31.0;
	float rough = noise(ground * 1.4);
	float spread = smoothstep(0.0, 0.16, age);
	float rim = spread * (0.8 + 0.2 * rough);
	float inside = 1.0 - smoothstep(rim - 0.06, rim, far);
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	float shown = 0.0;
	vec3 colour = tone;
	if (kind == 0) {
		float split = 1.0 - smoothstep(0.03, 0.09 + 0.05 * (1.0 - far), cracks(ground * 0.95 + rough * 0.4));
		shown = split * (1.0 - far) * 1.3;
	} else if (kind == 1) {
		float split = cracks(ground * 0.8);
		float vein = 1.0 - smoothstep(0.02, 0.07, split);
		float grain = smoothstep(0.35, 0.8, noise(ground * 5.0) * 0.5 + far * 0.6);
		shown = 0.34 + vein * 0.5 + grain * 0.35;
		colour = mix(tone, core, clamp(vein + grain * 0.6, 0.0, 1.0));
	} else if (kind == 2) {
		float glow = 1.0 - smoothstep(0.02, 0.13, cracks(ground * 1.1 + rough * 0.5));
		glow *= 1.0 - smoothstep(0.25, 0.75, age);
		shown = (0.55 - 0.35 * far) * (0.6 + 0.6 * rough) + glow * 0.8;
		colour = mix(vec3(0.13, 0.07, 0.06), mix(tone, core, glow * 0.6), glow);
	} else if (kind == 3) {
		float arms = sin(turn * 5.0 - log(far + 0.06) * 4.5 + age * 16.0);
		shown = smoothstep(0.45, 0.95, arms + (rough - 0.5) * 0.6) * smoothstep(0.05, 0.3, far) * 0.7;
		colour = mix(tone, core, smoothstep(0.8, 1.0, arms));
	} else if (kind == 4) {
		float jump = floor(age * 14.0) * 3.7;
		float vein = abs(noise(vec2(turn * 3.2 + jump, far * size * 0.9)) - 0.5) + abs(noise(ground * 1.7 + jump) - 0.5) * 0.5;
		float fork = 1.0 - smoothstep(0.02, 0.09, vein);
		shown = fork + (1.0 - far) * 0.28;
		colour = mix(tone, core, fork * 0.8);
	} else {
		// Two rings, eight gates of three bars each, and a star that turns against them.
		inside = step(far, spread);
		float slow = turn + age * 1.6;
		shown = max(line(far - 0.97, 0.012), line(far - 0.72, 0.008));
		float gate = (fract(slow / TAU * 8.0) - 0.5) * TAU / 8.0 * far;
		for (int bar = 0; bar < 3; bar++) {
			float broken = step(0.5, hash(vec2(floor(slow / TAU * 8.0), float(bar))));
			float there = line(far - 0.785 - float(bar) * 0.06, 0.016) * step(abs(gate), 0.15);
			shown = max(shown, there * (1.0 - broken * step(abs(gate), 0.025)));
		}
		for (int square = 0; square < 2; square++) {
			float back = -age * 1.2 + float(square) * PI * 0.25;
			vec2 turned = mat2(vec2(cos(back), sin(back)), vec2(-sin(back), cos(back))) * at;
			shown = max(shown, line(max(abs(turned.x), abs(turned.y)) - 0.49, 0.007));
		}
		shown = shown * 0.9 + 0.1 * smoothstep(0.2, 1.0, far);
		colour = mix(tone, core, 0.25);
	}
	float sweep = 1.0 - smoothstep(wide * 0.5 - 0.12, wide * 0.5, abs(turn) * step(wide, 6.2));
	ALBEDO = colour;
	ALPHA = clamp(shown * inside * fade * sweep, 0.0, 0.95);
}
