shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// Each chimney is a tiny set of oriented density slices. A world-space origin
// and per-camera axes give two players consistent drift at opposite viewpoints.
uniform float wind=-1.;
varying float age;
varying float seed;
varying float under;
void vertex(){
 float t=wind<0.?TIME:wind;
 vec3 start=MODEL_MATRIX[3].xyz;
 float size=length(MODEL_MATRIX[0].xyz);
 seed=INSTANCE_CUSTOM.x;
 float speed=.159+.021*fract(start.x*.336+start.z*.713);
 age=fract(t*speed+INSTANCE_CUSTOM.y);
 float side=sin(seed*17.324+t*.417+start.z);
 float billow=sin(age*9.378-t*1.63+start.x);
 vec2 f=VERTEX.xy;
 float tilt=seed*6.283+age*1.772;
 vec2 flat0=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*f;
 vec3 centre=start+vec3(-4.136*age*age+side*.467*age,(age*6.378-.211),age*.607*billow)*size;
 float width=(1.655+4.931*age+.33*seed)*size;
 vec3 point=centre+width*(INV_VIEW_MATRIX[0].xyz*flat0.x+INV_VIEW_MATRIX[1].xyz*flat0.y);
 VERTEX=(inverse(MODEL_MATRIX)*vec4(point,1.)).xyz;
 under=clamp((point.y-start.y+.216)*1.942,.0,1.);
}
float grain(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1567,.1153,.1271));
 v+=dot(v,v.yxz+16.086);
 return fract((v.x+v.z)*v.y);
}
float noise(vec2 z){
 vec2 p=floor(z),l=fract(z);l=l*l*(3.-2.*l);
 return mix(mix(grain(p),grain(p+vec2(1,0)),l.x),mix(grain(p+vec2(0,1)),grain(p+1.),l.x),l.y);
}
void fragment(){
 vec2 p=UV-.5;
 vec2 u=p*5.06+seed*261.36+age*vec2(.897,2.416);
 float n=noise(u)*.603+noise(u*2.389+age)*.281+noise(u*6.873)*.116;
 float d=length(p)*2.+(n-.519)*.661;
 float mass=1.-smoothstep(.112,.93,d);
 float fade=smoothstep(.001,.092,age)*(1.-smoothstep(.39,1.,age));
 float opacity=(.301+.346*n)*(1.-age*.717);
 vec3 mist=mix(vec3(.277,.243,.243),vec3(.816,.841,.859),smoothstep(.0,.892,age));
 mist*=.793+.264*n+.128*mass;
 ALBEDO=mist;
 ALPHA=mass*fade*under*opacity;
}

