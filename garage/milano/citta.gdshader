shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform sampler2D atlas : filter_linear_mipmap,repeat_disable;
varying flat int tile;
void vertex(){
 tile=int(0.5+COLOR.a*255.);
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(tile==1||tile==9){
  vec4 a=texture(atlas,UV);
  if(a.a<.45)discard;
  c*=a.rgb;
  if(tile==9)c*=vec3(.69,.7,.85)+vec3(.46,.29,.12)*smoothstep(.3,.96,a.r);
 }else if(tile==2||tile==3){
  vec2 u=UV2;
  vec3 b=textureGrad(atlas,(fract(u/6.)*506.+3.+vec2(0,1536))/2048.,dFdx(u)/24.,dFdy(u)/24.).rgb;
  float z=mod(u.y+7.,14.)-7.;
  float x=u.x;
  vec2 d=vec2(abs(x)-3.65,z*.58);
  float g=5./(4.+dot(d,d));
  float s=pow(abs(sin(x*1.8+1.3+b.g*3.)),5.)*.26;
  c=(.77*b+vec3(-.054,-.02,.054))*c;
  c+=vec3(.81,.37,.11)*g*(.34+s+2.3*max(0.,b.r-.38));
  c+=vec3(.31,.14,.08)*max(x/6.,0.)*(.25+1.6*s);
  if(tile==2)c+=vec3(.5,.2,.11)*smoothstep(3.1,3.8,abs(x));
 }else if(tile==4){
  float x=UV2.x;
  float u=UV2.y+.18*x;
  float a=sin(11.*x+sin(u*2.7+TIME)+sin(6.*x+TIME*2.))+sin(x*5.+UV2.y*2.+TIME);
  float y=abs(sin(.43*u+a*.15)+.25*sin(2.4*u));
  c=mix(vec3(.045,.093,.19),vec3(.28,.29,.53),.45+.22*a);
  c+=vec3(1.,.51,.18)*(1.-smoothstep(.03,.5,y))*(.53+.33*a);
 }
 c=mix(c,vec3(.53,.36,.48),smoothstep(6.,108.,-VERTEX.z)*.87);
 ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0)),vec3(2.2));
}
