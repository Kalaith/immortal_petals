shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.);
uniform float flash;
uniform float realm;

uniform float seated;
uniform float chair;

void vertex() {
	// The fitted skirt changes its fold over crossed legs or the edge of a seat.
	if (COLOR.a < 0.5) {
		vec3 p = VERTEX;
		float length_down = clamp((1.0-p.y)/0.8,0.0,1.0);
		float front = smoothstep(-0.22,0.18,p.z);
		vec3 lap = vec3(p.x*1.18, 0.99-0.29*pow(length_down,0.7), p.z+0.19*front*length_down);
		lap.y += front*0.08*sin(length_down*3.14);
		vec3 drape = vec3(p.x*0.9,max(0.39,p.y),p.z);
		drape.z += front*0.36*smoothstep(0.0,0.44,length_down);
		drape.y = mix(drape.y,1.0-0.44*smoothstep(0.41,0.83,length_down),front);
		VERTEX = mix(mix(p,lap,seated),drape,chair);
	}
}

void fragment() {
	vec4 tex = texture(cloth,UV);
	vec3 base = mix(tex.rgb * pow(COLOR.rgb,vec3(0.4545)),tint.rgb,tint.a);
	// With culling disabled Godot already faces the normal towards the viewer.
	// Flipping it again puts mirrored sleeves and trim in permanent shade.
	ALBEDO = base*0.71;
	ROUGHNESS = max(0.34,tex.a);
	SPECULAR = 0.16;
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION = base * (0.07+0.025*realm) + vec3(0.45,0.73,1.)*edge*(0.13+0.15*realm) + vec3(flash)+tint.rgb*tint.a*0.35;
}

void light() {
	float d = smoothstep(-0.45,0.78,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += (0.35+0.65*d)*ATTENUATION*LIGHT_COLOR/PI;
}
