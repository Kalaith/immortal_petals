shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A bird of fire: the wings beat by how far out a point is (UV.x), and feathers
// burn away towards their ends (UV.y).
uniform sampler2D firebird_body : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D firebird_wing : source_color, repeat_disable, filter_linear_mipmap;
uniform float beat = 0.0;
uniform float alpha = 1.0;

void vertex() {
	float out_by = max(UV.x, 0.0);
	VERTEX.y += sin(beat) * out_by * out_by * 1.1;
}

void fragment() {
	vec4 art = UV.x < 0.0 ? texture(firebird_body, vec2(-UV.x, UV.y)) : texture(firebird_wing, UV);
	ALBEDO = art.rgb * (1.1 + 0.12 * sin(beat - UV.y * 9.0));
	ALPHA = art.a * alpha;
}
