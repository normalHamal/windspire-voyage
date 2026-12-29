shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://harbor/salt.gdshaderinc"
uniform float night:hint_range(.0,1.)=.0;
uniform float wave:hint_range(.0,1.)=.0;
uniform float cycle=.0;
varying flat vec3 lamp;
varying flat float strength;
varying flat float fixture;
varying flat float seed;
varying flat float district;

void vertex(){
 float address=round(COLOR.r*31.)+round(COLOR.g*31.)*32.;
 float start=.984*(address/812.);
 district=round(COLOR.b*7.);
 fixture=round(COLOR.a*15.);
 float s=fract(address*.38196601+.112);
 float gate=smoothstep(start,start+.016,wave);
 float hum=.961+.033*sin(cycle*7.+s*32.415)+.018*cos(cycle*5.+address);
 float flick=.842+.239*gate+.117*s;
 seed=s;
 lamp=mix(harbor_lamp(int(district+.1)),vec3(1.,.819,.609),s*.241)*vec3(1.,.817,.702);
 strength=night*gate*hum*flick*(.454+s*.653);
}
float bar(float p,float h,float a){
 return 1.-smoothstep(h,h+a,abs(p));
}
void fragment(){
 vec2 q=UV*2.-1.;
 vec2 edge=max(fwidth(q),vec2(.001));
 float arch=step(11.5,fixture);
 float body=clamp(1.-.386*abs(q.x)-.223*abs(q.y),.21,1.);
 float taper=.723+.393*body-.151*q.y;
 float glow=exp(-2.76*length(q-vec2((seed-.5)*.47,-.363)));
 float lattice=.0;
 if(edge.x<.292 && edge.y<.492){
  float vert=bar(abs(q.x)-.497,.026,edge.x)*max(.0,1.-edge.x*3.428);
  float crossbar=bar(q.y+.261,.024,edge.y)*max(.0,1.-edge.y*1.87);
  float transom=bar(q.y-.529,.031,edge.y);
  float sash=bar(q.x,.049,edge.x)*max(.0,1.-edge.x*2.79);
  float line=step(.385,q.y)*bar(abs(q.x)+q.y-.983,.044,max(edge.x,edge.y));
  lattice=max(max(vert,crossbar)*.716,max(transom,max(sash,line)));
  lattice*=max(.0,1.-max(edge.x,edge.y)*2.222);
  if(fixture==10.)lattice=.0;
 }
 float thin=1.-.901*lattice;
 vec3 color=mix(vec3(.069,.122,.143),vec3(.293,.459,.468),(.5+.411*q.y)*(.467+.412*seed));
 color*=.713+.299*body;
 // A partially drawn, scalloped interior curtain. Falloff remains smooth at distance.
 float cloth=.0;
 if(seed>.667){
  float x=(seed>.841?1.:-1.)*q.x;
  float crest=.292+.381*(1.-q.y)+.034*sin(q.y*11.+seed*24.);
  cloth=smoothstep(crest-edge.x,crest+edge.x,x)*(.51+.112*sin(x*33.));
 }
 vec3 amber=lamp*strength*(taper+.394*glow)*thin*(1.-cloth);
 float beam=1.+arch*.49;
 vec3 paper=mix(vec3(.121,.166,.15),vec3(.526,.354,.232),.384+.517*seed)*thin;
 ALBEDO=to_engine(mix(color,paper,.124+.235*strength)*thin);
 EMISSION=amber*beam+vec3(.072,.101,.122)*(1.-night)*thin;
 ROUGHNESS=.264;
 METALLIC=.081;
 SPECULAR=.461;
}



