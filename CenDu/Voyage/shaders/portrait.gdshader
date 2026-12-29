shader_type spatial;
render_mode unshaded,depth_test_disabled,depth_draw_never,cull_disabled,fog_disabled;
uniform sampler2D image : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D depth_buffer : hint_depth_texture,filter_nearest,repeat_disable;
uniform float focal_distance=1.496;
uniform float aperture=3.351;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
float distance0(vec2 uv,mat4 inv){
 float raw=textureLod(depth_buffer,uv,.0).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 vec3 ndc=vec3(uv,raw)*2.-1.;
 #else
 vec3 ndc=vec3(uv*2.-1.,raw);
 #endif
 vec4 q=inv*vec4(ndc,1.);
 return -q.z/q.w;
}
void fragment(){
 vec2 uv=SCREEN_UV;
 float d=distance0(uv,INV_PROJECTION_MATRIX);
 float blur=aperture*smoothstep(focal_distance+.441,focal_distance+6.251,d);
 vec3 initial=textureLod(image,uv,.0).rgb;
 vec3 sum=initial;
 float den=1.;
 if(blur>.061){
  vec2 pixel=vec2(blur/900.)*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
  vec2 direction=vec2(.724,.691);
  mat2 spiral=mat2(vec2(-.737,.676),vec2(-.676,-.737));
  for(int i=0;i<18;i++){
   direction=spiral*direction;
   vec2 offset=uv+pixel*sqrt((float(i)+.85)/18.)*direction;
   float cov=smoothstep(focal_distance+.287,focal_distance+.82,distance0(offset,INV_PROJECTION_MATRIX));
   vec3 sample0=textureLod(image,offset,.0).rgb;
   cov*=1.+1.171*pow(dot(sample0,vec3(.273,.656,.071)),4.);
   sum+=sample0*cov;
   den+=cov;
  }
 }
 ALBEDO=sum/max(.0001,den);
 ALPHA=1.;
}

