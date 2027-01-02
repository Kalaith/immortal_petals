shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.);
uniform float flash;
uniform float chair;
// Forward knee, forward ankle, trailing knee and trailing ankle, in metres.
uniform vec4 stride;
uniform vec2 spread;
uniform float flutter;

vec3 walking(vec3 p) {
	float down = max(0., 1.-p.y);
	float leg = smoothstep(0., .39, down);
	float calf = smoothstep(.29, .78, down);
	float front = smoothstep(-.125, .125, p.z);
	float raise = mix(stride.x, stride.y, calf);
	float trail = mix(stride.z, stride.w, calf);
	p.z += leg * mix(-trail, raise, front) * (1.-.20*calf);
	p.y += leg * mix(trail, raise, front) * (.20 + .32*calf);
	p.x += sign(p.x) * smoothstep(.0,.1,abs(p.x)) * leg * mix(spread.x,spread.y,calf);
	p.x *= 1. + leg*.18 * (raise+trail);
	p.x += down*down*flutter;
	return p;
}

vec3 sitting(vec3 p) {
	// Lay the front over the lap, gather it around the outside of each
	// leg and let the two side panels drop beside the chair.
	float down = max(0.,1.-p.y);
	float lap = smoothstep(-.09,.05,p.z);
	float wrap = smoothstep(.0,.32,down);
	float knee = smoothstep(.31,.71,down);
	vec3 fold = p;
	fold.x *= 1. + .43*wrap - .42*knee;
	fold.y = mix(max(.395,p.y), 1.015-.035*wrap-.49*knee, lap);
	fold.z += lap * (.34*wrap-.06*knee);
	return fold;
}

void vertex() {
	if (COLOR.a < .5) {
		VERTEX = mix(walking(VERTEX),sitting(VERTEX),chair);
	}
}

void fragment() {
	vec4 tex = texture(cloth,UV);
	vec3 base = mix(tex.rgb * pow(COLOR.rgb,vec3(.4545)),tint.rgb,tint.a);
	ALBEDO = base*.75;
	ROUGHNESS = max(.32,tex.a);
	SPECULAR = .18;
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION = base*.08 + vec3(.61,1.,.92)*edge*.18 + vec3(flash) + tint.rgb*tint.a*.35;
}

void light() {
	float d = smoothstep(-.58,.85,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += (.23+.77*d)*ATTENUATION*LIGHT_COLOR/PI;
	vec3 half_dir = normalize(LIGHT+VIEW);
	float highlight = pow(max(dot(NORMAL,half_dir),0.),36.);
	SPECULAR_LIGHT += vec3(.032)*highlight*(1.-ROUGHNESS)*ATTENUATION*LIGHT_COLOR;
}
