shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Marks laid on the ground. UV.y runs from the middle (or the near end) to the
// rim. `fill` sweeps the warning outwards until the blow lands; `wave` above 0
// draws a single expanding ring instead: a thin front and the dust it drags.
#include "noise.gdshaderinc"
uniform vec3 tone : source_color = vec3(1.0, 0.25, 0.15);
uniform float fill = 0.0;
uniform float wave = 0.0;
uniform float alpha = 1.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	ALBEDO = tone;
	if (wave > 0.0) {
		// On a disc one metre out, measured from the place itself: UV bends at
		// every spoke of the mesh, and the front would show it.
		float far = length(at);
		vec2 round_it = at / max(far, 0.001);
		float front = wave - 0.05 * noise(round_it * 5.0 + 9.0);
		float inside = step(far, front);
		float edge = smoothstep(front - 0.07, front - 0.015, far) * inside;
		float drag = smoothstep(front - 0.42, front, far) * inside * smoothstep(0.35, 0.75, noise(round_it * 17.0 + far * 2.0));
		ALBEDO = mix(tone, vec3(1.0), edge * 0.45);
		ALPHA = clamp(edge * 0.95 + drag * drag * 0.5, 0.0, 1.0) * alpha;
	} else {
		float rim = smoothstep(0.93, 0.97, UV.y) + step(UV.y, fill) * 0.35 + 0.16;
		ALPHA = clamp(rim, 0.0, 1.0) * alpha;
	}
}
