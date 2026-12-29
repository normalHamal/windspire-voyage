shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform float clock=0.;
varying vec3 world;
float hash(vec2 x){
 vec3 p=fract(x.xyx*vec3(.091,.106,.131));
 p+=dot(p,p.yzx+19.);
 return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 u=vec2(world.x+.648*world.z,world.y+clock*5.87);
 float a=noise(u*vec2(7.53,.632));
 float b=noise(u*vec2(3.14,.436)+u.y*.166);
 float foam=noise(u*vec2(19.41,.751)+a*1.27);
 float foam2=noise(u*vec2(37.78,3.94)+b);
 float cloud=.19*a+.297*b+.37*foam+.143*foam2;
 float taper=smoothstep(-25.,-9.,world.y);
 vec3 c=mix(vec3(.336,.512,.556),vec3(.844,.899,.888),cloud*1.31);
 ALPHA=clamp(.153+cloud*.946,.096,.858)*taper;
 ALBEDO=c;
}

