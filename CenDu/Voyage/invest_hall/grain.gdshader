shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;

uniform sampler2D lacquer : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D chisel : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 threads : source_color = vec4(.215,.423,.512,1.);
uniform vec4 fold : source_color = vec4(.135,.209,.262,1.);
uniform float playhead = 0.;
uniform sampler2D grille : filter_linear_mipmap, repeat_disable;
uniform bool window_light = true;
uniform float lantern_glow : hint_range(0.,2.) = 1.;
uniform float cloud_level : hint_range(0.,2.) = 1.;

varying flat vec4 chart;
varying flat float family;
varying flat float trim;
varying vec3 region;

void vertex() {
 int code=int(round(COLOR.a*255.0));
 float key=float(code%8);
 float index=key<.5 ? .0 : key+1.0;
 vec2 shift=vec2(mod(index,4.0),floor(index*.25))*512.0+16.;
 vec2 width=vec2(key<.5 ? 992.:480.,480.);
 chart=vec4(shift,width)/vec4(2048.,1024.,2048.,1024.);
 family=key;
 trim=float(code/8);
 region=VERTEX;
 if(trim==10. || trim==11. || trim==19.) {
   float k=clamp((2.71-VERTEX.y)*.74,0.,1.);
   float u=playhead*3.14+VERTEX.z*3.737+VERTEX.y*4.417;
   VERTEX.x+=k*(.053+.040*sin(u)+.014*sin(1.98*u));
   VERTEX.z+=k*.014*cos(1.11*u);
 }
}


float hash21(vec2 p){
 vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float cell(vec2 p) {
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
            mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
vec3 dawn(vec3 p){
 vec3 dir=normalize(p-vec3(0.,1.536,0.));
 float h=dir.y;
 vec2 ray=dir.zy*vec2(6.82,18.32)+playhead*vec2(-.027,.00441);
 float fog=cell(ray)*.49+cell(ray*2.31)*.25+cell(ray*4.32+vec2(.14,.29))*.142+
           cell(ray*9.16)*.074+cell(ray*19.31)*.044;
 float w=smoothstep(.398,.801,fog-.214*h);
 vec3 sky=mix(vec3(.971,.756,.536),vec3(.184,.473,.722),smoothstep(-.069,.279,h));
 sky+=vec3(.071,.042,.016)*exp(-8.*length((dir.zy-vec2(.081,.142))*vec2(.813,1.17)));
 sky=mix(sky,vec3(.892,.893,.913),smoothstep(.0,.127,-h)*.46);
 return mix(sky,vec3(1.,.874,.744),w*.914);
}

void fragment() {
 vec2 point=chart.xy+fract(UV)*chart.zw;
 vec2 s=dFdx(UV)*chart.zw;
 vec2 t=dFdy(UV)*chart.zw;
 vec4 surface=textureGrad(lacquer,point,s,t);
 vec3 finish=textureGrad(chisel,point,s,t).rgb;
 vec3 tint=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
 vec3 body=tint*surface.rgb;
 float white=smoothstep(.375,.92,dot(body,vec3(.307,.541,.152)));
 float response=.899;
 if(family==0.0 || family==6.0)response=.842;
 if(family==2.0)response=.813;
 if(family==4.0)response=.881-.219*white;
 if(family==5.0)response=.752;
 if(trim==1.0)body*=threads.rgb;
 if(trim==2.0)body*=fold.rgb;
 if(trim==3.0)body*=mix(threads.rgb,vec3(.95,.68,.36),.61);
 if(trim==8.0)body*=threads.rgb;
 ALBEDO=body*(OUTPUT_IS_SRGB ? response : 1.);
 NORMAL_MAP=vec3(finish.rg,1.);
 NORMAL_MAP_DEPTH=family==5. ? .38 : .94;
 METALLIC=finish.b;
 ROUGHNESS=clamp(surface.a,.21,.91);
 SPECULAR=family==2.0 ? .238 : .353;
 if(family==0.0 || family==6.0) {ROUGHNESS=max(ROUGHNESS,.52); SPECULAR=.298;}
 if (family==2.0) {
   RIM=.099;
   RIM_TINT=.88;
 }

 // Daylight is gathered from an offline visibility survey of the actual western fretwork.
 // Map channels encode the key visibility, foot contact and reflected lantern light.
 vec3 strip=texture(grille,region.xz/7.8+vec2(.5)).rgb;
 if(region.y<.011 && region.y>-.001 && trim<14.0) {
   vec3 shaft=mix(vec3(.713,.728,.764),vec3(1.187,1.143,1.083),strip.r);
   ALBEDO*=window_light ? shaft : vec3(.963);
   ALBEDO*=.57+.43*strip.g;
   SPECULAR*=.619+.381*strip.g;
   EMISSION=body*strip.b*vec3(.126,.073,.042)*lantern_glow;
 } else if(trim<14.0 && region.y>.012) {
   vec3 delta=abs(region)-vec3(1.842,1.981,2.684);
   float reflected=.201/(1.+4.31*dot(delta,delta));
   EMISSION=body*vec3(1.,.469,.177)*reflected*lantern_glow;
 }
 if(trim==5.0 || trim==6.0 || trim==7.0) {
   float flicker=.93+.038*sin(6.314*playhead+region.z)+.018*sin(14.86*playhead+region.x);
   EMISSION=body*vec3(1.,.587,.27)*flicker*lantern_glow*(trim==7.0 ? .34 : (trim==6.0 ? .78 : 1.37));
 }
 if(trim>=14. && trim<=17.) {
   vec3 mist=dawn(region);
   vec3 dir=region-vec3(0.,1.536,.0);
   vec2 coast=dir.zy;
   float d=length(dir);
   float h=normalize(dir).y;
   vec3 air=mix(vec3(.963,.809,.677),vec3(.749,.88,.946),smoothstep(-.103,.26,h));
   float wisps=cell(coast*vec2(.276,.833));
   coast.y+=.334*(wisps-.5)+.071*sin(1.77*coast.x+.58*playhead);
   float band=cell(coast*vec2(.382,1.113)+playhead*vec2(.031,.0));
   band=band*.541+cell(coast*vec2(.837,2.71)+playhead*vec2(.037,.0))*.27
       + cell(coast*vec2(2.36,7.43)+playhead*vec2(.058,.0))*.189;
   float clump=smoothstep(.31,.763,band);
   float calcite=.61*cell(coast*vec2(1.1,.511))+.27*cell(coast*vec2(4.08,1.61))+.12*cell(coast*vec2(9.,2.96));
   float crack=smoothstep(.507,.781,calcite);
   float sunlit=clamp((tint.r-.253)*1.311+.047,.0,1.);
   vec3 stone=mix(vec3(.118,.278,.369),vec3(.466,.631,.733),sunlit);
   stone+=vec3(.203,.171,.141)*(crack-.476);
   stone+=vec3(.126,.043,.006)*smoothstep(.112,.24,h)*sunlit;
   float veil=.221+.644*(1.-smoothstep(-.196,.121,h+.07*(wisps-.64)))+.231*clump;
   veil+=.147*smoothstep(.052,.199,h)*smoothstep(11.,22.,d);
   veil+=.27*smoothstep(9.,37.,d);
   if(trim==16.)veil+=.166;
   if(trim==14.)veil+=.064;
   vec3 result=mix(stone,air,clamp(veil,.16,.956));
   ALBEDO=vec3(0.);
   EMISSION=(trim==17. ? mist : result)*cloud_level;
   METALLIC=.0;
   SPECULAR=.0;
   ROUGHNESS=1.;
 }
}
