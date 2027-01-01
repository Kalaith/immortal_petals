// A land that is dark until its lamps are lit (battle/lamps.gd). `night` is 0
// everywhere else, and nothing below changes anything.
global uniform float night;
global uniform sampler2D lamp_map;
// Corner (x, z) of the map and its size in metres.
global uniform vec4 lamp_lie;
global uniform vec2 lamp_her;

// 0 in the dark, 1 under a lamp or beside her.
float lamplit(vec2 at) {
	if (night < 0.01) return 1.0;
	float lit = textureLod(lamp_map, clamp((at - lamp_lie.xy) / lamp_lie.zw, 0.0, 1.0), 0.0).r;
	return mix(1.0, max(lit, 0.8 * smoothstep(12.0, 3.5, distance(at, lamp_her))), night);
}

vec3 in_lamplight(vec3 base, float lit) {
	return mix(base, base * mix(vec3(0.17, 0.22, 0.36), vec3(1.38, 1.08, 0.74), lit), night);
}
