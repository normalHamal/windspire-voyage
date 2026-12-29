shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// The authored glTF colours are scene-linear. The compatibility
// framebuffer receives display colours; the mobile path expects linear.
uniform float gloss=.706;
uniform float shine=.22;
uniform float sheen=.0;
uniform float emission=.0;
uniform int part=0;
uniform bool has_grain=false;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 pigment;
vec3 display(vec3 c){
 if(!OUTPUT_IS_SRGB)return c;
 return mix(c*12.92,1.055*pow(max(vec3(.0),c),vec3(1./2.4))-.055,step(vec3(.0031308),c));
}
void vertex(){
 pigment=display(COLOR.rgb);
}
void fragment(){
 vec3 n=NORMAL;
 if(!FRONT_FACING)n=-n;
 float incidence=abs(dot(n,VIEW));
 float feathering=pow(1.-incidence,3.);
 vec3 h=pigment;
 if(has_grain){
  vec3 fine=texture(grain,UV).rgb;
  h*=mix(vec3(1.),fine*(OUTPUT_IS_SRGB?1.022:1.057),.827);
 }
 if(part==1){
  h=max(h,display(vec3(.0031,.0047,.0066)));
 }else if(part==2){
  h=max(h,display(vec3(.0029,.0023,.0028)));
 }else if(part==3){
  h=max(h,display(vec3(.004,.005,.007)));
 }else if(part==4){
  h=max(h,display(vec3(.008,.011,.016)));
 }
 ALBEDO=h;
 EMISSION=h*emission+sheen*feathering*display(vec3(.319,.36,.391));
 NORMAL=n;
 METALLIC=0.;
 ROUGHNESS=gloss;
 SPECULAR=shine;
}
