shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://pier/dye.gdshaderinc"
uniform sampler2D flax:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float cycle=.0;
uniform float breeze:hint_range(0.,1.22)=1.;
varying flat float hue;
varying float shadow;
varying vec3 point;
vec3 furrow(vec3 p,float flex){
 float a=sin(cycle*2.+.793*p.z+.851*p.x+.971*p.y);
 float b=sin(cycle*5.-.36*p.x+3.01*p.y-.515*p.z);
 float c=sin(cycle*3.+.429*p.x+2.1*p.z+1.46*p.y);
 float swell=flex*(.043*a+.013*b);
 return vec3(.097*flex*c+swell,.023*flex*(.363+a*b),.031*flex*c+swell*1.38);
}
void vertex(){
 point=VERTEX;
 hue=round(COLOR.r*31.);
 shadow=COLOR.g;
 float flex=COLOR.a*breeze;
 vec3 shift=furrow(VERTEX,flex);
 // Follow the material tangent so low light still reveals the fluted profile.
 vec3 across=normalize(cross(NORMAL,vec3(.0,-1.,.0)));
 vec3 down=cross(across,NORMAL);
 vec3 u=across+(furrow(VERTEX+.017*across,flex)-shift)/.017;
 vec3 v=down+(furrow(VERTEX+.017*down,min(breeze,flex+.011*breeze))-shift)/.017;
 NORMAL=normalize(cross(v,u));
 VERTEX+=shift;
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 linen=srgb_view(texture(flax,UV*vec2(1.133,2.639)).rgb);
 int index=int(hue+.1);
 vec3 dye=dry_dye(index);
 vec2 q=point.xy*vec2(150.,234.);
 vec2 thread=cos(6.283185*q)/(1.+118.*fwidth(q));
 float variation=dot(linen,vec3(.29,.433,.277));
 float wear=clamp(abs(UV.x-.5)*.271+UV.y*.102,.0,.215);
 vec3 woven=mix(dye,vec3(.823,.701,.492),wear*.324);
 if(index==16)woven*=vec3(.923,.933,.961);
 woven*=.813+variation*.45+.131*(thread.x+thread.y);
 ALBEDO=pigment(woven*(.348+.671*shadow));
 ROUGHNESS=index==9?.49:.804;
 METALLIC=index==9?.368:.005;
 SPECULAR=.208;
 BACKLIGHT=ALBEDO*(index==16?.184:.154);
}

