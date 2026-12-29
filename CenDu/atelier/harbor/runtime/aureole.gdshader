shader_type spatial;
render_mode blend_add,unshaded,cull_back,depth_draw_never,fog_disabled;
#include "res://harbor/salt.gdshaderinc"
// A shallow, depth-tested layer of moist air over each lantern recess.
// Bloom in the night preview remains available in the compatibility renderer.
uniform float night=.0;
uniform float wave=.0;
uniform float cycle=.0;
varying flat vec3 source;
varying flat float heat;
void vertex(){
 float address=round(COLOR.r*31.)+round(COLOR.g*31.)*32.;
 float start=.984*address/812.;
 float gate=smoothstep(start,start+.016,wave);
 float flicker=.917+.066*sin(cycle*3.+address);
 float gleam=.6+.541*fract(address*.381966+.112);
 source=harbor_lamp(int(round(COLOR.b*7.)))*vec3(1.,.826,.694);
 heat=night*gate*gleam*flicker;
}
void fragment(){
 vec2 p=UV*2.-1.;
 float radius=dot(p,p);
 float haze=exp(-5.2*radius)*(1.-smoothstep(.49,.96,radius));
 float angle=smoothstep(.06,.57,dot(NORMAL,VIEW));
 ALBEDO=source*.516;
 ALPHA=clamp(haze*angle*heat*.683,.0,1.);
}

