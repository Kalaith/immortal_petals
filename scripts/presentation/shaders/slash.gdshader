shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A weapon's sweep, as a brush would leave it: a crescent, sharp and white at
// its outer edge, torn into bristles behind. UV.x runs along the sweep, UV.y
// from its inner edge to its outer one; `age` 0..1 carries it across and wears
// it away. Laid over and not added: on sand or snow added light is only white.
// `kind`: 0 plain, 1 frost, 2 fire, 3 wind, 4 thunder, 5 ink.
#include "noise.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform float age = 0.0;
uniform float strength = 1.0;
uniform int kind = 0;
// How long the sweep is for its width, to keep the bristles even.
uniform float stretch = 3.0;

void fragment() {
	float head = age * 1.75;
	float behind = head - UV.x;
	float along = UV.x * stretch;
	float bristle = noise(vec2(UV.y * 26.0, along * 0.9)) * 0.65 + noise(vec2(UV.y * 61.0, along * 1.7)) * 0.35;
	float tip = behind;
	if (kind == 1) {
		// Broken off in facets.
		tip += (hash(floor(vec2(UV.y * 7.0, along * 3.0))) - 0.5) * 0.16;
	} else if (kind == 4) {
		tip += (noise(vec2(UV.y * 9.0, along * 7.0)) - 0.5) * 0.2;
	}
	// Pointed where it began, where it ends and where the blade is now.
	float moon = smoothstep(0.0, 0.22, UV.x) * (1.0 - smoothstep(0.8, 1.0, UV.x)) * sqrt(clamp(behind * 5.0, 0.0, 1.0));
	moon *= (1.0 - clamp(behind, 0.0, 1.0) * 0.6) * (stretch > 6.0 ? 0.6 : 0.95);
	float c = (UV.y - 1.0 + moon) / max(moon, 0.01);
	if (kind == 2) {
		c += (noise(vec2(along * 3.0, UV.y * 5.0 - age * 7.0)) - 0.55) * 0.75 * (1.0 - UV.y * 0.7);
	} else if (kind == 3) {
		// Several thin currents rather than one blade.
		bristle = 0.5 + 0.5 * sin(UV.y * 34.0 + noise(vec2(along, UV.y * 2.0)) * 5.0);
	} else if (kind == 4) {
		c -= abs(noise(vec2(along * 5.0, UV.y * 6.0 + floor(age * 12.0))) - 0.5) * 0.7;
	}
	float worn = clamp(behind, 0.0, 1.0) * 0.75 + age * age * 0.75;
	float torn = smoothstep(worn - 0.12, worn + 0.16, bristle * 0.75 + c * 0.45);
	float shown = step(0.0, tip) * smoothstep(0.0, 0.16, c) * torn * (1.0 - smoothstep(0.7, 1.0, age));
	float bright = smoothstep(0.72, 0.9, c) * (1.0 - clamp(behind * 0.9, 0.0, 1.0));
	ALBEDO = mix(mix(tone * 0.72, tone, smoothstep(0.1, 0.55, c)), core, bright);
	ALPHA = clamp(shown * strength * (0.35 + 0.65 * c), 0.0, 1.0);
}
