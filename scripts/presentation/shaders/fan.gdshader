shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform sampler2D thrown_fan : repeat_disable, filter_linear_mipmap;
void fragment() {
	float blade = texture(thrown_fan, UV).r;
	ALBEDO = COLOR.rgb * (0.85 + 0.75 * blade);
	ALPHA = blade * COLOR.a;
}
