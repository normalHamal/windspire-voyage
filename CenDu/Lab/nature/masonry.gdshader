shader_type spatial;
// World scale, independent of the size or UV layout of an individual ruin.
// Blend tangent-space slopes on the three projection planes, then perturb the
// interpolated mesh normal. This preserves bevels and corners under nonuniform scale.
uniform sampler2D stone_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_nor : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D moss_arm : filter_linear_mipmap,repeat_enable;
uniform vec4 tint : source_color=vec4(1.);
uniform float span=3.6;
uniform float moss=.27;
uniform float grit=1.;
uniform float tone=.53;
uniform float base_lift=.0;
uniform bool use_vertex_ao=false;
varying vec3 world;
varying vec3 wn;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 x){
 vec3 a=fract(vec3(x.xyx)*vec3(.103,.133,.137));
 a+=dot(a,a.yzx+13.963);
 return fract((a.x+a.y)*a.z);
}
float field(vec2 x){
 vec2 p=floor(x),t=fract(x);
 t*=t*(3.-2.*t);
 return mix(mix(hash(p),hash(p+vec2(1.,0.)),t.x),mix(hash(p+vec2(0.,1.)),hash(p+1.),t.x),t.y);
}
vec3 triplanar(sampler2D tex, vec3 p, vec3 b){
 return texture(tex,vec2(p.z,-p.y)).rgb*b.x+texture(tex,p.xz).rgb*b.y+texture(tex,vec2(p.x,-p.y)).rgb*b.z;
}
void fragment(){
 vec3 p=world/max(.045,span);
 vec3 n=normalize(wn);
 vec3 b=abs(n);
 b*=b;b*=b;b*=b;
 b/=max(dot(b,vec3(1.)),.000001);
 vec3 stone=triplanar(stone_diff,p,b);
 vec3 arm=texture(stone_arm,vec2(p.z,-p.y)).rgb*b.x+texture(stone_arm,p.xz).rgb*b.y+texture(stone_arm,vec2(p.x,-p.y)).rgb*b.z;
 vec2 x=(texture(stone_nor,vec2(p.z,-p.y)).rg*2.-1.)*b.x;
 vec2 y=(texture(stone_nor,p.xz).rg*2.-1.)*b.y;
 vec2 z=(texture(stone_nor,vec2(p.x,-p.y)).rg*2.-1.)*b.z;
 vec3 slope=vec3(y.x+z.x,x.y+z.y,x.x-y.y);
 vec3 face_n=normalize(n+(slope-n*dot(n,slope))*grit);
 NORMAL=normalize(mat3(VIEW_MATRIX)*face_n);
 vec2 q=vec2(world.x+world.z*.71,world.z-world.y*.61);
 float cloud=field(q*.613);
 float stains=field(q*vec2(2.6,.83)+cloud*.66);
 float l=dot(stone,vec3(.261,.67,.069));
 vec3 clean=mix(stone,vec3(l),tone)+vec3(base_lift);
 vec2 growth_uv=(world.xz+vec2(.374,.728)*world.y)*.741;
 vec3 patina=texture(moss_diff,growth_uv).rgb;
 vec2 weather=texture(moss_arm,growth_uv*vec2(.68,.42)).rg;
 float coverage=cloud*.31+stains*.36+weather.g*.21+(1.-arm.r)*.17+.281*max(n.y,0.)+.045*max(n.z,0.)+.133*(1.-smoothstep(-.16,.57,world.y));
 float roots=1.-smoothstep(.03,.416,world.y);
 float streak=field(vec2(world.x*.873+world.z*1.276,world.y*.218)*4.143);
 float grown=smoothstep(.882,1.051,coverage+moss*.573+streak*.071+roots*.091)*min(1.,moss*4.5);
 vec3 moss_tone=vec3(.214,.269,.132)*(.514+dot(patina,vec3(1.))*.842);
 if(!OUTPUT_IS_SRGB)moss_tone=pow(max(moss_tone,vec3(0.)),vec3(1.61));
 clean=mix(clean,moss_tone,grown*.84);
 float occlusion=mix(1.,arm.r,.77)*(.817+.164*cloud+.12*stains)*(1.-.18*roots);
 float detail=use_vertex_ao?COLOR.r:1.;
 ALBEDO=clean*tint.rgb*detail*occlusion;
 AO=clamp(arm.r*detail,0.,1.);
 ROUGHNESS=clamp(mix(arm.g*.912,.915,grown),.413,.966);
 SPECULAR=.275;
}
