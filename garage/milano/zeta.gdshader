shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap;
void fragment(){
 vec3 fabric=texture(skin,UV).rgb;
 float pants=smoothstep(.04,.31,fabric.r-fabric.b);
 float coat=smoothstep(.005,.08,fabric.b-fabric.r);
 vec3 c=mix(fabric,vec3(.047,.079,.12)*fabric.r,pants);
 ALBEDO=mix(c,fabric.b*vec3(.24,1.63,1.47),coat);
 RIM=.48;
 ROUGHNESS=.72;
}