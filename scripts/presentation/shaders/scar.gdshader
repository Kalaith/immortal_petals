shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What a blow leaves on the ground for a moment, on a disc one metre out that is
// scaled to `size` metres. `age` 0..1 spreads it from the middle and wears it off.
// `kind`: 0 cracked ground, 1 frost, 2 scorched, 3 wind, 4 thunder, 5 a casting circle.
uniform sampler2D noise_erode : repeat_enable, filter_linear_mipmap;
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

uniform sampler2D mark : repeat_disable, filter_linear_mipmap;

void fragment() {
	float far = length(at);
	float turn = atan(at.x, at.y);
	float spin = kind == 5 ? age * 1.6 : kind == 3 ? -age * 3.2 : seed * TAU;
	vec2 uv = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * at * 0.5 + 0.5;
	if (kind == 4) {
		float frame = mod(floor((age + seed) * 12.0), 4.0);
		uv = (uv + vec2(mod(frame, 2.0), floor(frame * 0.5))) * 0.5;
	}
	vec2 pigment = texture(mark, uv).rg;
	float grain = texture(noise_erode, at * size * 0.24 + seed).r;
	float rim = smoothstep(0.0, 0.16, age) * 1.06;
	float inside = 1.0 - smoothstep(rim - 0.06, rim, far);
	float fade = 1.0 - smoothstep(0.55, 1.0, age + (kind == 5 ? 0.0 : (grain - 0.5) * 0.23));
	float shown = pigment.r;
	vec3 colour = mix(tone, core, shown * (kind == 5 ? 0.32 : 0.68));
	if (kind == 0) {
		colour = tone;
	} else if (kind == 2) {
		float glow = pigment.g * (1.0 - smoothstep(0.25, 0.75, age));
		shown = shown * 0.56 + glow;
		colour = mix(vec3(0.13, 0.07, 0.06), mix(tone, core, 0.55), glow);
	} else if (kind == 1 || kind == 3) {
		shown *= 0.78;
	}
	float sweep = 1.0 - smoothstep(wide * 0.5 - 0.12, wide * 0.5, abs(turn) * step(wide, 6.2));
	ALBEDO = colour;
	ALPHA = clamp(shown * inside * fade * sweep, 0.0, 0.95);
}
