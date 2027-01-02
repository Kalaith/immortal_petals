shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A bird of fire: the wings beat by how far out a point is (UV.x), and feathers
// burn away towards their ends (UV.y).
#include "noise.gdshaderinc"
uniform vec3 edge : source_color = vec3(0.86, 0.16, 0.08);
uniform vec3 body : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 heart : source_color = vec3(1.0, 0.95, 0.66);
uniform float beat = 0.0;
uniform float alpha = 1.0;

void vertex() {
	float out_by = max(UV.x, 0.0);
	VERTEX.y += sin(beat) * out_by * out_by * 1.1;
}

void fragment() {
	float lick = noise(vec2(UV.x * 11.0, UV.y * 3.0 - beat * 0.5));
	// Long feathers, each rounded off at its own end and dark at its seam.
	float feather = abs(fract(UV.x * 9.0) - 0.5) * 2.0;
	float wing = step(0.0, UV.x);
	float heat = 1.02 - UV.y * 0.7 + (lick - 0.5) * 0.5 - max(UV.x, 0.0) * 0.1;
	heat -= wing * smoothstep(0.35, 1.0, UV.y) * feather * feather * 0.9;
	heat -= wing * smoothstep(0.82, 1.0, feather) * smoothstep(0.1, 0.5, UV.y) * 0.3;
	ALBEDO = mix(mix(edge, body, smoothstep(0.3, 0.42, heat)), heart, smoothstep(0.78, 0.9, heat));
	ALPHA = smoothstep(0.1, 0.2, heat) * alpha;
}
