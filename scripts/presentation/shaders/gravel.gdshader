shader_type spatial;
// Raked gravel: long straight furrows that part round each rock in rings.
// Fades to plain sand where the furrows would be finer than the pixels.
const int MOST = 8;
uniform vec3 pale : source_color = vec3(0.93, 0.9, 0.83);
uniform vec3 dark : source_color = vec3(0.74, 0.71, 0.66);
// (x, z, radius) in the garden's own space.
uniform vec3 rocks[MOST];
uniform int rock_count = 0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float near = 99.0;
	for (int i = 0; i < rock_count; i++) near = min(near, distance(at, rocks[i].xy) - rocks[i].z);
	float line = near < 1.15 ? near * 4.4 : (at.y + sin(at.x * 0.7) * 0.18) * 3.6;
	float blur = fwidth(line);
	float furrow = smoothstep(0.1, 0.5, abs(fract(line) - 0.5) * 2.0);
	furrow = mix(furrow, 0.6, smoothstep(0.3, 0.9, blur));
	float grain = fract(sin(dot(floor(at * 24.0), vec2(127.1, 311.7))) * 43758.5453);
	ALBEDO = mix(dark, pale, furrow) * (0.96 + 0.05 * grain);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
