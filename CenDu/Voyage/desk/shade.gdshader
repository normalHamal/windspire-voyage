shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength=.6;
uniform float extent=.54;
uniform float roundness=.57;
void fragment(){
 vec2 p=abs(UV-.5)*2.;
 float d=mix(max(p.x,p.y),length(p),roundness);
 ALBEDO=vec3(.027,.016,.011);
 ALPHA=strength*(1.-smoothstep(extent,1.,d));
}
