// Low, wind-bent gulls at the harbour entrance. One mesh, one clock.
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float phase=.0;
varying float pale;
void vertex(){
 float p=phase*6.2831853;
 float seed=COLOR.a*19.49;
 float t=p+seed;
 vec3 movement=vec3(sin(t)*9.6,cos(t*3.+.32*seed)*.46+sin(t)*2.1,cos(t)*4.7);
 float flap=sin(t*23.+seed);
 float glide=smoothstep(-.11,.486,cos(t*3.+4.41*seed));
 vec3 v=VERTEX-vec3(UV2.x,.0,UV2.y);
 v.y+=abs(v.z)*(.173+.426*glide*flap);
 vec2 path=normalize(vec2(9.6*cos(t),-4.7*sin(t)));
 v.xz=mat2(path,vec2(-path.y,path.x))*v.xz;
 VERTEX=v+vec3(UV2.x,.0,UV2.y)+movement;
 pale=COLOR.r;
}
void fragment(){
 vec3 feather=mix(vec3(.17,.157,.169),vec3(.91,.816,.7),pale);
 ALBEDO=OUTPUT_IS_SRGB?feather:pow(feather,vec3(2.2));
}

