// Cloth and hair in the wind: UV.x is how freely a vertex moves (0 is fixed to
// the body, 1 is a hem's edge). `drag` is a world-space pull (against the way
// the figure moves) and `gust` how lively the air is.
uniform vec3 drag = vec3(0.0);
uniform float gust = 0.02;

vec3 flutter(vec3 at, float loose, mat4 model, float clock) {
	vec3 world = (model * vec4(at, 1.0)).xyz;
	vec3 wave = vec3(sin(clock * 2.3 + world.y * 4.0 + world.x * 3.0), sin(clock * 1.7 + world.x * 5.0) * 0.25, cos(clock * 1.9 + world.y * 5.0 + world.z * 3.0));
	vec3 off = drag * loose * loose + wave * gust * loose;
	return at + transpose(mat3(model)) * off;
}
