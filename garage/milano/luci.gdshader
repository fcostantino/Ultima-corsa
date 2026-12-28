shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform float intensity = 1.24;
void fragment(){
 float r=length(UV*2.-1.);
 float key=COLOR.a*255.;
 if(abs(key-6.)<.48){
  ALBEDO=vec3(.005,.007,.021);
  ALPHA=.86*(1.-smoothstep(.12,.97,r));
 }else{
  vec3 warm=mix(vec3(1.,.468,.095),vec3(1.,.91,.62),1.-smoothstep(0.,.22,r));
  ALBEDO=OUTPUT_IS_SRGB?warm:pow(warm,vec3(2.2));
  ALPHA=intensity*(.48*exp(-r*4.8)+.39*exp(-r*19.))*(1.-smoothstep(40.,102.,-VERTEX.z));
 }
}