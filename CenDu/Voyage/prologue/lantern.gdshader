// Thin oil-paper screens around a swaying source. The shadows of the
// birds, frame and curved reeds are real meshes in front of the six panes.
shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float clock;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float a=clock;
 float ember=.061*sin(a*13.3)+.042*sin(a*7.09+1.7)+.041*sin(a*2.11);
 float d=length(vec2(1.07*(local.y-.126-.006*sin(a*3.28)),local.x*.53))/.119;
 float grain=fract(sin(dot(floor(local.xy*2100.),vec2(12.104,59.17)))*23431.79);
 float brightness=clamp(1.-d*d+.037*grain+ember,0.,1.);
 vec3 c=mix(vec3(.871,.254,.054),vec3(1.,.908,.613),brightness);
 ALBEDO=c;
}

