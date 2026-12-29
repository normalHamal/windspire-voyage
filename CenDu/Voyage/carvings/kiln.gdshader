shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Fired clay, riveted iron and the chill on the discharge collar. One
// opaque surface per triplet. The stack and the vapour have separate LOD.
uniform sampler2D scale_iron:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite_relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 point;
varying vec3 face_dir;
varying flat float stock;
varying vec3 age;
varying flat float near_by;
varying flat float offset;
vec3 lightspace(vec3 dye){
 return OUTPUT_IS_SRGB?dye:pow(max(vec3(.0),dye),vec3(2.2));
}
void vertex(){
 point=VERTEX;
 face_dir=NORMAL;
 stock=round(COLOR.r*15.);
 age=COLOR.gba;
 if(COLOR.b>.947){
  stock+=16.;
  age.g=.14;
 }
 near_by=1.-smoothstep(16.,33.,length(MODELVIEW_MATRIX[3].xyz));
 offset=fract(dot(MODEL_MATRIX[3].xz,vec2(.271,.357)));
}
void fragment(){
 vec3 n=normalize(face_dir);
 vec3 t=abs(n);
 vec3 u=vec3(1.,.0,.0);
 vec3 v=vec3(.0,-1.,.0);
 if(t.x>max(t.y,t.z))u=vec3(.0,.0,1.);
 else if(t.y>t.z)v=vec3(.0,.0,1.);
 vec2 surface=vec2(dot(u,point),dot(v,point));
 vec2 uv=surface*.764+vec2(.331,.68)*offset;
 float noise=.274;
 vec2 slope=vec2(.0);
 vec3 arm=vec3(.98,.626,.013);
 if(near_by>.001){
  vec3 oxide=texture(scale_iron,uv).rgb;
  noise=mix(.274,dot(oxide,vec3(.273,.531,.196))*(OUTPUT_IS_SRGB?1.:3.02),near_by);
  slope=texture(scale_relief,uv).rg*2.-1.;
  arm=texture(scale_arm,uv).rgb;
 }
 float fleck=clamp(.723+.981*noise,.672,1.227);
 float stain=smoothstep(.494,.816,.671*arm.g+.347*noise+.23*age.b-.233*age.g);
 float edge=smoothstep(.195,.797,age.g)*(.674+.31*noise);
 float depth=.287;
 float rough=.462;
 float metal=.744;
 float shine=.377;
 float upper=1.-smoothstep(.0,.44,abs(point.y-6.735));
 float travel=smoothstep(.036,.741,point.y);
 vec3 hot=vec3(.0);
 vec3 dye=vec3(.206,.202,.209);
 if(stock==9.||stock==10.){
  // Curved clinker courses have individual bevels. Stretch the runoff
  // along their height, keeping the rough fracture in the normal map.
  float sand=.213;
  float streak=.144;
  if(near_by>.001){
   vec2 q=surface*.576+vec2(.394,.219);
   float gain=OUTPUT_IS_SRGB?1.:4.467;
   sand=mix(.213,texture(granite,q).g*gain,near_by);
   slope=mix(slope,texture(granite_relief,q).rg*2.-1.,.661);
   streak=mix(.144,texture(scale_iron,q*vec2(2.084,.319)+vec2(.06,.87)).g*gain,near_by);
  }
  float scale=clamp(.627+1.535*sand,.627,1.194);
  vec3 ash=mix(vec3(.249,.214,.193),vec3(.458,.352,.271),.318+.641*age.b);
  vec3 clay=mix(vec3(.371,.153,.097),vec3(.823,.443,.236),.246+.617*age.b);
  dye=stock==9.?ash:clay;
  dye=mix(dye,vec3(.251,.242,.232),stain*.471);
  dye=mix(dye,vec3(.677,.671,.639),edge*.117);
  float soot=.168+.348*upper+.17*(1.-travel)+.316*max(-n.y,.0);
  dye*=scale*(1.-.761*soot*smoothstep(.187,.374,streak));
  depth=.656;rough=.761;metal=.0;shine=.194;
 }else if(stock==12.){
  // Short, non-periodic tongues of embers are confined behind the grate.
  float a=point.x+.817*point.z;
  float y=point.y;
  float now=TIME*1.834+offset*5.;
  float pattern=.5+.3*sin(now+a*18.44-y*6.17)+.168*sin(now*1.638-a*11.45-y*8.29);
  float power=pattern*.417+.121;
  if(y<1.05){
   float updraft=1.-smoothstep(.198,.917,y);
   power=clamp(power+updraft*.654-.217*y,.069,1.);
  }
  dye=vec3(.326,.118,.052);
  hot=lightspace(mix(vec3(.371,.038,.007),vec3(1.32,.364,.026),smoothstep(.02,.563,power)));
  hot+=lightspace(vec3(.301,.596,.241))*smoothstep(.527,.963,power);
  metal=.041;rough=.58;shine=.157;depth=.059;
 }else if(stock==19.){
  dye=mix(vec3(.586,.617,.651),vec3(.974,.968,.898),.677*max(.0,n.y)+.164);
  depth=.192;metal=.0;rough=.71;shine=.271;
 }else if(stock==22.){
  float rim=pow(clamp(1.-abs(dot(NORMAL,VIEW)),.0,1.),1.6);
  dye=mix(vec3(.49,.631,.69),vec3(.816,.963,.994),rim);
  metal=.073;rough=.217;shine=.768;depth=.129;
 }else if(stock==8.){
  dye=vec3(.837,.742,.521);rough=.233;metal=.073;depth=.056;
 }else if(stock==11.){
  dye=vec3(.742,.095,.043);rough=.287;metal=.339;depth=.136;
 }else if(stock==4.){
  dye=vec3(.052,.268,.253);rough=.293;metal=.398;depth=.197;
 }else if(stock==5.){
  dye=vec3(.067,.047,.044);rough=.839;metal=.086;depth=.348;
 }else if(stock==2.||stock==3.){
  bool polished=stock==3.;
  dye=polished?vec3(.832,.574,.253):vec3(.648,.328,.119);
  vec3 ox=polished?vec3(.431,.236,.114):vec3(.117,.273,.233);
  dye=mix(dye,ox,stain*(polished?.278:.691));
  dye+=edge*vec3(.104,.092,.064);
  rough=polished?.313:.439;metal=.846;depth=.138;
 }else{
  dye=stock==1.?vec3(.446,.417,.351):vec3(.171,.183,.199);
  dye=mix(dye,vec3(.308,.142,.058),.407*stain);
  dye+=edge*.091;
 }
 // The iron close to the grate picks up a warm bounce, too dim to read
 // as another flame when the sun is up. No additional point lights.
 if(stock<11.){
  float height=1.-smoothstep(.163,.758,abs(.456-point.y));
  float warm=height*(1.-smoothstep(.58,.921,abs(point.x)))*smoothstep(.731,.959,abs(point.z));
  hot+=lightspace(vec3(.281,.072,.015))*warm*(.803+.145*sin(TIME*3.586+point.x*16.347));
 }
 float ao=age.r;
 ALBEDO=lightspace(dye)*(ao*fleck*(.938+.127*age.b));
 ROUGHNESS=clamp(rough+.154*stain-.102*edge,.11,.943);
 METALLIC=metal*(1.-.314*stain);
 SPECULAR=shine;
 AO=clamp(arm.r*ao,.297,1.);
 EMISSION=hot;
 vec3 axis=u*slope.x-v*slope.y;
 vec3 worn=normalize(n+(axis-n*dot(axis,n))*depth*near_by);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*worn);
}
