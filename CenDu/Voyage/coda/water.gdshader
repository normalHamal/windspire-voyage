// Real-time receiving plane. At high grade, the city is drawn in a
// reflected view. The rough highlights and keel remain analytic.
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D weather: repeat_enable, filter_linear_mipmap;
uniform sampler2D harbour: source_color, repeat_disable, filter_linear;
uniform vec3 sun=vec3(-.32,.122,-1.);
uniform bool night=false;
uniform float phase=.0;
uniform float tide=.0;
uniform float landing=.0;
uniform float deck=.0;
uniform bool mirror=false;
uniform bool reverse_vertical=true;
uniform float port_lights=.0;
varying vec3 pos;
varying vec3 gradient;
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 float a=phase*6.2831853;
 vec4 angle=vec4(dot(p,vec2(.863,1.759))+2.*a,dot(p,vec2(-2.117,1.218))+3.*a,
                 dot(p,vec2(2.743,2.31))-4.*a,dot(p,vec2(.289,3.417))+5.*a);
 vec4 g=vec4(.024,.0167,.012,.0053);
 float scale=night?.86:1.;
 float y=(dot(g,sin(angle))+.0063*cos(dot(p,vec2(5.51,6.42))-4.*a))*scale;
 VERTEX.y=tide+y;
 vec4 wave=g*cos(angle)*scale;
 float dx=dot(wave,vec4(.863,-2.117,2.743,.289));
 float dz=dot(wave,vec4(1.759,1.218,2.31,3.417));
 gradient=vec3(-dx,1.,-dz);
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 V=normalize(CAMERA_POSITION_WORLD-pos);
 vec2 p=pos.xz;
 float range_to_eye=length(CAMERA_POSITION_WORLD-pos);
 float near_coast=1.-smoothstep(14.,96.,range_to_eye);
 float a=6.2831853*phase;
 vec2 tide_normal=texture(weather,vec2(dot(p,vec2(.036,.013)),dot(p,vec2(-.0017,.063)))+vec2(.0,phase)).ba-.502;
 vec4 fine=texture(weather,vec2(dot(p,vec2(.159,.081)),dot(p,vec2(-.095,.264)))-vec2(phase,phase));
 vec2 glisten=fine.ba-.502;
 float swell=fine.r*.76+fine.g*.24;
 vec3 n=gradient;
 n.xz+=.313*tide_normal+.237*near_coast*glisten;
 vec2 box=abs(vec2(p.x,p.y-32.))-vec2(3.623,3.604);
 float bank=length(max(box,vec2(.0)))+min(max(box.x,box.y),.0);
 float reach=smoothstep(-.01,.63,landing);
 bank+=.039*near_coast*(swell-.517);
 float push=abs(bank-.431*landing);
 float spray=night?.0:exp(-max(bank,.0)*3.99)*reach;
 float scatter=sin(21.5*push-3.*a+4.*swell);
 n.xz+=scatter*spray*vec2(.081,.096);
 n=normalize(n);
 float edge=clamp(dot(n,V),.0,1.);
 float nef=.07+.93*pow(1.-edge,3.4);
 vec3 ray=reflect(-V,n);
 float absolute=clamp(ray.y,0.,1.);
 vec3 tint=mix(vec3(.068,.269,.299),vec3(.283,.509,.514),edge);
 tint+=vec3(.045,.121,.135)*smoothstep(-.11,.05,pos.y);
 vec3 above=mix(vec3(.978,.714,.494),vec3(.493,.695,.78),smoothstep(.07,.771,absolute));
 float skyline=1.-smoothstep(194.,280.,range_to_eye);
 if(night){
  tint=vec3(.033,.087,.163)+vec3(.013,.035,.04)*swell;
  above=mix(vec3(.37,.446,.529),vec3(.054,.118,.236),smoothstep(.0,.7,absolute));
 }
 float weight=clamp(.267+.663*nef,.0,1.);
 vec3 result=mix(tint,above,weight);
 if(mirror){
  vec2 uv=SCREEN_UV;
  if(reverse_vertical)uv.y=1.-uv.y;
  uv+=n.xz*vec2(.033,.115)*(.856+.447*near_coast);
  vec3 city=texture(harbour,clamp(uv,vec2(.001),vec2(.999))).rgb;
  if(!OUTPUT_IS_SRGB)city=pow(max(city,vec3(.0)),vec3(.45454));
  float valid=smoothstep(.0,.082,min(uv.x,1.-uv.x))*smoothstep(-.013,.082,min(uv.y,1.-uv.y));
  float ratio=valid*.864*skyline;
  result=mix(result,mix(tint,city*(night?1.18:.972),min(.94,weight+.09)),ratio);
 }else{
  // The low setting has no secondary camera. A broken band of roof tones
  // cools the lower water while leaving an open channel towards the dawn.
  float reach_wall=clamp((pos.z+9.86)/max(.082,-ray.z),.0,143.);
  float x=pos.x+reach_wall*ray.x;
  float roof=8.91+2.37*sin(.413*x-.107)+1.28*cos(.941*x+.67);
  float channel=smoothstep(1.72,4.63,abs(x+7.81));
  float depth=abs(ray.y)*reach_wall;
  float row=(1.-smoothstep(roof-1.204,roof+2.86,depth))*channel;
  row*=smoothstep(.05,.36,-ray.z)*(1.-smoothstep(47.,76.,abs(x)));
  float tone=.574+.156*sin(.713*x+.414)+.175*swell;
  vec3 shade=night?vec3(.069,.116,.179):vec3(.331,.364,.374);
  result=mix(result,shade*(.541+tone),.71*row);
  // The stone and plank edges cast a broken strip of occlusion.
  float wash=1.-smoothstep(-2.48,9.12,pos.z+1.09*sin(.54*pos.x)+2.81*(swell-.5));
  wash*=smoothstep(.964,5.08,abs(pos.x+7.81));
  result=mix(result,shade*(.39+.354*swell),wash*.87);
  if(!night) {
   // A bounded pier at the same height as the timber and wet stone.
   // This grade traces its silhouette only, in the reflected direction.
   float near_pier=1.-smoothstep(4.,12.,range_to_eye);
   result=mix(result,result*vec3(.714,.884,.902)+tint*.089,near_pier);
   vec2 anchor=p-vec2(.0,32.);
   vec2 gap=(abs(anchor)-vec2(3.665,3.665));
   vec2 beam=ray.xz;
   vec2 side=sign(anchor)*beam;
   vec2 t=gap/max(-side,vec2(.002));
   float hit=max(.0,max(t.x,t.y));
   vec2 bounds=abs(anchor+hit*beam);
   float extent=max(bounds.x,bounds.y);
   float h=hit*max(ray.y,.0)+pos.y-deck;
   float keel=(1.-smoothstep(3.636,3.827,extent))
              *smoothstep(-.236,-.011,h)*(1.-smoothstep(.665,.862,h));
   vec3 pier=mix(vec3(.047,.133,.151),vec3(.28,.187,.14),smoothstep(.173,.62,h));
   result=mix(result,pier*(.732+.493*swell),.81*keel);
   result*=.584+.416*smoothstep(-.38,.136,bank+pos.y);
  }
 }
 vec3 light=normalize(sun);
 float shine=clamp(dot(ray,light),0.,1.);
 vec3 glitter=night?vec3(.529,.627,.801):vec3(1.,.66,.358);
 float turn=pow(max(.0,dot(normalize(ray.xz),normalize(light.xz))),120.);
 float bloom=.156*turn*(1.-smoothstep(.074,.453,absolute))+.197*pow(shine,31.)+.524*pow(shine,221.)+1.14*pow(shine,1348.);
 float plume=.648+.352*smoothstep(.26,.72,swell);
 result+=glitter*bloom*(night?.91:.747)*plume;
 if(night) {
  float band=dot(p,vec2(.684,.033))+tide_normal.y;
  float light_chains=pow(clamp(.5+.5*sin(band),0.,1.),15.);
  result+=vec3(.517,.219,.064)*light_chains*smoothstep(.584,.832,swell)*port_lights;
 }else{
  float cap=smoothstep(.583,.812,swell-.161*scatter);
  float lip=exp(-abs(bank-.017)*13.76)*reach;
  float bubbles=clamp(cap*spray+lip*(.142+.629*swell),.0,.773);
  result*=1.-.34*exp(-max(bank,.0)*.49);
  result=mix(result,vec3(.859,.925,.866),bubbles);
 }
 vec3 distance_light=night?vec3(.233,.286,.391):vec3(.94,.711,.55);
 result=mix(result,distance_light,smoothstep(31.,189.,range_to_eye)*.831);
 ALBEDO=OUTPUT_IS_SRGB?result:pow(max(vec3(.0),result),vec3(2.2));
}

