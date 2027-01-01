shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Many shards, flames or leaves thrown up at once. Each copy's INSTANCE_CUSTOM
// is its own seed (x), rise (y), outward push (z) and turn (w); `age` 0..1
// plays them all together. `grow` makes copies spring from the ground and sink
// back (ice) instead of flying (fire, wind).
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform float age = 0.0;
uniform float grow = 0.0;
varying float high;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	high = clamp(VERTEX.y, 0.0, 1.0);
	float mine = clamp(age * 1.35 - seed * 0.3, 0.0, 1.0);
	if (grow > 0.5) {
		float up = smoothstep(0.0, 0.14, mine) * (1.0 - smoothstep(0.7, 1.0, mine));
		VERTEX *= vec3(mix(0.5, 1.0, up), up, mix(0.5, 1.0, up));
	} else {
		float size = sin(mine * PI);
		float spin = INSTANCE_CUSTOM.w * mine * 9.0;
		VERTEX.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xz;
		VERTEX = VERTEX * size + vec3(0.0, INSTANCE_CUSTOM.y * mine, INSTANCE_CUSTOM.z * mine);
	}
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(tone, core, smoothstep(0.35, 0.95, mix(high, face, grow < 0.5 ? 0.8 : 0.3)));
}
