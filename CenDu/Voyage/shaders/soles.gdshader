shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Ground-plane coordinates in metres, the ends of each boot and the heel rise.
varying vec2 floor_point;
uniform vec4 left_boot;
uniform vec4 right_boot;
uniform vec2 pressure=vec2(0.);
uniform float density=1.;

void vertex(){
 floor_point=VERTEX.xz;
}
float foot(vec4 ends) {
 vec2 along=ends.zw-ends.xy;
 float t=clamp(dot(floor_point-ends.xy,along)/max(dot(along,along),0.0001),-.23,1.12);
 float d=length(floor_point-ends.xy-along*t);
 return (1.-smoothstep(.023,.118,d))*.71+(1.-smoothstep(.045,.208,d))*.27;
}
void fragment(){
 float d=length(floor_point*vec2(1.23,1.01));
 float broad=(1.-smoothstep(.016,.716,d))*.45;
 float contact=max(foot(left_boot)*pressure.x,foot(right_boot)*pressure.y);
 ALBEDO=vec3(.012,.015,.021);
 ALPHA=(broad+contact*(1.-broad)*.727)*density;
}
