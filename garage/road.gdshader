shader_type spatial;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 p=floor(world*24.);
	float grain=fract(52.982*fract(dot(p,vec2(.06711,.00583))));
	float fade=1.0-smoothstep(.45,1.8,length(fwidth(world)*24.));
	ALBEDO=vec3(.078,.081,.099)*(1.+(grain-.5)*.49*fade);
	ROUGHNESS=1.;
}
