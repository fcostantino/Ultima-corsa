shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
// Atlas colours are graded in display space, then decoded for mobile Vulkan.
uniform sampler2D atlas : filter_linear_mipmap,repeat_disable;
uniform sampler2D facades : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D granite : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D foliage : filter_linear_mipmap,repeat_disable;
uniform sampler2D street : filter_linear_mipmap,repeat_disable;
uniform sampler2D trolley : filter_linear_mipmap,repeat_disable;
uniform sampler2D skyline : filter_linear_mipmap,repeat_disable;
uniform vec2 rider;
uniform vec3 eye;
uniform float braking;
varying flat int tile;
void vertex(){
 tile=int(0.5+COLOR.a*255.);
}
float falloff(vec2 d){return 1./(1.+dot(d,d));}
float period(float s){return mod(s+7.,14.)-7.;}

vec3 stone(vec2 p,bool walk){
 vec2 uv=p/vec2(2.85,2.52);
 vec3 a=texture(granite,uv).rgb;
 float l=dot(a,vec3(.3,.55,.15));
 float cloud=texture(granite,p.yx*.073).r;
 float moist=smoothstep(.12,.48,cloud+.21*(l-.27));
 float grain=clamp(2.42*l-.18,.0,1.15);
 vec2 d=vec2(abs(p.x)-4.32,period(p.y));
 float lamp=falloff(d*vec2(.52,.38));
 float store_light=smoothstep(1.7,7.6,p.x)*(.75+.25*cos(p.y*1.52));
 vec3 base=a*vec3(.48,.534,.754)*(.87+cloud*.7);
 vec3 amber=vec3(1.,.485,.17);
 base+=amber*(lamp*.89+store_light*.72)*grain;
 // Project the reflected lamps into road coordinates. The broken edges follow the stones.
 vec2 q=p+(p-eye.xy)*3.44/eye.z;
 float scatter=(l-.32)*1.48+(cloud-.3)*2.1;
 vec2 flare=vec2(abs(q.x)-4.28+scatter,period(q.y)+scatter*2.);
 float spec=falloff(flare*vec2(1.51,.49));
 float ribbon=falloff(flare*vec2(3.8,.13));
 float gloss=(.16+moist)*mix(.13,grain,.82);
 base+=vec3(1.,.61,.286)*gloss*(spec*.99+ribbon*.19);
 base+=vec3(.165,.23,.352)*gloss*smoothstep(1.,15.,p.y-eye.y)*(.63+.36*sin(p.x*3.+scatter));
 if(walk){
  base*=.74+.26*smoothstep(0.,.72,abs(p.x)-3.8);
  base*=1.-.49*smoothstep(6.7,8.,abs(p.x));
 }else{
  base*=1.-.43*smoothstep(3.28,3.8,abs(p.x));
  vec2 rel=p-rider;
  float cone=smoothstep(.5,2.8,rel.y)*(1.-smoothstep(3.,10.,rel.y));
  cone*=1.-smoothstep(.2,1.8,abs(rel.x)/max(.4,.26*rel.y));
  base+=vec3(.65,.77,.98)*cone*(.18+.22*moist)*grain;
  base+=vec3(1.,.045,.012)*falloff(vec2(rel.x*5.,(rel.y+.95)*2.6))*(.36+.65*braking)*grain;
 }
 return base;
}

vec3 canal(vec2 p){
 vec2 grad=texture(granite,p*vec2(.16,.88)+vec2(.023,-.067)*TIME).rg;
 float ripple=(grad.r-.30)*1.51+.105*sin(p.y*16.+TIME*2.+3.6*sin(p.x*.9+TIME));
 float far_bank=clamp((-p.x-6.)/15.,0.,1.);
 float coord=p.y+.25*p.x+ripple*1.5;
 vec3 sky=texture(skyline,vec2(.49+.17*sin(coord*.064),.48+ripple*.22)).rgb;
 vec3 wall=texture(facades,vec2(fract(coord*.034),clamp(.47-far_bank*.27+ripple*.19,.01,.49))).rgb;
 vec3 c=mix(sky*vec3(.47,.53,.74),wall*vec3(.92,.76,.76),smoothstep(.0,.79,far_bank));
 float streak=abs(period(coord+ripple*2.7));
 c+=vec3(1.,.57,.22)*(.36+smoothstep(.25,.49,grad.r))*(1.-smoothstep(.06,1.45,streak));
 return c*(.87+.37*ripple);
}

void fragment(){
 vec3 c=COLOR.rgb;
 if(tile==1||tile==13){
  vec4 a=texture(atlas,UV);
  if(a.a<.45)discard;
  c*=a.rgb;
  if(tile==13){
   vec2 local=(UV*2048.-vec2(1024.,1643.))/102.;
   float gleam=smoothstep(.86,1.,cos(local.x*3.+local.y*1.6-TIME*3.2));
   float edge=smoothstep(.51,.91,length(local));
   vec3 gold=mix(vec3(.94,.49,.075),vec3(1.,.945,.61),.46+.33*sin(local.y*6.-local.x*2.)+.34*gleam);
   c=mix(vec3(.08,.051,.041)+.18*gleam,gold,smoothstep(.35,.76,c.r));
   c+=edge*vec3(.23,.115,.025);
  }
 }else if(tile==2||tile==3){
  c*=stone(UV2,tile==3);
 }else if(tile==4){
  c=canal(UV2);
 }else if(tile==9){
  vec3 b=texture(facades,UV).rgb;
  float lit=smoothstep(.39,.92,b.r);
  float night=smoothstep(.32,.5,fract(UV.y*2.)*.5);
  c*=b*(vec3(.86,.82,.99)+vec3(.63,.43,.12)*lit);
  c+=vec3(.274,.108,.027)*night*(.45+lit);
 }else if(tile==10||tile==11){
  vec4 b=tile==10?texture(foliage,UV):texture(street,UV);
  if(b.a<.41)discard;
  float warmth=falloff(vec2(.26*period(UV2.y),0.));
  c=b.rgb*(tile==10?vec3(.59,.66,.72):vec3(1.22,1.13,1.12));
  c+=vec3(.35,.156,.036)*warmth*(.14+b.r);
 }else if(tile==12){
  vec3 b=texture(trolley,UV).rgb;
  if(max(max(b.r,b.g),b.b)<.134)discard;
  c=b*vec3(1.21,1.13,1.12);
 }
 float depth=max(0.,-VERTEX.z);
 c=mix(c,vec3(.373,.347,.454),.26*smoothstep(3.,42.,depth)+.74*smoothstep(30.,108.,depth));
 ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0)),vec3(2.2));
}