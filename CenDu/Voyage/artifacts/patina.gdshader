shader_type spatial;
// Each rigid part shares a single material. The local position keeps wear and
// grain attached as a trap swings, a lid opens or the crystal turns.
uniform sampler2D scale_iron:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D timber:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite_relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 local_normal;
varying float family;
varying vec3 provenance;
void vertex(){
 p=VERTEX;
 local_normal=NORMAL;
 family=round(COLOR.r*15.);
 provenance=COLOR.gba;
 if(COLOR.b>.947){
  family+=16.;
  vec3 axes=abs(NORMAL);
  provenance.y=.132+(1.061-max(axes.x,max(axes.y,axes.z)))*1.491;
 }
}
vec3 in_scene(vec3 srgb){
 if(OUTPUT_IS_SRGB)return srgb;
 return pow(max(srgb,vec3(.0)),vec3(2.2));
}
void fragment(){
 vec3 n=normalize(local_normal);
 vec3 mag=abs(n);
 vec3 ax=vec3(1.,0.,0.);
 vec3 ay=vec3(0.,-1.,0.);
 if(mag.x>mag.y && mag.x>mag.z)ax=vec3(0.,0.,1.);
 else if(mag.y>mag.z)ay=vec3(0.,0.,1.);
 vec2 q=vec2(dot(ax,p),dot(ay,p));
 vec2 t=q*.963+vec2(.561,.314);
 vec3 scale=texture(scale_iron,t).rgb;
 vec3 arm=texture(scale_arm,t).rgb;
 vec2 slope=texture(scale_relief,t).rg*2.-1.;
 float grit=dot(scale,vec3(.317,.392,.291));
 float occlusion=provenance.r;
 float edge=provenance.g;
 float shade=provenance.b;
 float grain=clamp(.694+grit*.733+.148*arm.r,.647,1.146);
 float temper=smoothstep(.41,.83,.709*arm.g+.421*grit+.28*shade-.382*edge);
 float oxidation=smoothstep(.517,.819,.641*arm.g+.376*grit+.217*shade-.271*edge);
 float spec=.436;
 float metal=.798;
 float rough=.391;
 float depth=.177;
 vec3 col=vec3(.228,.255,.269);
 vec3 tarnish=vec3(.137,.123,.118);
 vec3 light=vec3(0.);
 float shine=.097;
 if(family<.5){
  // Blackened steel.
  col=vec3(.157,.184,.207);
  rough=.344;depth=.196;shine=.219;
 }else if(family<1.5){
  // Sharpened, honed bevels.
  col=vec3(.711,.774,.791);
  tarnish=vec3(.46,.451,.388);
  rough=.204;depth=.068;metal=.957;shine=.107;
  grain=mix(1.,grain,.527);
  temper*=.521;
 }else if(family<2.5){
  col=vec3(.559,.346,.152);
  tarnish=vec3(.129,.291,.239);
  rough=.287;depth=.199;metal=.838;shine=.194;
  temper=clamp(temper*.481+oxidation*.46,.0,.91);
 }else if(family<3.5){
  col=vec3(.919,.667,.336);
  tarnish=vec3(.516,.319,.158);
  rough=.24;depth=.127;metal=.89;shine=.179;
  temper*=.838;
 }else if(family<4.5){
  col=vec3(.097,.327,.299);
  tarnish=vec3(.087,.182,.178);
  rough=.281;depth=.138;metal=.483;shine=.104;
 }else if(family<5.5){
  col=vec3(.11,.09,.085);
  rough=.497;depth=.184;metal=.43;
 }else if(family<6.5){
  vec2 wood=t*vec2(.419,1.216);
  vec3 bark=texture(timber,wood).rgb;
  slope=texture(timber_relief,wood).rg*2.-1.;
  col=mix(vec3(.311,.143,.069),bark*vec3(.975,.613,.393),.58);
  tarnish=vec3(.184,.126,.091);
  rough=.539;depth=.647;metal=.0;
  grain=mix(1.,grain,.38);
  shine=.19;temper*=.617;
 }else if(family<7.5){
  col=vec3(.592,.109,.074);
  tarnish=vec3(.296,.073,.033);
  rough=.368;metal=.042;depth=.172;shine=.091;
 }else if(family<8.5){
  col=vec3(.801,.728,.526);
  tarnish=vec3(.448,.376,.252);
  rough=.561;metal=.027;depth=.336;
 }else if(family<9.5){
  vec2 stone=t*.633;
  vec3 block=texture(granite,stone).rgb;
  slope=texture(granite_relief,stone).rg*2.-1.;
  col=vec3(.236,.271,.284)+block*vec3(.76,.813,.841);
  tarnish=vec3(.228,.268,.137);
  rough=.718;metal=.0;depth=.874;shine=.113;
  temper*=.693;
 }else if(family<10.5){
  col=vec3(.393,.051,.031);
  tarnish=vec3(.234,.111,.091);
  rough=.693;metal=.0;depth=.518;
 }else if(family<11.5){
  col=vec3(.823,.152,.081);rough=.272;metal=.173;
  depth=.098;temper*=.413;
 }else if(family<12.5){
  float phase=TIME*3.132+p.y*4.91+p.z*7.871;
  float wave=.68+.073*sin(phase)+.049*cos(phase*2.481);
  col=vec3(.923,.419,.161);rough=.396;metal=.117;temper*=.347;
  light=in_scene(vec3(1.,.576,.176))*wave;
 }else if(family<13.5){
  float rim=pow(1.-max(.0,dot(normalize(NORMAL),VIEW)),2.341);
  float ray=sin(14.16*p.x+6.16*p.z+7.67*p.y+TIME*1.367);
  float band=sin(8.76*p.z-6.11*p.y+TIME*1.214);
  float caustic=pow(clamp(1.-abs(ray+.343*band),.0,1.),8.);
  float facet=clamp(dot(n,normalize(vec3(.74,.667,.356)))*.5+.5,.0,1.);
  vec3 core=mix(vec3(.012,.257,.218),vec3(.078,.747,.639),facet);
  vec3 color=mix(core,vec3(.55,.99,.934),clamp(.076+rim*.56+caustic*.446+.061*ray,.0,1.));
  col=color*.613;rough=.238;metal=.344;depth=.048;temper*=.183;
  light=in_scene(color)*(.711+.49*rim+.106*cos(TIME*3.35+p.y*4.));
 }else if(family<14.5){
  float facet=clamp(dot(n,normalize(vec3(.34,.744,.563)))*.64+.36,.0,1.);
  col=vec3(.841,.361,.103);metal=.274;rough=.164;depth=.061;
  light=in_scene(mix(vec3(.823,.223,.04),vec3(1.,.797,.264),facet))*(.372+.193*sin(TIME*3.72));
 }else if(family<15.5){
  float sun=clamp(1.-abs(p.y-1.887)*1.89,.18,1.);
  vec3 warm=mix(vec3(.914,.302,.084),vec3(1.,.819,.443),sun);
  float rib=1.-smoothstep(.0,.079,abs(fract(p.y*18.81)-.5));
  col=warm*.411;rough=.479;metal=.0;depth=.046;temper*=.267;
  light=in_scene(warm)*(.927+.053*sin(TIME*2.317)+.035*cos(TIME*9.411)-.173*rib);
 }
 if(family>15.5){
  metal=.0;rough=.71;depth=.164;shine=.04;spec=.229;
  temper*=.277;grain=mix(1.,grain,.673);
  if(family<17.5 || (family>22.5 && family<23.5)){
   // Warps and wefts are resolved only as far as the screen can show.
   vec2 weave=q*vec2(350.,274.);
   vec2 fade=vec2(1.)-smoothstep(vec2(.91),vec2(3.2),fwidth(weave));
   vec2 fibers=sin(weave)*fade;
   slope+=.246*fibers;grain*=1.+.063*(fibers.x+fibers.y);
   col=family<16.5?vec3(.918,.818,.62):(family<17.5?vec3(.093,.412,.397):vec3(.632,.113,.086));
   tarnish=vec3(.396,.305,.216);depth=.44;rough=.879;
  }else if(family<18.5){
   // The cut edge of a bound folio darkens with use.
   col=vec3(.83,.751,.57);
   tarnish=vec3(.497,.386,.232);depth=.199;rough=.746;shine=.027;
   grain=mix(1.,grain,.64);temper*=.627;
  }else if(family<19.5){
   vec3 mineral=texture(granite,t*.688).rgb;
   slope=texture(granite_relief,t*.688).rg*2.-1.;
   col=vec3(.45,.441,.42)+mineral*.927;
   tarnish=vec3(.256,.293,.203);depth=.862;rough=.726;shine=.097;
  }else if(family<20.5){
   // Wavelets reflect the sky, without a transparent pass.
   vec2 ripple=texture(scale_relief,q*.468+vec2(.024,.027)*TIME).rg*2.-1.;
   vec2 crossing=texture(granite_relief,q*.643-vec2(.024,.016)*TIME).rg*2.-1.;
   vec2 from_lip=q-vec2(.096,.193);
   float drop=length(from_lip)+.0001;
   float crest=cos(drop*54.-TIME*2.7)*exp(-drop*3.);
   slope=ripple*.228+crossing*.113+from_lip/drop*(crest*.245);
   float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),.0,1.),2.8);
   float fleck=smoothstep(.023,.164,abs(slope.y));
   col=mix(vec3(.039,.157,.188),vec3(.306,.634,.621),.58*fleck+.126*rim);
   tarnish=vec3(.11,.223,.217);depth=.72;rough=.132;shine=.024;spec=.54;metal=.471;
   light=in_scene(vec3(.056,.269,.266))*(.113+fleck*.241);
   grain=1.;temper=.0;
  }else if(family<21.5){
   col=mix(vec3(.172,.289,.103),vec3(.484,.589,.228),shade);
   tarnish=vec3(.303,.271,.111);depth=.257;rough=.628;shine=.102;
  }else if(family<22.5){
   col=vec3(.816,.866,.816);
   tarnish=vec3(.447,.639,.568);depth=.071;rough=.189;shine=.081;spec=.538;
  }else{
   col=vec3(.554,.157,.371);
   tarnish=vec3(.363,.132,.247);depth=.156;rough=.263;shine=.091;spec=.537;
  }
 }
 float patina=temper*(.532+.196*oxidation);
 float rubbed=smoothstep(.19,.841,edge)*(.563+.513*grit);
 vec3 seasoned=mix(col,tarnish,patina)+rubbed*shine*vec3(1.,.814,.637);
 float value=occlusion*grain*(.928+.133*shade);
 ALBEDO=in_scene(seasoned)*value;
 METALLIC=clamp(metal*(1.-.38*patina),.0,.986);
 ROUGHNESS=clamp(rough+.24*patina+.186*(arm.g-.451)-.07*rubbed,.128,.917);
 SPECULAR=spec;
 AO=clamp(occlusion*arm.r,.163,1.);
 EMISSION=light;
 vec3 offset=ax*slope.x-ay*slope.y;
 vec3 perturbed=normalize(n+(offset-n*dot(n,offset))*depth);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}
