shader_type canvas_item;
render_mode unshaded;
uniform vec3 edge : source_color=vec3(.02,.04,.05);
uniform vec3 wash : source_color=vec3(.125,.29,.38);
uniform vec3 glow : source_color=vec3(.67,.47,.24);
uniform float phase=0.;
float noise2(vec2 p) {
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 vec4 p0=dot(i,vec2(1.,43.))+vec4(0.,1.,43.,44.);
 vec4 m=fract(sin(p0)*3735.33);
 return mix(mix(m.x,m.y,f.x),mix(m.z,m.w,f.x),f.y);
}
float field(vec2 t) {
 return .52*noise2(t)+.267*noise2(2.35*t-.53)+.14*noise2(5.2*t)+.073*noise2(12.7*t);
}
void fragment() {
 vec2 uv=UV;
 vec2 p=uv*vec2(1.778,1.);
 vec2 flank=vec2((abs(uv.x-.5)-.257)*1.778,uv.y-.393);
 vec2 s=p*vec2(2.6,3.6)+vec2(phase*.189,phase*.107);
 float n=field(s);
 float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.0671,.005834))))-.5;
 float pools=exp(-8.41*dot(flank,flank));
 vec3 outc=mix(edge,wash,pools*(.649+.678*(n-.278)));
 float outside=exp(-42.*pow(abs(flank.x-.18),2.)-6.8*pow(abs(flank.y+.048),2.));
 outc+=outside*glow*.234*(n+.23);
 float spine=exp(-42.*pow(abs(uv.x-.5)*2.,2.));
 outc=mix(outc,edge,spine*.88);
 // Fine mirrored arcs refer to the wheel above the last sanctuary.
 float metal=abs(length(flank)-.365);
 float cuts=smoothstep(.194,.391,flank.x+.37)*smoothstep(.02,.256,flank.y+.37);
 float line=1.-smoothstep(.00009,.00117,metal);
 outc+=glow*.102*line*cuts;
 outc*=mix(1.,.46,smoothstep(.68,1.,uv.y));
 COLOR=vec4(outc+grain*.012,1.);
}
