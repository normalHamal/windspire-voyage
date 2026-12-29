shader_type spatial;
render_mode cull_disabled;
// Core use. Per-surface scans share world-space UVs, including hand-placed patches.
// No derivative of a camera-local UV drives the relief, so each split view is independent.
uniform int surface=0;
uniform vec3 a : source_color=vec3(.42,.683,.279);
uniform vec3 b : source_color=vec3(.792,.854,.369);
uniform bool regions=true;
uniform float clock=0.;
uniform float lightness=1.;
uniform float metres=3.36;
uniform sampler2D under_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D under_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D under_nor : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dust_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D dust_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D dust_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_field : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 up;
float hash(vec2 p){
 vec3 p3=fract(p.xyx*.1031);
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float fbm(vec2 p){
 return noise(p)*.56+noise(p*2.317+8.7)*.275+noise(p*5.83-.87)*.123+noise(p*12.73)*.042;
}
float voronoi(vec2 p){
 float d=10.,d2=10.;
 for(int j=-1;j<=1;j++){
  for(int i=-1;i<=1;i++){
   vec2 z=vec2(float(i),float(j));
   float k=hash(floor(p)+z);
   vec2 pt=z+.5+.826*(vec2(k,fract(k*14.254))-.5);
   vec2 a0=fract(p)-pt;
   float h=dot(a0,a0);
   d2=min(max(h,d),d2);d=min(d,h);
  }
 }
 return sqrt(d2)-sqrt(d);
}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 up=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
 vec2 p=wp.xz;
 vec2 u=p/metres;
 vec2 mask_uv=mat2(vec2(.853,-.522),vec2(.522,.853))*p;
 float t=clock;
 float r=length(CAMERA_POSITION_WORLD-wp);
 float edge=1.-smoothstep(4.,16.,r);
 vec3 n=normalize(up);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
 float face=max(.28,dot(n,eye));
 float view_rim=1.-max(.0,dot(n,eye));
 if(surface==1 && edge>.0){
  // Small relief for interleaving stone lips. Two height samples cap grazing-angle swim.
  vec2 parallax=eye.xz*(edge*.0067/face);
  float depth=texture(depth_field,u).r-.52;
  u+=(depth+texture(depth_field,u+depth*parallax).r-.52)*parallax*.5;
 }
 vec3 scan=texture(under_diff,u).rgb;
 vec2 arm=texture(under_arm,u).rg;
 vec2 slope=texture(under_nor,u).rg*2.-1.;
 vec2 l=mask_uv*.535+vec2(.224,.473);
 vec3 dust=texture(dust_diff,l).rgb;
 vec2 grit=texture(dust_arm,l).rg;
 vec2 wrinkles=texture(dust_nor,l).rg*2.-1.;
 float drift=noise(p*.271+mask_uv*.091);
 float cov=noise(mask_uv*.853+drift)+wrinkles.x*.211;
 float wear=.41*drift+.44*cov+.15*grit.g;
 float lum=dot(scan,vec3(.269,.669,.062));
 vec3 c=scan*(.85+drift*.18+cov*.06);
 float rough=arm.g;
 float occlusion=arm.r;
 float shine=.203;
 vec3 glow=vec3(.0);
 float normal_depth=.947;
 if(surface==0){
  float spread=smoothstep(.346,.684,wear);
  c=mix(scan*vec3(.823,.992,.766),dust*vec3(.968,1.097,.869),spread);
  occlusion=mix(arm.r,grit.r,spread);
  slope=mix(slope,wrinkles,spread);
  c*=.936+.137*drift;
  normal_depth=.814;
  rough=.861;
  if(regions && p.x< -18.){
   c*=vec3(.663,.831,.724);
   float damp=smoothstep(.534,.768,wear+(1.-arm.r)*.133);
   rough=mix(rough,.283,damp);
   glow=vec3(.095,.171,.116)*damp*pow(view_rim,2.23);
  }
 }else if(surface==1){
  c=mix(c,vec3(lum)*vec3(1.064,1.037,.996),.477)*1.037;
  float moss=smoothstep(.535,.747,wear+.21*(1.-arm.r))*(1.-smoothstep(.29,.62,lum));
  c=mix(c,dust*vec3(.862,.875,.547),moss*.724);
  slope=mix(slope,wrinkles,moss*.603);
  float damp=smoothstep(.58,.781,wear+.125*(1.-arm.r));
  c*=1.-damp*.118;
  rough=mix(.747*arm.g+.124,.282,damp);
  shine=.286;
  if(regions){
   float value=dot(c,vec3(.28,.65,.07));
   if(p.y< -25.){
    vec3 slate=value*(p.y< -54.?vec3(.756,.736,.721):vec3(.687,.793,.869));
    c=mix(c,slate,.674);
    rough=mix(rough,.38,.481);
   }else if(p.x>20.){
    float cellar=1.-smoothstep(-1.,.5,wp.y);
    float foundry=smoothstep(55.,59.,p.x)*smoothstep(14.,17.,p.y);
    c=mix(c,value*vec3(.893,.907,.919),.547);
    c*=mix(vec3(.969),vec3(.667,.831,.754),cellar);
    c*=mix(vec3(1.),vec3(.889,.637,.579),foundry);
    rough=mix(rough,.216,damp*cellar);
    glow+=vec3(.096,.187,.174)*cellar*pow(view_rim,3.39)*damp;
   }
  }
 }else if(surface==2){
  c*=vec3(1.174,1.057,.868);
  c=mix(c,dust*.763,.04*cov);
  rough=.636+arm.g*.174;
  normal_depth=.796;
 }else if(surface==3){
  // Wet clay settles in the low points between coarse roots. Narrow dark lips
  // surround the reflective areas and keep the ochre bank rough underfoot.
  vec2 ridge=mask_uv*vec2(1.91,1.146);
  float ground=fbm(ridge*.709+wrinkles*.067)+.268*(wear-.473)-.153*(1.-smoothstep(.04,.863,COLOR.r));
  float puddle=smoothstep(.506,.548,ground+.105*(1.-arm.r));
  float lip=(1.-smoothstep(.0,.071,abs(.511-ground)))*.738;
  float stain=smoothstep(.288,.512,ground);
  vec3 ochre=vec3(.157,.084,.058)+vec3(.491,.383,.249)*lum;
  ochre*=.9+.307*cov;
  vec3 soil=mix(ochre,ochre*vec3(.66,.59,.512),stain);
  float slick=noise(ridge*4.+drift*.619)*.063;
  c=mix(soil+vec3(.052,.037,.024)*grit.r,vec3(.141,.086,.049)+slick,puddle);
  c*=1.-.291*lip;
  normal_depth=mix(.711,.038,puddle);
  slope=slope+.36*wrinkles;
  rough=mix(.591-.257*stain,.105,puddle);
  shine=.273+.328*puddle;
  glow+=vec3(.28,.37,.406)*puddle*(.142+.874*pow(view_rim,2.474));
 }else if(surface==4){
  // The distant glacier sits below glass. A second layer of fractures shifts
  // with the viewing angle and terminates at the broad upper seams.
  vec2 drift0=vec2(fbm(mask_uv*.785),noise(p*.94));
  vec2 q=mask_uv*vec2(.502,.889)+drift0*.342;
  float stress=smoothstep(.211,.641,noise(mask_uv*1.137)+.254*drift0.x-.092);
  float coarse=fbm(vec2(mask_uv.x*.442-p.y*.267,p.x*1.723));
  float shear=(noise(mask_uv*6.124)-.5)*.047+wrinkles.y*.021+.117*(coarse-.48);
  float seam=voronoi(q+shear);
  float grain0=noise(p*2.93+mask_uv*.545);
  float split=voronoi((q+eye.xz*.064/face)*vec2(2.237,3.124)+drift0*.739+shear*.894);
  float glaze=clamp(.173*cov+.344*grain0+.372*drift0.x+.347*lum-.141,0.,1.);
  float cloudy=smoothstep(.483,.819,glaze+wrinkles.y*.074);
  float band=(1.-smoothstep(.0,.028,seam))*stress;
  float sliver=(1.-smoothstep(.0,.009+fwidth(seam)*.266,seam))*(.121+.867*stress);
  float shelf=(1.-smoothstep(.0,.066,seam))*(.234+.631*stress);
  float branch=(1.-smoothstep(.0,.022+fwidth(split)*.19,split))*smoothstep(.251,.867,grain0)*(.149+.84*shelf);
  vec3 depths=mix(vec3(.031,.083,.186),vec3(.376,.661,.702),glaze+.082+.411*(coarse-.533));
  depths*=1.-shelf*.212;
  c=mix(depths,vec3(.705,.872,.908),.581*cloudy+sliver*.552+branch*.687);
  float freeze=clamp(.193*pow(drift0.x,2.)+.711*cloudy+.874*(1.-smoothstep(.0,.37,COLOR.r-.109*grain0)),.0,1.);
  c+=vec3(.048,.123,.157)*band+freeze*vec3(.269,.252,.214);
  float grit0=dot(arm,wrinkles)+slope.x;
  float seeds=smoothstep(.46,1.039,grit0-.249*coarse+.145*stress)*(.467+.533*freeze);
  c+=vec3(.324,.398,.387)*seeds;
  c+=vec3(.199,.216,.239)*max(.0,coarse-.51);
  slope+=.328*wrinkles;
  normal_depth=.085+freeze*.312+seeds*.26;
  rough=.116+.354*freeze;
  shine=.617;
  glow=c*.066+vec3(.173,.274,.333)*pow(view_rim,2.34);
 }else if(surface==5){
  // Enclosed cooler rafts move on two different paths. The hot bands travel
  // slowly, but the fractured skin on them is rougher and almost stationary.
  vec2 driftUV=mask_uv*.594;
  vec2 molten=vec2(noise(p*.636+vec2(t*.062,.0)),noise(driftUV*.93-vec2(.0,t*.058)))-.5;
  vec2 fine=texture(dust_nor,mask_uv*.33+molten*.13+vec2(.0,-.021*t)).rg*2.-1.;
  vec2 flowUV=driftUV+molten*.513+vec2(.0,t*.017);
  float buckle=fbm(flowUV*2.879+molten+fine*.157);
  float plate=fbm(flowUV*1.161+vec2(buckle*.463,-buckle*.616)+fine*.024);
  float crack=abs(plate-.49+.079*(buckle-.468)+.052*slope.x);
  float fracture=voronoi(flowUV*vec2(4.36,2.384)+molten*1.467+fine*.176+wrinkles*.094);
  float splinter=1.-smoothstep(.002,.079,fracture);
  float flow=(1.-smoothstep(.017,.127,crack))*smoothstep(.166,.627,buckle);
  float crust=.542*lum+.214*arm.r+.271*wear+.061*fine.y;
  float split=(.149+.481*flow)*splinter*(.54+.46*drift);
  float heat=flow*.866+split+(.579-crust)*.953+(.44-lum)*.21;
  float pulse=.5+.5*sin(1.911*t+p.x*1.371+2.81*p.y+molten.x*3.);
  heat+=pulse*.053+(.493-buckle)*.12;
  heat*=.54+.46*smoothstep(.03,.916,COLOR.r+wrinkles.x*.3);
  vec3 coal=mix(vec3(.049,.041,.043),vec3(.197,.153,.156),clamp(lum*1.53,.0,1.));
  coal*=.57+.67*arm.r;
  float lava=smoothstep(.32,.765,heat);
  vec3 hot=mix(vec3(.213,.016,.002),vec3(.944,.111,.006),smoothstep(.179,.679,heat));
  hot=mix(hot,vec3(.994,.531,.068),smoothstep(.67,.916,heat));
  hot=mix(hot,vec3(1.,.808,.312),smoothstep(.936,1.193,heat));
  c=mix(coal,hot*.318,lava);
  glow=hot*(.083+.771*smoothstep(.219,.97,heat));
  slope=mix(slope,fine*.514,lava)+wrinkles*.392;
  normal_depth=.821-.46*lava;
  rough=.871-.533*lava;
  shine=.201+.052*lava;
 }else if(surface==6){
  // Dark pools carry drifting, fine metal salts. A separate moving normal
  // field and thin capillary rings catch the sky at grazing angles.
  vec2 s0=vec2(sin(p.y*1.71+t*.711),cos(mask_uv.x*1.35+t*.729));
  vec2 ripple=texture(dust_nor,l*.49+s0*.051+vec2(.012,-.028)*t).rg*2.-1.;
  vec2 q=mask_uv*.838+ripple*.136+s0*.074;
  float eddy=fbm(q+vec2(-.093*t,.029*t));
  float mineral=fbm(q*2.719+vec2(.021*t,-.097*t));
  float w=eddy*.656+drift*.166+mineral*.178;
  float island=smoothstep(.421,.68,w);
  float film=1.-smoothstep(.0,.023+fwidth(w)*.312,abs(w-.553+ripple.y*.021));
  float salt=1.-smoothstep(.0,.044,abs(w-.688));
  vec3 body=mix(vec3(.046,.029,.098),vec3(.194,.095,.274),island);
  c=body*(.939+.193*mineral)+.034*dust;
  vec2 cell=p*.856;
  vec2 seed=floor(cell);
  float chance=hash(seed);
  float phase=fract(t*.414+14.57*chance);
  vec2 centre=vec2(.277)+.466*vec2(chance,hash(seed+46.716));
  vec2 dis=fract(cell)-centre+ripple*.007;
  float wave=length(dis)-.191*phase;
  float rings=(1.-smoothstep(.0,.012+fwidth(wave)*.443,abs(wave)))*pow(1.-phase,1.376)*step(.417,chance);
  float border=1.-smoothstep(.07,.689,COLOR.r);
  c=mix(c,vec3(.152,.211,.149)*(1.+.35*lum),border*clamp(mineral*1.13,.0,1.));
  slope=ripple*.26+s0*.057+dis*rings*1.49;
  normal_depth=.63;
  glow=vec3(.227,.051,.313)*(.167+.584*island)+vec3(.222,.15,.371)*(film*.613+salt*.732+1.23*rings);
  float scum=clamp((w-.544)*3.14+mineral*.438+.462*border-.446,.0,1.);
  c=mix(c,vec3(.364,.337,.301),scum);
  slope+=wrinkles*scum*.629;
  glow+=vec3(.231,.139,.207)*scum;
  glow+=vec3(.267,.36,.431)*pow(view_rim,2.409);
  rough=.128+.047*mineral;
  shine=.498;
 }else{
  c=vec3(.568,.561,.584)*lum;
  rough=.653;
 }
 vec3 mound=vec3(slope.x,0.,-slope.y)*normal_depth;
 NORMAL=normalize(mat3(VIEW_MATRIX)*(n+mound-n*dot(n,mound)));
 ALBEDO=c*lightness*mix(1.,occlusion,.79);
 AO=occlusion;
 ROUGHNESS=clamp(rough,.077,.979);
 SPECULAR=shine;
 EMISSION=glow;
}

