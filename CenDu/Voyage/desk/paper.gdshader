shader_type canvas_item;
render_mode unshaded;
uniform vec3 tone:source_color=vec3(0.95,0.914,0.82);
float salt(vec2 s){
 vec3 a=fract(s.xyx*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float haze(vec2 s){
 vec2 a=floor(s),b=fract(s);
 b=b*b*(3.-2.*b);
 return mix(mix(salt(a),salt(a+vec2(1.,0.)),b.x),mix(salt(a+vec2(0.,1.)),salt(a+1.),b.x),b.y);
}
void fragment(){
 vec2 p=UV*vec2(1500.,2000.);
 float fibre=.46*haze(p*vec2(.11,.69))+.32*haze(p*vec2(.71,.095))+.22*salt(floor(p));
 float cloud=.43*haze(p*.007)+.27*haze(p*.003)+.3*haze(p*.026);
 vec2 edge=min(UV,1.-UV);
 float stain=(1.-smoothstep(0.,.035,min(edge.x,edge.y)))*(.02+.05*cloud);
 vec3 base=tone+vec3(.91,.99,1.24)*(.099*(fibre-.5)+.109*(cloud-.5)-stain);
 float thin=pow(max(.0,sin(p.x*.124+fibre*.312)),28.);
 base-=thin*vec3(.013,.017,.019);
 COLOR=vec4(base,1.);
}
