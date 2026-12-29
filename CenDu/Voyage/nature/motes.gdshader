shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec4 glint:source_color=vec4(1.,.851,.53,1.);
varying float brightness;
void vertex(){
 vec3 center=MODEL_MATRIX[3].xyz;
 float h=INSTANCE_CUSTOM.r;
 float q=TIME*mix(.48,.917,h);
 center.x+=.716*sin(q+.249*center.z+center.y);
 center.z+=.871*cos(.757*q+.311*center.x+.307*center.z);
 center.y+=.449*cos(q*.827+center.z);
 vec3 view=(VIEW_MATRIX*vec4(center,1.)).xyz;
 float a=length(view);
 float size=(.011+.022*h)*clamp(a*.191,.741,1.28);
 POSITION=PROJECTION_MATRIX*vec4(view+vec3(VERTEX.xy*size,.0),1.);
 float drift=.5+.5*sin(1.431*q+center.x)*cos(1.631*q+center.z);
 brightness=.964*pow(drift,2.)*smoothstep(.764,2.367,a)*(1.-smoothstep(7.,19.,a));
}
void fragment(){
 float d=length(UV*2.-1.);
 float spot=max(0.,1.-d);
 ALBEDO=glint.rgb;
 ALPHA=brightness*spot*spot;
}
