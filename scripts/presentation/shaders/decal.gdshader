shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Marks laid on the ground. UV.y runs from the middle (or the near end) to the
// rim. `fill` sweeps the warning outwards until the blow lands; `wave` above 0
// draws a single expanding ring instead.
uniform vec3 tone : source_color = vec3(1.0, 0.25, 0.15);
uniform float fill = 0.0;
uniform float wave = 0.0;
uniform float alpha = 1.0;

void fragment() {
	ALBEDO = tone;
	if (wave > 0.0) {
		float ring = smoothstep(wave - 0.3, wave, UV.y) * step(UV.y, wave);
		ALPHA = ring * ring * alpha;
	} else {
		float rim = smoothstep(0.93, 0.97, UV.y) + step(UV.y, fill) * 0.35 + 0.16;
		ALPHA = clamp(rim, 0.0, 1.0) * alpha;
	}
}
