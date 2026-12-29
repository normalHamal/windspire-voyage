// Photographic close focus for the letters and the performance, in scene metres.
// Depth-inclusive taps keep sky colours from bleeding through folded paper.
shader_type spatial;
render_mode unshaded,depth_test_disabled,depth_draw_never,cull_disabled,fog_disabled;
uniform sampler2D view_map:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D range_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform float focal=1.;
uniform float width=6.24;
uniform float stop=.057;
uniform int quality=2;
uniform float exposure=1.;
uniform float warmth=0.;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
float metres(vec2 uv,mat4 inv){
 float z=textureLod(range_map,uv,0.).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 vec3 ndc=vec3(uv,z)*2.-1.;
 #else
 vec3 ndc=vec3(uv*2.-1.,z);
 #endif
 vec4 q=inv*vec4(ndc,1.);
 return -q.z/q.w;
}
float coc(float z){
 float error=max(.0,abs(z-focal)-focal*stop);
 return width*min(1.,error/max(.01,z));
}
void fragment(){
 vec2 st=SCREEN_UV;
 float z=metres(st,INV_PROJECTION_MATRIX);
 float radius=coc(z);
 vec3 orig=textureLod(view_map,st,.0).rgb;
 vec3 colour=orig;
 if(radius>.26){
  vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.)*(radius/900.);
  vec2 dir=vec2(.4377,.8991);
  mat2 spin=mat2(vec2(-.737369,.675490),vec2(-.675490,-.737369));
  float light=1.;
  // The aperture is an approximately uniform disc.
  int count=quality>=2?26:(quality==1?15:8);
  for(int i=0;i<26;i++){
   if(i==count)break;
   dir=spin*dir;
   float k=sqrt((float(i)+.42)/float(count));
   vec2 uv=st+pitch*k*dir;
   vec3 rgb=textureLod(view_map,uv,0.).rgb;
   float d=metres(uv,INV_PROJECTION_MATRIX);
   float cov=d<z-focal*.031?smoothstep(-.4,.36,coc(d)-radius*k):1.;
   float y=dot(rgb,vec3(.244,.67,.086));
   // Weigh small points of light more than the haze around them.
   cov*=1.+1.81*y*y*y*y;
   colour+=rgb*cov;
   light+=cov;
  }
  colour/=light;
 }
 vec2 gate=st*2.-1.;
 float rim=dot(gate*vec2(.817,1.),gate*vec2(.817,1.));
 vec3 cold=vec3(.934,1.021,1.047);
 vec3 warm=vec3(1.044,.999,.952);
 float y=dot(colour,vec3(.251,.659,.09));
 colour*=mix(cold,warm,clamp(warmth+smoothstep(.048,.76,y),0.,1.));
 colour=(colour-.355)*1.047+.355;
 colour=max(vec3(0.),colour*exposure);
 colour*=1.-.14*smoothstep(.31,1.745,rim);
 ALBEDO=colour;
 ALPHA=1.;
}

