shader_type spatial;
render_mode cull_disabled;
// Physical leaf geometry for close-ups. Cutout needles and fern fronds write
// depth and cast silhouettes. The vertex tip mask is authored per sprig.
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cutout : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veins : hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec4 dawn : source_color = vec4(.94,.92,.84,1.);
uniform vec4 dusk : source_color = vec4(.712,.894,.81,1.);
uniform float wind=.035;
uniform float brightness=1.;
uniform float cutoff=.408;
uniform float micro=.41;
uniform bool has_weights=true;
uniform bool oblique=false;
uniform bool needle_crop=false;
uniform bool autumn=false;
varying float tint;
varying float bounce;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float w=has_weights?COLOR.b:clamp(VERTEX.y*2.6,.0,1.);
 float gust=.663*sin(dot(p.xz,vec2(.643,.307))+1.912*TIME+.378*p.y)+.24*sin(3.36*TIME+dot(p,vec3(1.01,.816,1.04)))+.13*cos(p.z*1.93+4.98*TIME);
 VERTEX+=(vec3(.769,.386,-.671)*wind*gust)*w;
 tint=has_weights?COLOR.g:clamp(VERTEX.y*2.4+.065,.0,1.);
 bounce=has_weights?COLOR.r:.701+.299*tint;
}
void fragment(){
 float alpha=texture(cutout,UV).r;
 float threshold=mix(cutoff,max(.146,cutoff*.49),smoothstep(11.,49.,-VERTEX.z));
 if(needle_crop && UV.y>.257 && abs(UV.x-.126)>.104-(UV.y-.257)*.423)discard;
 if(alpha<threshold)discard;
 vec3 hue=mix(dusk.rgb,dawn.rgb,tint);
 vec3 al=texture(pigment,UV).rgb;
 if(autumn){
  float wax=dot(al,vec3(.321,.541,.138));
  al=mix(al,vec3(wax),.814);
  al*=1.263;
 }
 ALBEDO=al*hue*brightness*bounce;
 if(!FRONT_FACING && !oblique)NORMAL=-NORMAL;
 if(micro>0.){
  NORMAL_MAP=texture(veins,UV).rgb;
  NORMAL_MAP_DEPTH=micro;
 }
 ROUGHNESS=.824;
 SPECULAR=.157;
 AO=bounce;
 BACKLIGHT=ALBEDO*(autumn?.418:.192);
}
