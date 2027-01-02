shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Ribbons of light: UV.x runs along one, UV.y across it. With `flow` they stream
// along themselves and thin out (wind); without, they stand, flicker and go
// (lightning). A copy's INSTANCE_CUSTOM.x is its delay, of which the last waits
// `wait` of the whole.
uniform sampler2D slash_wisps : repeat_enable, filter_linear_mipmap;
uniform sampler2D lightning_strip : repeat_enable, filter_linear;
uniform sampler2D noise_flow : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform float age = 0.0;
uniform float wait = 0.0;
uniform float flow = 0.0;
varying float mine;

void vertex() {
	mine = clamp((age - INSTANCE_CUSTOM.x * wait) / (1.0 - wait), 0.0, 1.0);
}

void fragment() {
	float off = abs(UV.y * 2.0 - 1.0);
	float shown;
	float bright;
	if (flow > 0.5) {
		float taper = pow(max(sin(clamp(UV.x, 0.0, 1.0) * PI), 0.0), 0.7);
		vec2 uv = vec2(UV.x - mine * 1.3, UV.y);
		vec2 drift = texture(noise_flow, uv).rg - 0.5;
		float strand = texture(slash_wisps, uv + drift * 0.16).r;
		shown = (1.0 - smoothstep(taper * 0.6, taper + 0.001, off)) * (strand + 0.25);
		shown *= smoothstep(0.0, 0.15, mine) * (1.0 - smoothstep(0.5, 1.0, mine)) * 0.7;
		bright = smoothstep(0.55, 0.8, strand);
	} else {
		float bolt = texture(lightning_strip, vec2((floor(mine * 3.99) + UV.y) * 0.25, UV.x)).r;
		bright = smoothstep(0.6, 0.9, bolt);
		shown = bolt + (1.0 - off) * (1.0 - off) * 0.38;
		// It stands, dims, strikes again more weakly and is gone.
		float dim = mine > 0.28 && mine < 0.42 ? 0.3 : 1.0;
		shown *= step(0.0001, mine) * (1.0 - smoothstep(0.35, 1.0, mine)) * dim;
	}
	ALBEDO = mix(tone, core, bright);
	ALPHA = clamp(shown, 0.0, 1.0);
}
