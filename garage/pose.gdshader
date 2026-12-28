shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform mat4 support_shoe;
uniform mat4 support_shin;
uniform mat4 support_thigh;
uniform mat4 rear_shoe;
uniform mat4 rear_shin;
uniform mat4 rear_thigh;
uniform vec3 pelvis_delta;
uniform vec3 torso_delta;

vec3 bend(vec4 p,vec3 w) {
	vec3 shin=mix((support_shin*p).xyz,(rear_shin*p).xyz,w.x);
	vec3 shoe=mix((support_shoe*p).xyz,(rear_shoe*p).xyz,w.x);
	vec3 thigh=mix((support_thigh*p).xyz,(rear_thigh*p).xyz,w.x);
	return mix(mix(shoe,shin,w.y),thigh,w.z);
}

void vertex(){
	vec3 p=VERTEX;
	float upper=smoothstep(.83,1.10,p.y);
	vec3 delta=mix(pelvis_delta,torso_delta,smoothstep(1.05,1.53,p.y));
	if (p.y<1.10) {
		float membership=mix(UV2.x,1.0-smoothstep(-.09,.11,p.z),smoothstep(.765,.844,p.y));
		vec3 w=vec3(membership,smoothstep(.355,.53,p.y),smoothstep(.596,.797,p.y));
		VERTEX=mix(bend(vec4(p,1.),w),p+delta,upper);
		NORMAL=normalize(mix(bend(vec4(NORMAL,0.),w),NORMAL,upper));
	} else {
		VERTEX+=delta;
	}
}
void fragment(){
	vec3 suit=texture(skin,UV).rgb;
	float grey=dot(suit,vec3(.27,.65,.08));
	ALBEDO=mix(suit,vec3(grey),.135)*.93;
	ROUGHNESS=.79;
	RIM=.32;
	RIM_TINT=.18;
}
