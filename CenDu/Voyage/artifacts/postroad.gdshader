shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// One opaque surface per signpost. Long bands of tarnish, salt, airborne
// stone dust and the bronze water gauges stay in local coordinates.
uniform float clock=0.0;
// Gallery override. In the world derive the palette from each instance.
uniform int district=-1;
uniform sampler2D wood_diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite_relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 pos;
varying vec3 normal;
varying vec3 moved;
varying vec3 wear;
varying vec2 thread;
varying flat float material;
varying flat float panel;
varying flat float farfade;
varying flat float region;
varying flat float phase;
float station(vec2 p){
 if(district>=0)return float(district);
 if(p.y>12.)return 0.;
 if(p.y>-11.5){
  if(p.x< -18.)return 2.;
  if(p.x>18.)return 3.;
  return 1.;
 }
 if(p.y>-27.8||p.x>18.)return 4.;
 if(p.y>-53.)return 5.;
 return 6.;
}
vec3 enamel(float d){
 if(d<.5)return vec3(.113,.412,.37);
 if(d<1.5)return vec3(.667,.19,.084);
 if(d<2.5)return vec3(.327,.505,.233);
 if(d<3.5)return vec3(.373,.591,.69);
 if(d<4.5)return vec3(.679,.292,.063);
 if(d<5.5)return vec3(.166,.299,.499);
 return vec3(.388,.226,.436);
}
vec3 bolt(float d){
 if(d<.5)return vec3(.671,.124,.083);
 if(d<1.5)return vec3(.641,.217,.095);
 if(d<2.5)return vec3(.086,.383,.335);
 if(d<3.5)return vec3(.159,.314,.429);
 if(d<4.5)return vec3(.512,.097,.113);
 if(d<5.5)return vec3(.093,.236,.468);
 return vec3(.346,.139,.339);
}
vec3 in_scene(vec3 col){
 if(OUTPUT_IS_SRGB)return col;
 return pow(max(col,vec3(0.)),vec3(2.2));
}
void vertex(){
 pos=VERTEX;
 normal=NORMAL;
 material=round(COLOR.r*15.);
 wear=COLOR.gba;
 if(COLOR.b>.947){
  material+=16.;
  vec3 a=abs(NORMAL);
  wear.y=.134+1.486*(1.061-max(a.x,max(a.y,a.z)));
 }
 vec2 site=MODEL_MATRIX[3].xz;
 region=station(site);
 phase=dot(site,vec2(.237,.38));
 farfade=1.-smoothstep(15.,29.,length(MODELVIEW_MATRIX[3].xyz));
 panel=UV.x>12.5?floor(UV.x):.0;
 thread=clamp((fract(UV)-vec2(.12))/.76,vec2(.0),vec2(1.));
 if(panel>12.5&&panel<15.5){
  float t=clock*1.364+phase;
  float gust=.592+.31*sin(t*.45)+.081*cos(t*1.181+.525);
  if(panel<14.5){
   float u=thread.x;
   float v=thread.y;
   float loose=smoothstep(.714,1.,v);
   float flap=sin(t*2.111-u*2.576-v*5.222)+.361*cos(t*3.44+v*6.51+u*1.131);
   float wrinkle=sin(t*3.31-v*6.934+u*7.76);
   float twist=loose*gust*sin(t*3.713-u*6.632);
   float drift=sin(t*.752-v*1.35);
   float rise=v*gust*(.099*flap+.036*wrinkle)*(.611+.389*u)+.016*twist;
   VERTEX.x+=v*v*.047*drift*gust*(.464+.536*u)+.013*twist*(.59+.41*u);
   VERTEX.y+=v*(.236*abs(rise)+.015*gust*flap);
   VERTEX.z+=rise;
  }else{
   vec2 arm=vec2(UV.y,(fract(UV.x)-.5)/.442);
   float a=gust*(.192*sin(t*2.081+.144)+.065*sin(t*3.561+.591));
   mat2 rot=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
   VERTEX.yz+=rot*arm-arm;
   normal.yz=rot*normal.yz;
  }
 }
 moved=VERTEX;
}
float band(float x,float center,float halfwidth){
 float pixel=clamp(fwidth(x)*.551,.0004,.49);
 return (1.-smoothstep(halfwidth-pixel,halfwidth+pixel,abs(x-center)))*min(1.,halfwidth*1.454/pixel);
}
void fragment(){
 vec3 n=normalize(normal);
 vec3 area=cross(dFdx(moved),dFdy(moved));
 bool cloth=panel>12.5&&panel<14.5;
 if(cloth&&dot(area,area)>1.e-15){
  vec3 face=normalize(area);
  if(dot(face,n)<0.)face=-face;
  n=normalize(mix(n,face,.296));
 }
 vec3 axis=abs(n);
 vec3 x=vec3(1.,0.,0.);
 vec3 y=vec3(0.,-1.,0.);
 if(axis.x>axis.y&&axis.x>axis.z)x=vec3(0.,0.,1.);
 else if(axis.y>axis.z)y=vec3(0.,0.,1.);
 vec2 cut=vec2(dot(pos,x),dot(pos,y));
 float kind=material;
 vec2 st=cut*.842+vec2(.219,.714)+vec2(.571,.393)*fract(phase);
 float edge=clamp(wear.g,.0,1.);
 float grain=.321;
 vec3 arm=vec3(.957,.623,.05);
 vec2 slope=vec2(.0);
 if(farfade>.001){
  if(kind==6.){
   vec2 sample_uv=(pos.y<3.721?cut.yx:cut)*vec2(.418,.981);
   grain=dot(texture(wood_diff,sample_uv).rgb,vec3(.263,.533,.204));
   slope=texture(wood_nor_gl,sample_uv).rg*2.-1.;
   arm=texture(wood_arm,sample_uv).rgb;
  }else{
   grain=dot(texture(salt_diff,st).rgb,vec3(.263,.533,.204));
   slope=texture(salt_nor_gl,st).rg*2.-1.;
   arm=texture(salt_arm,st).rgb;
  }
  grain=mix(.321,grain*(OUTPUT_IS_SRGB?1.:2.34),farfade);
 }
 float speckle=clamp(.718+grain*.786,.69,1.244);
 float polish=smoothstep(.287,.856,edge)*(.574+.513*grain);
 float patina=smoothstep(.484,.834,.67*arm.g+.38*grain+.219*wear.b-.264*edge);
 float spec=.384;
 float rough=.371;
 float metal=.876;
 float ao=wear.r;
 float grain_scale=.913+wear.b*.157;
 vec3 color=vec3(.172,.146,.131);
 vec3 light=vec3(0.);
 float depth=.144;
 if(cloth){
  vec3 ground=bolt(region);
  vec3 gold=vec3(.869,.634,.306);
  vec3 silk=vec3(.958,.874,.642);
  vec3 white=vec3(.956,.887,.747);
  bool gilt=kind==16.;
  color=kind>22.?ground:(gilt?gold:(kind==18.?white:silk));
  float u=thread.x;
  float v=thread.y;
  float border=abs(u-.5);
  float end=smoothstep(.701,.783,v);
  float step0=fract(v*33.);
  float thread0=band(step0,.513,.231);
  float lip=band(border,.438,.013)+band(border,.471,.0046);
  float splits=end*(band(abs(border-.327),.033,.007)+band(v,.973,.011));
  float crown=band(v,.058,.008)+band(v,.076,.0021);
  float line=band(v,.859,.004)*(1.-smoothstep(.271,.306,border));
  float inset=band(abs(fract(u*7.)-.5)+abs(v-.11)*16.14,.203,.048);
  float diamond=band(border+abs(v-.616)*2.31,.131,.01);
  float inner=band(border+abs(v-.616)*2.31,.166,.0029);
  float rays=band(v-border*.338,.418,.0032)+band(v+border*.419,.245,.0032);
  rays*=smoothstep(.191,.26,border)*(1.-smoothstep(.347,.398,border));
  float lower=band(abs(fract(u*8.+.5)-.5)+abs(v-.898)*15.56,.274,.047);
  float tracery=clamp(lip+.881*splits+.922*crown+.716*inset+.441*rays+diamond+inner+.382*lower+line,.0,1.);
  color=mix(color,gold,tracery*(.881+.119*thread0));
  float hem=band(border,.495,.008)+band(v,.993,.009);
  float seam=band(border,.419,.004)*thread0+band(border,.486,.0021)*thread0;
  color=mix(color,white,.813*seam)*(1.-.33*hem);
  float sun=sin(u*16.713+v*2.119);
  float wash=.893+.107*sun+.129*grain;
  vec2 fiber=vec2(u*689.1,v*1141.6);
  fiber=sin(fiber)*(vec2(1.)-smoothstep(vec2(.702),vec2(2.766),fwidth(fiber)));
  slope=.496*slope+.37*fiber;
  color*=wash*(.918+.094*grain+.034*(fiber.x+fiber.y));
  color=mix(color,vec3(.528,.382,.319),smoothstep(.641,.996,v)*.216*(1.-grain));
  light=in_scene(color)*.038;
  rough=.777-.121*tracery;spec=.237;metal=.0;depth=.364;
 }else if(kind==9.||kind==19.||kind==8.){
  vec2 slab=cut*.354+vec2(.279,.884)*fract(.76+phase);
  float veins=.117;
  if(farfade>.001){
   vec3 weather=texture(granite,slab).rgb;
   veins=dot(weather,vec3(.273,.536,.191))*(OUTPUT_IS_SRGB?1.:4.7);
   vec2 stone=texture(granite_relief,slab).rg*2.-1.;
   slope=mix(slope,stone,.479*farfade);
  }
  float bright=clamp(.693+2.36*veins+.036*wear.g,.663,1.24);
  vec3 sand=vec3(.631,.584,.492);
  if(region==2.)sand=vec3(.586,.616,.529);
  if(region==3.)sand=vec3(.602,.629,.676);
  if(region==5.)sand=vec3(.511,.552,.613);
  if(region==6.)sand=vec3(.588,.568,.623);
  color=kind==9.?sand*.627:(kind==8.?sand*1.043:sand);
  float soil=1.-smoothstep(.08,.818,pos.y);
  float wet=region==2.?.087:.0;
  float run=.0;
  if(farfade>.001){
   vec2 seam=cut*vec2(1.082,.22)+vec2(.259,.348)*phase;
   run=texture(salt_diff,seam).g*(OUTPUT_IS_SRGB?1.:2.173);
  }
  float upper=smoothstep(4.587,5.193,pos.y);
  float streak=smoothstep(.241,.461,run)*farfade;
  float apron=1.-smoothstep(.0,.581,abs(pos.y-1.624));
  float patina_age=.111*upper+.151*soil+.019*apron+.208*max(n.y,.0)+wet+.166*(1.-wear.r);
  float growth=smoothstep(.371,.681,grain*.773+patina_age+.105*streak);
  vec3 moss=mix(vec3(.136,.191,.099),vec3(.369,.411,.189),grain);
  if(region==3.||region==5.)moss=mix(moss,vec3(.571,.686,.68),.714);
  if(region==6.)moss=mix(moss,vec3(.344,.251,.176),.698);
  color=mix(color,moss,growth*.876);
  color*=1.-streak*.162;
  color*=bright*(.776+.247*wear.r)*(1.-soil*.197);
  color+=polish*vec3(.066,.052,.043);
  metal=.0;spec=.226;rough=.831;depth=.671;
 }else if(kind==2.||kind==3.){
  bool gilt=kind==3.;
  color=gilt?vec3(.924,.683,.347):vec3(.623,.373,.158);
  vec3 oxide=gilt?vec3(.429,.277,.127):vec3(.132,.292,.244);
  color=mix(color,oxide,(gilt?.299:.617)*patina);
  color+=polish*vec3(.116,.086,.057);
  rough=gilt?.278:.361;metal=gilt?.881:.766;depth=.156;
 }else if(kind==4.){
  color=enamel(region)*(.987-.269*wear.b);
  rough=.297;metal=.237;
 }else if(kind==5.){
  color=vec3(.082,.068,.054);rough=.517;metal=.38;
 }else if(kind==6.){
  color=mix(vec3(.18,.077,.041),vec3(.516,.267,.094),.71*grain+.21*wear.b);
  color+=polish*vec3(.084,.062,.037);
  rough=.628;metal=.0;depth=.421;
 }else if(kind==7.||kind==16.||kind==10.){
  color=kind==10.?vec3(.197,.092,.046):(kind==16.?vec3(.803,.687,.491):bolt(region));
  rough=.739;metal=.0;depth=.273;
 }else if(kind==13.){
  color=enamel(region)*1.522+vec3(.18,.181,.176);
  light=in_scene(color)*.381;
  rough=.159;metal=.446;spec=.714;
 }else if(kind==21.){
  color=mix(vec3(.077,.171,.053),vec3(.429,.548,.196),wear.b);
  if(panel>15.5){
   float t=abs(thread.x-.5);
   float midrib=band(t,.0,.021);
   float veins=band(thread.y+t*.281,.401,.016)+band(thread.y+t*.367,.683,.017);
   float shine=.187*midrib+.134*veins;
   color=mix(color,vec3(.644,.688,.239),shine);
   color*=.832+.174*thread.y+.081*grain;
   light=in_scene(color)*.069;
  }
  if(region==3.||region==5.)color=mix(color,vec3(.49,.613,.597),.632);
  if(region==6.)color=mix(color,vec3(.614,.312,.112),.543);
  metal=.0;spec=.221;rough=.769;
 }
 ALBEDO=in_scene(color)*(ao*grain_scale*speckle);
 ROUGHNESS=clamp(rough+.17*farfade*(arm.g-.531)-.044*polish,.148,.967);
 METALLIC=metal;
 SPECULAR=spec;
 AO=clamp(ao*arm.r,.293,1.);
 EMISSION=light;
 vec3 relief=x*slope.x-y*slope.y;
 vec3 perturbed=normalize(n+(relief-n*dot(relief,n))*depth*farfade);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}
