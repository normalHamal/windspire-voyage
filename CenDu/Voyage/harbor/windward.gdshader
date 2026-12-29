shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://harbor/salt.gdshaderinc"
uniform sampler2D salt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float cycle=.0;
uniform float night=.0;
varying flat vec3 color;
varying flat float shape;
void vertex(){
 color=harbor_tint(int(round(COLOR.r*31.)));
 shape=round(COLOR.b*4.);
 float t=COLOR.g*6.2831853;
 float drop=COLOR.a*3.;
 float v=UV.y;
 float phase=cycle*4.+t-4.973*v+UV.x*3.461;
 float gust=.69+.289*cos(cycle*2.+t*.62);
 vec3 d=vec3(.674+.221*sin(phase),.081+.052*sin(phase*2.),.276*cos(phase+t)+.116*sin(cycle*5.+UV.x));
 VERTEX+=d*(drop*gust*v*v*.237);
 NORMAL=normalize(NORMAL+vec3(.131*cos(phase)*v,.213*v*sin(phase),.03*gust));
}
void fragment(){
 vec3 base=color;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec2 q=UV;
 float flag=min(min(q.x,1.-q.x),min(q.y,1.-q.y));
 float border=smoothstep(.016,.036,flag)*(1.-smoothstep(.043,.059,flag));
 float cut=length((q-vec2(.5,.487))*vec2(1.,1.281));
 float trace=1.-smoothstep(.018,.034,abs(cut-.217));
 float wing=1.-smoothstep(.011,.037,abs(q.y-.433-abs(q.x-.5)*.456));
 float quill=1.-smoothstep(.015,.037,abs(q.x-.5));
 float feather=max(wing,quill*(1.-smoothstep(.087,.117,abs(q.y-.454))));
 feather*=1.-smoothstep(.149,.177,abs(q.x-.5));
 float weave=dot(to_srgb(texture(salt,q*vec2(.976,1.764)).rgb),vec3(.27,.61,.12));
 vec3 trim=vec3(.991,.768,.424);
 if(color.r>.84)trim=vec3(.326,.187,.127);
 base=mix(base,trim,max(border,max(trace,feather))*.89);
 base*=.712+.561*weave;
 ALBEDO=to_engine(base);
 ROUGHNESS=.771;
 SPECULAR=.16;
 BACKLIGHT=base*.371;
 EMISSION=vec3(.012,.021,.034)*night;
}



