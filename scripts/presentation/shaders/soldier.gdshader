shader_type spatial;
render_mode cull_back;
// A soldier of the crowd, many to a draw. UV.x names the part (0 body, 1 left
// leg, 2 right leg, 3 weapon arm, 4 other arm) and UV.y its joint height.
// INSTANCE_CUSTOM: x stride in radians, y weapon swing 0..1, z flash, w frost (below
// nothing: driven by a drum).
#include "res://scripts/presentation/shaders/lamplight.gdshaderinc"
uniform vec3 cloth : source_color = vec3(0.5);
uniform vec3 trim : source_color = vec3(0.3);

varying vec3 struck;
varying float lit_here;

mat3 pitch(float a) {
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a), sin(a)), vec3(0.0, -sin(a), cos(a)));
}

void vertex() {
	lit_here = lamplit(MODEL_MATRIX[3].xz);
	float part = UV.x * 8.0;
	float stride = INSTANCE_CUSTOM.x;
	float swing = INSTANCE_CUSTOM.y;
	vec3 joint = vec3(0.0, UV.y * 2.0, 0.0);
	float turn = 0.0;
	if (part > 0.5 && part < 1.5) turn = sin(stride) * 0.6;
	else if (part > 1.5 && part < 2.5) turn = -sin(stride) * 0.6;
	else if (part > 2.5 && part < 3.5) turn = mix(-sin(stride) * 0.25 - 0.5, 0.0, step(0.001, swing)) + (swing < 0.7 ? -2.6 * smoothstep(0.0, 0.5, swing) : mix(-2.6, -0.5, smoothstep(0.7, 0.82, swing))) * step(0.001, swing);
	else if (part > 3.5) turn = sin(stride) * 0.35 - 0.3;
	// Past 1.5 they sit on the ground, legs out before them.
	bool sits = swing > 1.5;
	if (sits) turn = part > 0.5 && part < 2.5 ? -1.45 : part > 2.5 ? -0.5 : 0.0;
	mat3 bend = pitch(turn);
	VERTEX = bend * (VERTEX - joint) + joint;
	NORMAL = bend * NORMAL;
	VERTEX.y += sits ? -0.68 : abs(cos(stride)) * 0.05;
	struck = vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, 0.0);
}

void fragment() {
	// Red-only and green-only vertex colours stand for the side's two colours.
	vec3 base = COLOR.rgb;
	if (COLOR.r > 0.95 && COLOR.g < 0.05) base = cloth;
	else if (COLOR.g > 0.95 && COLOR.r < 0.05) base = trim;
	float cold = max(struck.y, 0.0);
	float driven = max(-struck.y, 0.0);
	base = mix(base, vec3(0.55, 0.82, 1.0), cold * 0.75);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = in_lamplight(base, lit_here);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = vec3(struck.x * 0.9) + vec3(0.9, 0.85, 0.75) * edge * 0.18 * lit_here + vec3(0.1, 0.2, 0.3) * cold + vec3(1.0, 0.5, 0.1) * driven * (0.08 + edge * 0.9);
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.42, 0.54, lit);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
