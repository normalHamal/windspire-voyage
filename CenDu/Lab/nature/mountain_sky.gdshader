shader_type sky;
// Sky radiance comes from the woodland HDR. The visible atmosphere is evaluated
// in the viewing direction, without the HDR's nearby tree trunks at the horizon.
uniform sampler2D woodland : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 solar=vec3(.74,.52,.37);
uniform float exposure=.83;
float hash(vec2 p){
 vec3 a=fract(vec3(p.xyx)*vec3(.124,.195,.131));
 a+=dot(a,a.yzx+16.727);
 return fract((a.x+a.y)*a.z);
}
float field(vec2 p){
 vec2 j=floor(p),t=fract(p);
 t=t*t*(3.-2.*t);
 return mix(mix(hash(j),hash(j+vec2(1.,0.)),t.x),mix(hash(j+vec2(0.,1.)),hash(j+vec2(1.)),t.x),t.y);
}
void sky(){
 vec3 v=normalize(EYEDIR);
 float facing=max(dot(v,normalize(solar)),0.);
 vec3 glow=vec3(1.,.817,.577)*(pow(facing,11.)*.733+pow(facing,149.)*.718+pow(facing,1148.)*3.154);
 if(AT_CUBEMAP_PASS){
  COLOR=texture(woodland,SKY_COORDS).rgb*exposure+glow;
 }else{
  vec3 haze=vec3(.647,.739,.756);
  vec3 top=vec3(.23,.461,.617);
  vec3 c=mix(haze,top,smoothstep(-.03,.89,v.y));
  vec2 p=v.xz*3.614/max(.081,v.y+.084);
  float fluff=field(p*.272)*.613+field(p*.82)*.271+field(p*2.3)*.172;
  c=mix(c,vec3(.96,.88,.751),.69*smoothstep(.31,.84,fluff));
  COLOR=c+glow;
 }
}
