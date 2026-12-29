shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 focus_color : source_color=vec3(0.26,0.363,0.39);
uniform vec3 rim_color : source_color=vec3(0.034,0.076,0.097);
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p);
 f=f*f*(3.0-2.0*f);
 vec4 d=vec4(0.0,1.0,43.,44.)+i.x+43.0*i.y;
 vec4 r=fract(sin(d)*3735.331);
 return mix(mix(r.x,r.y,f.x),mix(r.z,r.w,f.x),f.y);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 q=vec2((uv.x-.537)*1.68,uv.y-.413);
 float r=dot(q,q);
 vec2 t=uv*vec2(4.,2.7)+TIME*.0037;
 float n=noise2(t)*.56+noise2(2.35*t-.53)*.28+noise2(5.2*t)*.105+noise2(12.7*t)*.055;
 vec3 color=mix(rim_color,focus_color,exp(-5.9*r)*(0.88+.45*(n-.38)));
 float glow=exp(-7.5*dot(q+vec2(.381,.1),q+vec2(.381,.1)));
 color+=vec3(.133,.083,.021)*glow*(n+.2);
 ALBEDO=color+(fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.0671,.005834))))-.5)*.007;
}
