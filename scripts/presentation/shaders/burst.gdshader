shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Many solid pieces at once: ice, petals of ice, leaves or puffs. Each copy's
// INSTANCE_CUSTOM is its own delay (x), rise (y), outward push (z) and turn (w);
// `age` 0..1 plays them all together. `grow` makes copies spring from the ground
// and sink back (ice) instead of flying (wind, steam). Ice is cut in facets,
// each of one tone.
uniform sampler2D ice_facets : repeat_enable, filter_linear_mipmap;
uniform sampler2D lotus_petal : repeat_disable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 deep : source_color = vec3(0.5);
uniform float age = 0.0;
uniform float grow = 0.0;
uniform bool stone = false;
uniform bool lotus = false;
varying vec3 local;
varying float high;
varying vec3 face;

void vertex() {
	local = VERTEX;
	float seed = INSTANCE_CUSTOM.x;
	high = clamp(VERTEX.y, 0.0, 1.5) / 1.5;
	float mine = clamp(age * 1.35 - seed * 0.3, 0.0, 1.0);
	if (grow > 0.5) {
		// Overshoots as it breaks out, then stands.
		float up = smoothstep(0.0, 0.1, mine) * (1.0 + 0.22 * (1.0 - smoothstep(0.08, 0.24, mine))) * (1.0 - smoothstep(0.72, 1.0, mine));
		VERTEX *= vec3(mix(0.45, 1.0, min(up, 1.0)), up, mix(0.45, 1.0, min(up, 1.0)));
	} else {
		float size = sin(mine * PI);
		float spin = INSTANCE_CUSTOM.w * mine * 9.0;
		VERTEX.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xz;
		VERTEX = VERTEX * size + vec3(0.0, INSTANCE_CUSTOM.y * mine, INSTANCE_CUSTOM.z * mine);
	}
	face = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (grow > 0.5) {
		float lit = dot(normalize(face), normalize(vec3(0.5, 0.45, 0.7)));
		vec3 cut = mix(deep, tone, smoothstep(-0.5, -0.1, lit));
		cut = mix(cut, core, smoothstep(0.25, 0.5, lit));
		float plane = texture(ice_facets, vec2(local.x + local.z * 0.7, high)).r;
		cut = mix(cut, mix(deep, core, plane), 0.42);
		if (lotus) {
			vec4 petal = texture(lotus_petal, vec2(local.x / 0.88 + 0.5, 1.0 - high));
			cut = mix(cut, mix(deep, core, petal.r), petal.a * 0.8);
		}
		ALBEDO = mix(cut, core, smoothstep(0.5, 1.0, high) * 0.66);
		if (stone) {
			float layer = local.y + local.x * .37 + sin(local.z * 12.) * .044 + sin(local.x * 27.) * .022;
			float seam = smoothstep(.45, .495, abs(fract(layer * 2.3) - .5));
			vec3 rock = vec3(.22,.15,.12) + vec3(.21,.18,.15) * (lit + .5);
			rock += vec3(.08,.055,.04) * fract(layer * 2.3);
			ALBEDO = mix(rock, mix(tone, core, high), max(seam * .9, .32 * smoothstep(.88, .96, high)));
		}
	} else {
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		ALBEDO = mix(tone, core, smoothstep(0.35, 0.95, mix(high, facing, 0.8)));
	}
}
