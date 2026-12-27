shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform sampler2D atlas : filter_linear_mipmap,repeat_disable;
void fragment(){
 vec4 tex=texture(atlas,UV);
 if(COLOR.a>5.5/255.){
  ALBEDO=vec3(.018,.012,.03);
  ALPHA=.78*max(0.,1.-dot(UV*2.-1.,UV*2.-1.));
 }else{
  ALBEDO=OUTPUT_IS_SRGB?tex.rgb:pow(tex.rgb,vec3(2.2));
  ALPHA=tex.a*(1.-smoothstep(45.,115.,-VERTEX.z));
 }
}
