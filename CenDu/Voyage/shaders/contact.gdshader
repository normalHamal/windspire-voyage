shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, fog_disabled;
uniform float power : hint_range(0.0,1.0)=0.0;
void fragment(){
 float fresnel=pow(1.0-clamp(dot(VIEW,NORMAL),0.,1.),2.);
 ALBEDO=vec3(1.0,.45,.197)*(.31+.69*fresnel);
 ALPHA=power*(.471+.337*fresnel);
}

