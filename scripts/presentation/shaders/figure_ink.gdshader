shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The ink line round a figure, moving with its cloth (see the toolkit's
// draw/ink.gdshader, which this follows).
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
uniform vec4 ink : source_color = vec4(0.12, 0.08, 0.13, 1.0);
uniform float width = 0.009;
uniform float sink = 0.05;

void vertex() {
	vec3 at = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
	vec4 view = MODELVIEW_MATRIX * vec4(at + NORMAL * width, 1.0);
	view.xyz += normalize(view.xyz) * sink;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	ALBEDO = ink.rgb;
}
