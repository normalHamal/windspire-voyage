shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Single opaque draw for timber, metalwork, handmade paper and sewn cloth.
// The caller supplies absolute game time and pauses all cloth with the world.
uniform float clock=0.;
uniform sampler2D wood_diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_arm:filter_linear_mipmap,repeat_enable;
varying vec3 position;
varying vec3 normal;
varying vec3 moved;
varying vec2 chart;
varying vec3 ageing;
varying flat float kind;
varying flat float part;
varying flat float bays;
varying flat float detail;
vec3 project_color(vec3 col){
 if(OUTPUT_IS_SRGB)return col;
 return pow(max(vec3(.0),col),vec3(2.2));
}
void vertex(){
 position=VERTEX;
 normal=NORMAL;
 kind=round(15.*COLOR.r);
 ageing=COLOR.gba;
 if(COLOR.b>.947){
  kind+=16.;
  vec3 facing=abs(normal);
  ageing.g=.131+1.442*(1.061-max(facing.x,max(facing.y,facing.z)));
 }
 detail=1.-smoothstep(13.,24.,length(MODELVIEW_MATRIX[3].xyz));
 part=UV.x>4.98?floor(UV.x):0.;
 chart=clamp((fract(UV)-vec2(.12))/.76,vec2(0.),vec2(1.));
 bays=UV.y>1.?7.:9.;
 if(part>4.5){
  float offset=dot(MODEL_MATRIX[3].xz,vec2(.237,.38));
  float t=clock*1.364+offset;
  float gust=.711+.22*sin(t*.526)+.063*cos(t*1.01+.431);
  float drift=gust*(sin(t+.591)+.366*cos(t*1.631));
  float u=chart.x;
  float v=chart.y;
  if(part<5.5){
   // The three crossbars and outer braces remain still.
   float c=v>.27273?(v-.27273)/.72727:v/.27273;
   float free_panel=sin(3.1415926*c)*smoothstep(.061,.221,min(u,1.-u));
   float ripple=sin(t*2.066+u*13.11+v*7.221);
   VERTEX.y+=free_panel*(.026*drift+.011*gust*ripple);
   VERTEX.x-=free_panel*.006*drift;
  }else if(part<8.5){
   float folds=sin(t*2.417+u*12.571+part*.741+v*1.91);
   float lift=v*v*(.046*drift+.026*gust*folds);
   VERTEX.y+=abs(lift)*.137;
   if(part>7.5){
    VERTEX.x+=lift*sign(position.x)*.472;
   }else{
    VERTEX.x+=.0105*drift*v;
    VERTEX.z+=lift*(part<6.5?.561:.452);
   }
  }else{
   // Every attachment knows its offset to its own hinge, so a long
   // lantern does not stretch and the letterforms never slide off the board.
   vec2 arm=vec2(UV.y,(fract(UV.x)-.5)/.442);
   float angle=(.706*sin(t+.391*part)+.266*sin(t*1.651+part))*gust;
   angle*=part<9.5?.053:(part<10.5?.123:(part<11.5?.216:.064));
   float c=cos(angle);
   float s=sin(angle);
   mat2 rot=mat2(vec2(c,s),vec2(-s,c));
   VERTEX.yz+=rot*arm-arm;
   normal.yz=rot*normal.yz;
  }
 }
 moved=VERTEX;
}
float seam(float cycle,float radius){
 float d=abs(fract(cycle+.5)-.5);
 float px=clamp(fwidth(cycle)*.537,.0007,.491);
 return (1.-smoothstep(radius-px,radius+px,d))*min(1.,radius*1.57/px);
}
float band(float x,float center,float radius){
 float px=clamp(fwidth(x)*.521,.0006,.487);
 return (1.-smoothstep(radius-px,radius+px,abs(x-center)))*min(1.,radius*1.62/px);
}
void fragment(){
 vec3 n=normalize(normal);
 vec3 area=cross(dFdx(moved),dFdy(moved));
 if(part>4.5 && part<8.5 && dot(area,area)>1.e-13){
  area=normalize(area);
  if(dot(area,n)<0.)area=-area;
  n=normalize(mix(n,area,.12));
 }
 vec3 axis=abs(n);
 vec3 x=vec3(1.,0.,0.);
 vec3 y=vec3(0.,-1.,0.);
 if(axis.x>axis.y && axis.x>axis.z)x=vec3(.0,.0,1.);
 else if(axis.y>axis.z)y=vec3(.0,.0,1.);
 vec2 st=vec2(dot(x,position),dot(y,position));
 vec2 cut=st+vec2(.514,.33);
 vec3 arm=vec3(.957,.62,.0);
 float noise=.519;
 vec2 slope=vec2(.0);
 float depth=.112;
 float age=ageing.b;
 float ao=ageing.r;
 float edge=clamp(ageing.g,.0,1.);
 float rough=.38;
 float metal=.827;
 float spec=.41;
 vec3 color=vec3(.119,.131,.167);
 vec3 light=vec3(0.);
 bool cloth=part>4.5 && part<8.5;
 if(detail>.001){
  if(kind==6.){
   vec2 grain=cut;
   if(abs(position.x)>1.421 && position.z<-.21)grain=grain.yx;
   grain=grain*vec2(.473,.772)+.04*sin(grain.y*.8);
   vec3 wood=texture(wood_diff,grain).rgb;
   slope=texture(wood_nor_gl,grain).rg*2.-1.;
   arm=texture(wood_arm,grain).rgb;
   noise=dot(wood,vec3(.287,.487,.226))*(OUTPUT_IS_SRGB?1.:2.1);
  }else{
   vec2 grain=cut*.81;
   vec3 dye=texture(salt_diff,grain).rgb;
   slope=texture(salt_nor_gl,grain).rg*2.-1.;
   arm=texture(salt_arm,grain).rgb;
   noise=dot(dye,vec3(.331,.473,.196))*(OUTPUT_IS_SRGB?1.:1.944);
  }
  noise=mix(.53,noise,detail);
 }
 float dapple=clamp(.741+.512*noise,.741,1.143);
 float oxide=smoothstep(.489,.816,.52*arm.g+.411*noise+.255*age-.214*edge);
 float rubbed=smoothstep(.216,.88,edge)*(.491+.51*noise);
 if(cloth){
  color=kind>22.?vec3(.561,.104,.099):(kind>16.5?vec3(.064,.379,.376):vec3(.871,.796,.641));
  float u=chart.x;
  float v=chart.y;
  float panel=u*(part>7.5?3.:bays);
  float fold=seam(panel,.039);
  float braid=seam(panel+.062,.012)+seam(panel-.062,.012);
  vec3 hem=vec3(.792,.546,.268);
  color*=1.-fold*.23;
  if(part<5.5){
   // Piping, top stitching and a line of small warp diamonds.
   float sliver=band(abs(u-.5),.464,.009);
   float border=band(v,.043,.009)+band(v,.959,.009);
   float marks=band(abs(fract(panel*3.)-.5)+abs((v-.085)*9.1),.312,.072);
   color=mix(color,hem,clamp(.463*braid+.873*sliver+.817*border+.401*marks,0.,1.));
   float stitch=seam(v*188.,.246)*seam(panel,.011);
   color=mix(color,vec3(.951,.766,.462),stitch*.832);
  }else{
   float center=abs(fract(panel)-.5);
   float diamond=band(center+abs(v-.464)*.651,.181,.025);
   float pearl=1.-smoothstep(.06,.084,center+abs(v-.464)*.942);
   float ray=band(v-center*.382,.323,.016)*(1.-smoothstep(.277,.339,center));
   float rim=band(v,.828,.044)+band(v,.932,.014);
   float cuts=clamp(.896*rim+.742*diamond+.636*pearl+ray+.367*braid,.0,1.);
   color=mix(color,kind==16.?vec3(.554,.232,.089):hem,cuts);
   color*=.971-.178*pow(1.-v,4.);
  }
  // Warp and weft are visible only where the pixel footprint resolves them.
  vec2 weave=vec2(panel*110.78,v*(part<5.5?627.61:103.));
  vec2 fibre=sin(weave)*(vec2(1.)-smoothstep(vec2(.791),vec2(2.864),fwidth(weave)));
  dapple*=1.+.046*(fibre.x+fibre.y);
  slope=slope*.462+fibre*.337;
  depth=.339;rough=.833;metal=.0;spec=.224;
  light=project_color(color)*.022;
 }else if(kind==1.){
  color=vec3(.637,.702,.753);
  metal=.95;rough=.216;
 }else if(kind==2.||kind==3.){
  bool gold=kind>2.5;
  color=gold?vec3(.922,.688,.324):vec3(.582,.356,.145);
  vec3 worn=gold?vec3(.481,.307,.178):vec3(.119,.286,.221);
  color=mix(color,worn,oxide*(gold?.267:.512))+rubbed*vec3(.143,.113,.091);
  rough=gold?.233:.36;metal=.884;depth=.138;
 }else if(kind==4.){
  color=mix(vec3(.079,.39,.324),vec3(.044,.151,.197),age*.611);
  metal=.324;rough=.288;
 }else if(kind==5.){
  color=vec3(.104,.086,.073);rough=.462;metal=.381;
 }else if(kind==6.){
  color=mix(vec3(.163,.076,.039),vec3(.581,.326,.161),clamp(noise*.75+age*.19,.0,1.));
  color+=rubbed*vec3(.123,.082,.067);
  rough=.562;metal=.0;depth=.369;
 }else if(kind==7.||kind==11.){
  color=kind==7.?vec3(.571,.083,.061):vec3(.796,.141,.082);
  metal=.061;rough=.293;
 }else if(kind==8.||kind==18.||kind==16.){
  color=kind==8.?vec3(.802,.718,.539):vec3(.91,.813,.607);
  metal=.0;rough=.738;depth=.166;
  if(kind==8.&&part==9.){
   color=vec3(.936,.726,.361);
   light=project_color(color)*.08;
  }
 }else if(kind==10.){
  color=vec3(.36,.069,.041);metal=.0;rough=.644;
 }else if(kind==13.){
  color=vec3(.186,.698,.641);
  light=project_color(color)*.28;
  metal=.261;rough=.148;
 }else if(kind==15.){
  float shine=1.-smoothstep(.0,.921,abs(position.y-1.9));
  float wrap=seam(position.y*16.91,.062);
  vec3 warm=mix(vec3(.883,.271,.113),vec3(1.,.843,.461),shine);
  color=warm*.461;
  metal=.0;rough=.412;
  light=project_color(warm)*(.871-.132*wrap+.04*sin(clock*3.62+position.x*1.876));
 }else if(kind==20.){
  color=vec3(.087,.415,.451);rough=.111;metal=.147;spec=.632;
 }else if(kind==21.){
  color=mix(vec3(.196,.314,.113),vec3(.476,.634,.214),age);
  metal=.0;rough=.717;depth=.289;
 }else if(kind==22.){
  color=vec3(.817,.874,.827);metal=.0;rough=.199;spec=.528;
 }else if(kind==24.){
  color=vec3(.422,.111,.297);metal=.104;rough=.227;
 }
 ALBEDO=project_color(color)*ao*dapple*(.916+.146*age);
 ROUGHNESS=clamp(rough+.156*detail*(arm.g-.553)-.052*rubbed,.135,.932);
 AO=clamp(ao*arm.r,.267,1.);
 METALLIC=metal;
 SPECULAR=spec;
 EMISSION=light;
 vec3 offset=x*slope.x-y*slope.y;
 vec3 perturbed=normalize(n+(offset-n*dot(n,offset))*depth*detail);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}
