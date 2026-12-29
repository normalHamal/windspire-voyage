shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Greenhouse cuttings keep their leaf scan, midrib fold and stem weights.
// Sap, leaf, fruit and sepal share a single depth-writing surface.
uniform sampler2D pigment:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mask:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stem:source_color,filter_linear_mipmap,repeat_enable;
varying flat float role;
varying float hue;
varying float light;
varying float phase;
vec3 swatch(vec3 s){
 return OUTPUT_IS_SRGB?s:pow(max(s,vec3(.0)),vec3(2.2));
}
void vertex(){
 role=round(COLOR.r*4.);
 hue=COLOR.g;
 light=COLOR.a;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float drift=dot(p.xz,vec2(.643,.307))+.378*p.y;
 float a=.663*sin(drift+1.912*TIME)+.24*sin(3.36*TIME+drift*1.436)+.13*cos(drift*1.873+4.98*TIME);
 VERTEX+=vec3(.021,.008,-.016)*COLOR.b*a;
 phase=dot(MODEL_MATRIX[3].xz,vec2(.764,.372));
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 float distant=smoothstep(9.,46.,-VERTEX.z);
 float tone=clamp(hue+.084*sin(phase),.0,1.);
 vec3 paint;
 float rough=.713;
 if(role<.5){
  paint=texture(stem,UV).rgb*swatch(vec3(.947,.786,.651));
 }else if(role<1.5){
  float alpha=texture(mask,UV).r;
  if(alpha<mix(.433,.184,distant))discard;
  vec3 al=texture(pigment,UV).rgb;
  vec3 dye=mix(vec3(.472,.721,.739),vec3(.951,1.147,.849),tone);
  paint=al*swatch(dye)*1.023;
  rough=.632;
  BACKLIGHT=paint*.272;
 }else if(role<2.5){
  float strand=sin(UV.x*37.6991)*.035;
  float wax=clamp(.173+.452*tone+.327*(1.-UV.y)+strand,.0,1.);
  paint=swatch(mix(vec3(.663,.136,.045),vec3(.975,.538,.149),wax));
  rough=.41;
 }else{
  paint=swatch(vec3(.306,.372,.119));rough=.84;
 }
 ALBEDO=paint*light;
 ROUGHNESS=rough;
 SPECULAR=.236;
 AO=.482+.518*light;
}


