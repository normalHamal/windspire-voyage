// Soft sclera, radial fibres and a narrow dark limbus. Reflection is in view
// space and is independent of the iris pigment beneath the corneal dome.
shader_type spatial;
#include "res://shaders/cornea.gdshaderinc"
uniform sampler2D iris : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 pigment : source_color=vec4(.887,.865,.782,1.);
uniform float glimmer=.866;
uniform vec3 response = vec3(.957,.809,0.);
#include "res://shaders/aperture.gdshaderinc"
// Stand-alone portrait stages receive skull and lid poses. In the overview
// the same material can still be shared by the whole party at neutral light.
uniform mat4 to_socket;
uniform vec4 lid_flex=vec4(3.0);
varying vec2 position_mm;
void vertex(){
 position_mm=((to_socket*vec4(VERTEX,1.0)).xy-vec2(0.0,1.76))*1000.0;
}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 vec3 n=normalize(NORMAL);
 // Contract or dilate only the pupil. Radial fibres close to the margin
 // follow it smoothly. Points at the limbus retain their original UVs.
 float radius=clamp(response.x,.756,1.342);
 float iris_mask=1.-smoothstep(.126,.358,r);
 vec2 cell=.5+.5*p/mix(1.,radius,iris_mask);
 vec3 base=texture(iris,cell).rgb;
 float d=clamp(dot(VIEW,n),.0,1.);
 float limbus=1.-smoothstep(.0,.045,abs(r-.37));
 float white=smoothstep(.373,.484,r);
 float inner=smoothstep(.141,.188,length(cell-.5)*2.)*(1.-smoothstep(.29,.382,r));
 float bloom=inner*smoothstep(-.118,.272,p.y);
 float shadow=smoothstep(-.162,.278,-p.y);
 vec3 shell=mix(vec3(dot(base,vec3(.299,.587,.114))),base,.69);
 vec3 c=mix(base,shell,white);
 c*=1.-.12*limbus;
 c*=1.-.143*shadow;
 c+=vec3(.026,.021,.019)*white;
 c+=vec3(.039,.020,.009)*bloom;
 c+=vec3(.037,.028,.021)*inner*max(0.,p.y*3.);
 c+=vec3(.013,.031,.039)*white;
 // Narrow radial crypts and very faint capillary forks are visible only
 // when the iris covers enough pixels to support them.
 float pixel=length(fwidth(p));
 float near_sight=1.-smoothstep(.009,.067,pixel);
 float angle=atan(p.y,p.x+.0000005);
 float f=angle+.047*sin(7.*angle+6.*r)+.013*sin(18.*angle-17.*r);
 float furrow=.446*sin(77.*f+11.*r)+.354*sin(f*41.+13.*r)+.216*sin(f*139.-21.*r);
 float grain=1.-smoothstep(.006,.022,pixel);
 float track=length(cell-.5)*2.;
 float flute=inner*(.51+.49*sin(track*35.+sin(angle*31.)));
 float wreath=1.-smoothstep(.006,.031+pixel,abs(track-.19-.008*furrow));
 c*=1.+inner*.101*near_sight+.21*furrow*grain*flute;
 c+=vec3(.031,.019,.008)*wreath*near_sight;
 float line=sin(14.*angle+1.1*sin(r*11.+angle*5.)+.24*sin(angle*12.+r*43.)+.063*sin(angle*3.+r*127.));
 float vessel=(1.-smoothstep(.022,.184+pixel*8.,abs(line)))*smoothstep(.491,.872,r)*
  (1.-smoothstep(.004,.023,pixel));
 vessel*=.373+.627*smoothstep(.0,1.,cos(angle*6.+r*5.4));
 c*=vec3(1.+.023*vessel,1.-.157*vessel,1.-.141*vessel);
 // Shadow from the upper lashes and a soft, cooler scleral transition.
 float edge=white*smoothstep(.382,.814,r);
 float cover=smoothstep(.03,.337,-p.y+.068*p.x);
 float border=1.-smoothstep(.003,.164,abs(r-.386));
 vec3 shadow_c=vec3(.085,.149,.161)*cover;
 c*=1.-shadow_c*(.49+.51*white);
 c=mix(c,c.bgr*vec3(.89,.99,1.052),white*.164);
 c+=vec3(.006,.025,.049)*white*(1.-.64*edge);
 c+=vec3(.018,.026,.033)*border*(1.-cover);
 c*=1.-edge*vec3(.059,.114,.125);
 float spec=dot(n,VIEW);
 float transmission=inner*(1.-cover)*smoothstep(.092,.312,p.y+.118*p.x);
 c+=vec3(.053,.033,.012)*transmission;
 vec3 shade=aperture_light(position_mm,lid_flex);
 c=mix(c,c*vec3(1.036,.882,.854),white*shade.y);
 ALBEDO=c*pigment.rgb*(1.-shade.x*vec3(.749,.852,.913));
 ROUGHNESS=mix(.186,.337,white*.774);
 SPECULAR=.077;
 vec3 film=lens_glint(VIEW,n,glimmer)*(.572+.104*response.y);
 vec3 ray=reflect(-VIEW,n);
 float upper=smoothstep(.207,.628,ray.y);
 float edge_sheen=smoothstep(.227,.723,d)*(1.-smoothstep(.455,.662,r));
 vec3 skylight=vec3(.697,.849,1.004)+vec3(.6,.016,-.591)*response.z;
 float strip=pow(max(0.,dot(ray,normalize(vec3(-.47,.246,.819)))),46.);
 film+=skylight*(.058*upper+.094*strip)*edge_sheen*response.y;
 // Soft rectangular catchlight follows the corneal reflection vector.
 vec2 lamp=vec2(ray.x+.401,ray.y-.423);
 lamp.x-=.259*lamp.y;
 vec2 chip=abs(lamp)*vec2(7.231,21.);
 float tile=1.-smoothstep(.369,1.14+pixel*12.,max(chip.x,chip.y));
 film+=skylight*.179*tile*response.y*near_sight;
 // Reflected studio panels are filtered in reflection space. Integrate
 // the area of a small softbox when it occupies only part of a pixel.
 vec2 mark=ray.xy-vec2(-.413,.247);
 float aperture=clamp(length(fwidth(ray)),.0,.85);
 float blur=aperture*.277;
 float lam=1.-smoothstep(.046,.109+blur,
    length(vec2(mark.x*.775+.12*mark.y,mark.y*1.313)));
 float density=.0078/(.0078+blur*blur);
 float arc=dot(ray,normalize(vec3(.433,.203,.865)));
 float arc2=dot(ray,normalize(vec3(-.707,.062,.718)));
 float glint=lam*density*smoothstep(.176,.681,ray.z);
 float key2=pow(max(0.,arc),387.)*.31+pow(max(0.,arc2),246.)*.18;
 vec3 panels=vec3(1.,.96,.909)*glint*.921+skylight*key2;
 float ceiling=smoothstep(.0,.343,ray.y)*(1.-smoothstep(.428,.751,ray.y));
 float fringe=smoothstep(.658,.972,ray.x*ray.x+ray.y*ray.y);
 vec3 sky=skylight*(.063*ceiling+.019*fringe)*edge_sheen;
 film+=response.y*(panels+sky)*(1.-.747*cover)*smoothstep(.337,.84,spec);
 film*=1.-smoothstep(.157,.39,pixel);
 float falloff=smoothstep(.18,.8,d);
 float soft=pow(max(.0,dot(reflect(-VIEW,n),normalize(vec3(-.14,.38,.876)))),9.);
 vec3 tint=c*(.036+.145*white+.189*bloom)*vec3(.91,1.,1.08);
 EMISSION=film*(.896-.38*white)+tint+vec3(.022,.034,.057)*soft*falloff;
 EMISSION*=1.-shade.x*vec3(.539,.627,.68);
 EMISSION+=vec3(.013,.019,.024)*shade.z*(1.-shade.x);
}

