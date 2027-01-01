shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// A sweep of light. UV.x runs along the sweep, UV.y from its inner edge to its
// outer one; `age` 0..1 carries it across and wears it away.
uniform vec3 tone : source_color = vec3(1.0);
uniform float age = 0.0;
uniform float strength = 1.0;

void fragment() {
	float head = age * 1.7;
	float lit = smoothstep(head - 0.95, head, UV.x) * step(UV.x, head);
	float edge = pow(UV.y, 2.4);
	float streak = 0.75 + 0.25 * sin(UV.y * 46.0 + UV.x * 5.0);
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	ALBEDO = mix(tone, vec3(1.0), pow(UV.y, 9.0) * 0.8);
	ALPHA = clamp(lit * edge * streak * fade * strength, 0.0, 1.0);
}
