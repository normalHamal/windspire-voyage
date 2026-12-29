// Variable-radius far blur. Read the actual view-space distance. Reject samples
// in front of the focus boundary, so an eyelash never blooms into the skyline.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D image : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform float distance_m = 1.2;
uniform float sharp = 0.21;
uniform float depth_rolloff = .41;
uniform float far_exposure = 1.;
uniform float radius = 0.013;

float z_m(vec2 uv, mat4 ip) {
 float value = textureLod(zbuf,uv,0.).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 vec3 ndc=vec3(uv,value)*2.-1.;
 #else
 vec3 ndc=vec3(uv*2.-1.,value);
 #endif
 vec4 frag=ip*vec4(ndc,1.);
 return abs(frag.z)/max(0.00001,abs(frag.w));
}
void vertex() {
 POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment() {
 vec2 uv=SCREEN_UV;
 vec3 central=textureLod(image,uv,0.).rgb;
 float at=z_m(uv,INV_PROJECTION_MATRIX);
 float scale=smoothstep(sharp,sharp*2.7+depth_rolloff,at-distance_m);
 vec2 spread=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.)*scale*radius;
 vec3 result=central;
 if(scale>.002) {
  float level=clamp(log2(max(1.,radius*VIEWPORT_SIZE.y*scale*.278)),0.,3.7);
  vec3 mixed=textureLod(image,uv,level).rgb;
  float weight=1.;
  vec2 dir=vec2(1.,0.);
  mat2 spiral=mat2(vec2(-.73736888,.67549029),vec2(-.67549029,-.73736888));
  for(int i=0;i<19;i++){
   dir=spiral*dir;
   vec2 spot=uv+spread*dir*sqrt((float(i)+.6)/19.);
   float z=z_m(spot,INV_PROJECTION_MATRIX);
   float sample_weight=smoothstep(sharp*.5,sharp*1.5,z-distance_m);
   vec3 c=textureLod(image,spot,level).rgb;
   float glint=1.+.82*smoothstep(.62,1.,max(c.r,max(c.g,c.b)));
   mixed+=c*(sample_weight*glint);
   weight+=sample_weight*glint;
  }
  result=mix(central,mixed/weight,min(scale*2.4,1.));
 }
 ALBEDO=result*mix(1.,far_exposure,scale);
}

