// Resident portrait cornea. One diffused upper window and a dimmer bounce.
// All measurements and lens response come from this camera's copy. The
// adventure skin, ordinary iris, and studio actor retain their own material.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D iris : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 pigment : source_color=vec4(.87,.846,.83,1.);
uniform vec3 response=vec3(.952,.82,.0);
uniform mat4 to_socket;
uniform vec4 lid_flex;
uniform vec4 arc_top;
uniform vec4 move_top;
uniform vec4 bend_top;
uniform vec4 arc_low;
uniform vec4 move_low;
uniform vec4 bend_low;
uniform vec3 dome_l;
uniform vec3 dome_r;
uniform float spacing=33.;
varying vec2 at_mm;
varying vec3 dome_normal;

void vertex(){
 at_mm=(to_socket*vec4(VERTEX,1.)).xy*1000.;
 vec3 centre=at_mm.x>0.?dome_l:dome_r;
 dome_normal=(MODELVIEW_MATRIX*vec4(VERTEX-centre,0.)).xyz;
}

float margin(vec4 u,float side,float motor,vec4 arc,vec4 motion,vec4 bend){
 return dot(u,arc+motion*motor)+u.z*u.z*(bend.x+motor*bend.y)
       +motor*motor*bend.z+side*bend.w;
}

vec4 aperture(){
 // The two canthi are held at the eye socket. Movement rapidly attenuates
 // toward either end. The measured contours follow each actor's resting
 // brow tension and the actual skinned margin as the lids close.
 float side=at_mm.x>0.?1.:-1.;
 float x=clamp((abs(at_mm.x)-spacing)/14.,-1.04,1.04);
 vec4 powers=vec4(1.,x,x*x,x*x*x);
 vec2 m=side>0.?lid_flex.xy:lid_flex.zw;
 float top=margin(powers,side,m.x,arc_top,move_top,bend_top);
 float base=margin(powers,side,m.y,arc_low,move_low,bend_low);
 float footprint=clamp(.43*length(fwidth(at_mm)),.027,1.28);
 float upper=top-at_mm.y;
 float lower=at_mm.y-base;
 float root=1.-smoothstep(-.23-footprint,2.38+footprint,upper);
 float arch=1.-smoothstep(-.348-footprint,1.061+footprint,lower);
 float corner=smoothstep(.627,1.02,abs(x));
 float occlusion=1.-(1.-root*.521)*(1.-arch*.254)*(1.-corner*.46);
 float wet=(1.-smoothstep(.029,.235+footprint,abs(lower-.253)))*(1.-corner);
 float opening=smoothstep(.19,2.47,top-base)*(1.-smoothstep(.65,.97,m.x));
 return vec4(occlusion,wet,opening,root);
}

// Integrate a nonuniform, sloping diffuser in reflection space. Both
// reflections broaden continuously when they approach a single screen pixel.
vec3 reflections(vec3 view,vec3 n,float iris_disc,float open_gate,float roof){
 vec3 r=reflect(-view,n);
 vec2 q=r.xy-vec2(-.301,.343);
 float blur=min(.43,length(fwidth(r))*.297);
 float diffuse=.126/(.126+blur*.74);
 float fill=.084/(.084+blur*.72);
 vec2 u=vec2(q.x+.19*q.y+.72*q.y*q.y,q.y-.087*q.x)/vec2(.145+blur,.094+blur);
 vec2 f=vec2(r.x-.417,r.y-.192);
 f=vec2(f.x-.22*f.y,f.y+.15*f.x)/vec2(.102+blur,.071+blur);
 float lamp=exp2(-1.447*dot(u,u));
 float feather=exp2(-.417*dot(u,u));
 // The window edge partially shades one corner of the patch.
 float fringe=smoothstep(-.58,.74,.284*u.x-.65*u.y-.131*u.x*u.x);
 vec2 hot=u-vec2(.036,.175);
 float glow=exp2(-5.32*dot(hot,hot));
 float main_energy=(.625*glow+lamp*(.522+.201*fringe)+.155*feather)*diffuse;
 float bounce=(.293*exp2(-1.153*dot(f,f))+.047*exp2(-.38*dot(f,f)))*fill;
 float fresnel=1.-clamp(dot(view,n),.0,1.);
 float ceiling=smoothstep(.154,.711,r.y)*(1.-smoothstep(.793,.99,r.y));
 vec3 key=vec3(1.,.975,.927)+response.z*vec3(.396,-.089,-.616);
 vec3 wall=vec3(.627,.819,1.023)+response.z*vec3(.57,.091,-.404);
 vec3 reflected=key*main_energy+wall*bounce;
 reflected+=wall*(.089*ceiling+.027*fresnel*fresnel+.061*smoothstep(-.493,.223,r.y));
 reflected*=smoothstep(.083,.686,r.z)*(.22+.78*iris_disc);
 return reflected*(.32+.68*response.y)*open_gate*(1.-.43*roof);
}

void fragment(){
 vec2 p=(UV-.5)*2.;
 float radial=length(p);
 float footprint=length(fwidth(p));
 float fine=1.-smoothstep(.024,.102,footprint);
 float close=1.-smoothstep(.009,.045,footprint);
 vec3 n=normalize(mix(normalize(NORMAL),normalize(dome_normal),.712));
 // Map the contracting pupil and its adjacent fibres while preserving
 // both the limbal boundary and the pigmentation painted in the source map.
 float iris_disc=1.-smoothstep(.372,.438,radial);
 float amplitude=clamp(response.x,.756,1.342);
 float flex=1.-smoothstep(.142,.359,radial);
 vec2 sample_position=p/mix(1.,amplitude,flex);
 float radius=length(sample_position);
 vec3 base=texture(iris,.5+.5*sample_position).rgb;
 float pupil=smoothstep(.137,.177,radius);
 float fibres=pupil*(1.-smoothstep(.323,.392,radial));
 float white=smoothstep(.378,.478,radial);
 float limbus=1.-smoothstep(.0,.034+footprint*.374,abs(radial-.375));
 vec4 shade=aperture();

 float angle=atan(p.y,p.x+.0000004);
 float twist=angle+.037*sin(7.*angle+5.6*radial)+.018*sin(18.*angle-radial*8.);
 float ridges=.61*sin(51.*twist+9.*radius)+.34*sin(91.*twist-16.*radius)+.18*sin(145.*twist);
 float wreath=1.-smoothstep(.003,.032+footprint,abs(radius-.198-.014*ridges));
 float under=smoothstep(-.129,.273,p.y+.131*p.x);
 vec3 warmth=vec3(.042,.018,.006)*(.34+.87*under);
 vec3 colour=base*(1.+fibres*(.263+.21*ridges*close));
 colour+=fibres*(warmth+vec3(.033,.017,.005)*wreath*fine);
 colour*=1.-.184*limbus;
 // A cool, slightly desaturated sclera, shaded by the lids in skull
 // space. Shadows therefore stay put when the eye turns beneath them.
 vec3 grey=vec3(dot(colour,vec3(.296,.583,.121)));
 colour=mix(colour,mix(colour,grey,.294)+vec3(.017,.033,.049),white);
 colour*=1.-white*vec3(.091,.142,.154)*smoothstep(.43,.841,radial);
 colour=mix(colour,colour*vec3(1.063,.924,.879),shade.x*white);
 // Allow the very narrow lateral seam at grazing incidence to fall in
 // the same shadow as the lash roots when the two margins meet.
 float incident=mix(.114,1.,shade.z);
 ALBEDO=colour*pigment.rgb*(1.-shade.x*vec3(.752,.826,.892))*incident;
 // Physical lights supply a broad sheen. The diffuser carries the small
 // glint, so no hard metallic line is added on top of the reflections.
 ROUGHNESS=mix(.31,.414,white);
 SPECULAR=.032*incident;
 vec3 reflected=reflections(normalize(VIEW),n,iris_disc,shade.z,shade.w);
 vec3 transmitted=colour*(.041+.136*white+.192*fibres);
 transmitted+=fibres*vec3(.014,.006,.002)*under;
 float tear=shade.y*shade.z*(1.-smoothstep(.371,.941,length(fwidth(at_mm))));
 EMISSION=(reflected+transmitted*incident)*(1.-shade.x*vec3(.506,.627,.681));
 EMISSION+=vec3(.019,.024,.029)*tear*(1.-shade.x);
}

