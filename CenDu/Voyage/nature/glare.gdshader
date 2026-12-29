shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec4 hue:source_color=vec4(1.,.443,.178,1.);
uniform float bloom=.394;
uniform float strength=.381;
uniform float flames=.0;
varying float depth;
varying vec2 offset;
float hash(vec2 p){
 vec3 a=fract(vec3(p.xyx)*vec3(.173,.139,.161));
 a+=dot(a,a.yzx+22.672);
 return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
 vec2 j=floor(p),t=fract(p);
 t=t*t*(3.-2.*t);
 return mix(mix(hash(j),hash(j+vec2(1.,0.)),t.x),mix(hash(j+vec2(0.,1.)),hash(j+1.),t.x),t.y);
}
void vertex(){
 vec3 center=(VIEW_MATRIX*MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 offset=MODEL_MATRIX[3].xz*.203;
 depth=max(.01,-center.z);
 vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 // Move just past the emitting surface so the glow is visible on all sides.
 center.z+=min(.231,.133*size.x);
 MODELVIEW_MATRIX=mat4(vec4(size.x,0.,0.,0.),vec4(0.,size.y,0.,0.),vec4(0.,0.,size.z,0.),vec4(center,1.));
}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 float fade=smoothstep(.211,1.46,depth)*(1.-smoothstep(34.,72.,depth));
 float drift=sin(TIME*3.317+offset.x);
 float warmth=1.+.067*drift+.054*cos(11.41*TIME+offset.y);
 float flare=max(0.,1.-r);
 float halo=pow(flare,5.)+bloom*pow(flare,2.);
 float v=halo*strength*warmth;
 vec3 color=hue.rgb;
 if (flames>.0){
  vec2 q=vec2(p.x*3.434,p.y*1.36+.221);
  float phase=TIME*1.33;
  float t=noise(q*vec2(3.272,2.482)+vec2(.197*phase,phase*2.6)+offset);
  t+=.433*noise(q*6.+vec2(.874,phase*5.873));
  float n=noise(p*9.+vec2(.241*phase,phase*3.328)+offset);
  float height=.296+.273*drift+.7*t;
  float heat=max(0.,.52+q.y);
  float x=abs(q.x+.239*(n-.5)+.1*drift);
  float ember=(1.-smoothstep(.73,.97,q.y))*smoothstep(-.62,.691,q.y*.86+.22*t+.197);
  float fire=max(.0,.58-x-.116*height+.39*(t-.5))*ember;
  fire*=smoothstep(.038,.281,heat+(t-.819)*.76);
  color=mix(color,vec3(1.,.858,.467),smoothstep(.098,.391,fire));
  v+=fire*flames*3.34;
 }
 ALBEDO=color;
 ALPHA=fade*v;
}
