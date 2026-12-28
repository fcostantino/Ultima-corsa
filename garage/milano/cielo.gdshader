shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
void sky(){
 float az=atan(EYEDIR.x,-EYEDIR.z);
 vec2 uv=vec2(.5+.485*sin(az-.145),clamp(.839-asin(EYEDIR.y)*1.72,.001,.999));
 COLOR=texture(panorama,uv).rgb;
}