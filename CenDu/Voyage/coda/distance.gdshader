// The distant town is the only geometry in this target. Foreground paper,
// hairline rigging and lamp grilles stay on the native-resolution depth pass.
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D beyond : source_color, repeat_disable, filter_linear;
uniform float aperture=.00528;
uniform float falloff=.954;
vec3 light_at(vec2 p){
 vec3 c=texture(beyond,p).rgb;
 return OUTPUT_IS_SRGB?c*c:c;
}
void fragment(){
 vec2 p=SCREEN_UV;
 vec2 r=aperture*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
 // Rounded six-blade aperture with a central cluster. The linear-weighted
 // footprint lets the lamp colours survive without large halo outlines.
 vec3 sum=light_at(p)*1.325;
 sum+=light_at(p+vec2(.0,.471)*r);
 sum+=light_at(p+vec2(.412,-.225)*r);
 sum+=light_at(p+vec2(-.412,-.225)*r);
 sum+=light_at(p+vec2(.801,.217)*r);
 sum+=light_at(p+vec2(-.801,.217)*r);
 sum+=light_at(p+vec2(.0,-.851)*r);
 sum+=light_at(p+vec2(.533,.754)*r);
 sum+=light_at(p+vec2(-.533,.754)*r);
 sum+=light_at(p+vec2(.683,-.584)*r);
 sum+=light_at(p+vec2(-.683,-.584)*r);
 vec3 colour=max(sum/11.325,vec3(.0))*falloff;
 ALBEDO=OUTPUT_IS_SRGB?sqrt(colour):colour;
}
