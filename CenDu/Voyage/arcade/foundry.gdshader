shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Weathered oak beams and slate from the same local quarry as the stair.
uniform sampler2D wood_diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite_relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 point;
varying vec3 axis;
varying vec3 traits;
varying flat float item;
varying flat float detail;
varying flat float turn;
varying flat float interior;
vec3 pigment(vec3 s){
 return OUTPUT_IS_SRGB?s:pow(max(s,vec3(.0)),vec3(2.2));
}
void vertex(){
 point=VERTEX;
 axis=NORMAL;
 item=round(COLOR.r*15.);
 traits=COLOR.gba;
 if(COLOR.b>.947){
  item+=16.;
  traits.g=.14;
 }
 detail=1.-smoothstep(14.,29.,length(MODELVIEW_MATRIX[3].xyz));
 turn=fract(dot(MODEL_MATRIX[3].xz,vec2(.197,.433)));
 interior=step(MODEL_MATRIX[3].z,-27.3);
}
void fragment(){
 vec3 n=normalize(axis);
 vec3 g=abs(n);
 vec3 u=vec3(1.,.0,.0);
 vec3 v=vec3(.0,-1.,.0);
 if(g.x>max(g.y,g.z))u=vec3(.0,.0,1.);
 else if(g.y>g.z)v=vec3(.0,.0,1.);
 bool timber=item==6.||item==7.||item==10.;
 bool stone=item==8.||item==9.||item==19.;
 vec2 flat_uv=vec2(dot(u,point),dot(v,point));
 vec2 seed=vec2(turn*.617,.249+turn*.311);
 vec2 uv=flat_uv*.826+seed;
 if(timber){
  if(item==6.)uv=flat_uv.yx*vec2(.258,.81)+seed;
  if(item==7.)uv=flat_uv*vec2(.228,.869)+seed;
  if(item==10.){
   float flank=sign(point.x);
   float tilt=point.y>.0?.844:-.892;
   uv=vec2(flank*point.x-point.y*tilt,flank*point.x*tilt+point.y)*vec2(.284,.659);
  }
 }
 float noise=.281;
 float grit=.221;
 vec2 slope=vec2(.0);
 vec3 maps=vec3(1.,.694,.0);
 if(detail>.001){
  if(timber){
   noise=dot(texture(wood_diff,uv).rgb,vec3(.319,.54,.141));
   slope=texture(wood_nor_gl,uv).rg*2.-1.;
   maps=texture(wood_arm,uv).rgb;
   if(item==6.)slope=slope.yx;
  }else{
   noise=texture(salt_diff,uv).g;
   slope=texture(salt_nor_gl,uv).rg*2.-1.;
   maps=texture(salt_arm,uv).rgb;
   if(stone){
    vec2 tc=flat_uv*.412+seed;
    grit=mix(.221,texture(granite,tc).g*(OUTPUT_IS_SRGB?1.:4.33),detail);
    slope=mix(slope,texture(granite_relief,tc).rg*2.-1.,.617);
   }
  }
  noise=mix(.281,noise*(OUTPUT_IS_SRGB?1.:3.582),detail);
 }
 float fleck=clamp(.762+.843*noise,.696,1.268);
 float ao=traits.r;
 float edge=smoothstep(.192,.729,traits.g);
 float fade=traits.b;
 float stain=smoothstep(.527,.861,.639*maps.g+.361*noise+.191*fade-.314*edge);
 float dust=1.-smoothstep(.061,.705,point.y);
 float metal=.732;
 float rough=.436;
 float depth=.153;
 float spec=.413;
 vec3 hot=vec3(.0);
 vec3 dye=vec3(.141,.153,.177);
 if(stone){
  float tone=clamp(1.713*grit+.163*fade,.0,1.);
  vec3 ash=mix(vec3(.248,.267,.297),vec3(.53,.538,.549),tone);
  vec3 sand=mix(vec3(.597,.523,.427),vec3(.899,.851,.771),tone);
  dye=item==9.?ash:(item==8.?sand:mix(sand,ash,.423));
  float frost=smoothstep(.707,1.037,noise*.492+.313*max(.0,n.y)+.446*stain);
  dye=mix(dye,vec3(.467,.552,.579),.444*frost);
  dye*=.832+.158*fade+.111*grit;
  dye*=1.-.214*dust;
  metal=.0;rough=.778;depth=.691;spec=.246;
 }else if(timber){
  float tone=clamp(1.587*noise+.218*fade,.0,1.);
  dye=mix(vec3(.247,.141,.077),vec3(.668,.385,.185),tone);
  dye=mix(dye,vec3(.363,.337,.28),.287*stain);
  dye+=edge*vec3(.114,.091,.059);
  dye*=.923+.127*fade-.147*dust;
  metal=.0;rough=.688;depth=.635;spec=.224;
 }else if(item==2.||item==3.){
  bool gilt=item==3.;
  dye=gilt?vec3(.917,.67,.327):vec3(.647,.384,.178);
  vec3 oxide=gilt?vec3(.496,.296,.151):vec3(.141,.324,.296);
  dye=mix(dye,oxide,(gilt?.27:.581)*stain);
  dye+=edge*vec3(.09,.073,.052);
  rough=gilt?.293:.417;metal=gilt?.849:.732;
 }else if(item==4.||item==13.){
  dye=item==4.?vec3(.097,.212,.318):vec3(.247,.647,.829);
  dye*=.927+.182*fade;
  if(item==13.)hot=pigment(dye)*.498;
  rough=.237;metal=.391;spec=.617;depth=.083;
 }else if(item==5.){
  dye=vec3(.102,.081,.061);metal=.168;rough=.691;
 }else if(item==11.){
  dye=vec3(.733,.121,.059);rough=.317;metal=.193;depth=.146;
 }else if(item==12.||item==14.||item==15.){
  float pulse=.78+.128*sin(TIME*3.21+point.x*2.419-point.z*1.568)+.091*sin(TIME*6.61+point.z*3.517);
  dye=item==15.?vec3(.944,.792,.516):vec3(.917,.47,.144);
  hot=pigment(item==15.?vec3(1.168,.769,.28):vec3(1.47,.512,.132))*pulse;
  rough=.357;metal=.061;depth=.051;
 }else{
  dye=item==1.?vec3(.487,.517,.503):vec3(.149,.194,.236);
  dye=mix(dye,vec3(.387,.212,.132),.537*stain)+edge*vec3(.11,.087,.078);
  metal=item==1.?.862:.723;
 }
 // The vaulted hall catches a warm diffuse bounce at the exposed
 // edges of carved stone and metal. Bound the lift to shadowed areas.
 if(interior>.5){
  if(item==2.||item==3.){
   metal*=.593;
   hot+=pigment(dye)*(.118+.062*edge)*ao;
  }else if(item==4.||item==11.){
   metal*=.72;
   hot+=pigment(dye)*.106*ao;
  }else if(stone){
   hot+=pigment(dye)*(.024+.028*edge)*ao;
  }
 }else if(item==11.){
  hot+=pigment(dye)*.064;
 }else if(item==3.||item==2.){
  hot+=pigment(dye)*.037*ao;
 }
 ALBEDO=pigment(dye)*(ao*fleck*(.941+.153*fade));
 METALLIC=metal;
 SPECULAR=spec;
 ROUGHNESS=clamp(rough+.19*detail*(maps.g-.571)-.067*edge,.127,.934);
 AO=clamp(maps.r*ao,.261,1.);
 EMISSION=hot;
 vec3 field=u*slope.x-v*slope.y;
 vec3 relief=normalize(n+(field-n*dot(n,field))*depth*detail);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*relief);
}
