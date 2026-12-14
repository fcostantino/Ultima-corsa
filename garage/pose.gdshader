shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform float crouch;
uniform float shift;
uniform float kick;
uniform float push;
void vertex(){
	vec3 p=VERTEX;
	float upper=smoothstep(.26,1.24,p.y);
	float knee=smoothstep(.26,.64,p.y)*(1.0-smoothstep(.75,1.14,p.y));
	float rear=(1.0-smoothstep(-.06,.025,p.z))*(1.0-smoothstep(.32,1.12,p.y));
	VERTEX.y-=upper*crouch+rear*kick*.217;
	VERTEX.x+=upper*shift+knee*crouch*.79-rear*push;
	VERTEX.z-=rear*kick*.19;
}
void fragment(){
	ALBEDO=texture(skin,UV).rgb;
	ROUGHNESS=.88;
}
