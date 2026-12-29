// Salt under the lacquer. The source models store colour and contact
// shading per vertex, in linear RGB as required by glTF.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D swatch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float metal = 0.;
uniform float rough = .68;
uniform float relief = .0;
uniform float gain = 1.;
uniform bool luminous = false;
uniform bool woven = false;
uniform bool painted = false;
uniform bool midnight = false;
uniform bool mapped = false;
uniform float waterline = .0;
uniform bool letter = false;
varying vec3 tint;
varying vec3 world;
vec3 display_colour(vec3 c){
 if(OUTPUT_IS_SRGB)return c;
 return pow(max(vec3(.0),c),vec3(2.2));
}
void vertex(){
 tint=COLOR.rgb;
 if(OUTPUT_IS_SRGB){
  vec3 high=1.055*pow(max(COLOR.rgb,vec3(0.)),vec3(.41666667))-.055;
  tint=mix(COLOR.rgb*12.92,high,step(vec3(.0031308),COLOR.rgb));
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 if(CAMERA_POSITION_WORLD.y<-.09 && world.y<waterline-.01)discard;
 vec3 cloth=mapped?texture(swatch,UV).rgb:vec3(1.);
 vec3 n=normalize(NORMAL);
 if(dot(VIEW,n)<0.)n=-n;
 float wet=1.-smoothstep(.017,.318,world.y);
 vec3 colour=cloth*tint*gain;
 colour*=1.-.32*wet;
 float fine=dot(cloth,vec3(.231,.628,.141))-.89;
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 a=cross(dy,n);
 vec3 b=cross(n,dx);
 float det=dot(dx,a);
 float depth=fine*relief;
 vec3 perturb=(dFdx(depth)*a+dFdy(depth)*b)/(abs(det)+.000000001);
 float step_size=max(length(dFdx(UV)),length(dFdy(UV)));
 float envelope=1.-smoothstep(.041,.18,step_size);
 perturb*=min(1.,.19/(length(perturb)+.00001));
 NORMAL=normalize(n-sign(det)*perturb*envelope);
 ROUGHNESS=clamp(rough-.211*wet-.153*fine,.081,.978);
 METALLIC=metal*.814;
 SPECULAR=.243+.291*metal+wet*.203;
 ALBEDO=colour;
 float velvet=pow(1.-max(.0,dot(n,VIEW)),3.);
 vec3 light=mix(vec3(1.,.754,.472),vec3(.55,.68,.913),midnight?.83:0.);
 if(woven)EMISSION+=display_colour(vec3(.112,.078,.051))*velvet;
 if(metal>.0){
  vec3 reflection=reflect(-VIEW,n);
  float sky=reflect(VIEW,n).y;
  float band=pow(max(.0,1.-abs(sky+.09)),4.9);
  EMISSION+=display_colour(.126*metal*(.42+band)*(tint+light*.321));
 }
 if(painted)EMISSION+=display_colour(.043*light)*colour;
 if(letter)EMISSION+=display_colour(.139*vec3(1.,.806,.537))*colour;
 if(luminous){
  float fibre=clamp(.874+fine*.61,.732,1.091);
  vec3 power=vec3(1.92,1.22,.496);
  EMISSION=display_colour(power*fibre*(midnight?1.:.531));
 }
}

