shader_type spatial;
#include "res://scripts/presentation/shaders/flutter.gdshaderinc"
#include "res://scripts/presentation/shaders/lamplight.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
varying vec2 cloth;
varying float lit_here;

void vertex() {
	// The banner is centred on x = 0.7. Flutter weight grows to 0.45 at the hem.
	cloth = vec2(VERTEX.x - 0.7, UV.x * (2.78 / 0.45));
	lit_here = lamplit(MODEL_MATRIX[3].xz);
	VERTEX = flutter(VERTEX, UV.x, MODEL_MATRIX, TIME);
}

void fragment() {
	vec2 p = cloth - vec2(0.0, 0.94);
	float blur = max(0.005, length(fwidth(p)) * 0.5);
	float radius = length(p);
	float bloom = 0.205 + 0.058 * cos(5.0 * atan(p.x, p.y));
	float mark = min(abs(radius - 0.33) - 0.016, max(radius - bloom, 0.061 - radius));
	float trim = min(abs(cloth.y - 0.14), abs(cloth.y - 2.53)) - 0.034;
	float gold = 1.0 - smoothstep(-blur, blur, min(mark, trim));
	gold *= 1.0 - smoothstep(0.04, 0.13, blur);
	vec3 silk = mix(COLOR.rgb, tint.rgb, tint.a) * (0.86 + 0.065 * cos(cloth.x * 19.0));
	ALBEDO = mix(silk, vec3(1.0, 0.81, 0.43), gold);
	EMISSION = ALBEDO * 0.36 * max(lit_here, 0.25);
	ALBEDO = in_lamplight(ALBEDO, lit_here);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
