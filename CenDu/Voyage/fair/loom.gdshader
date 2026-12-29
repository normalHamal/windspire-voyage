shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Shared metalwork bank. The moving sections are marked in the mesh UVs.
// Time is supplied once by the world and shared by every local viewport.
uniform sampler2D scale_iron:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D scale_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D timber:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D granite_relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float clock=0.;
varying vec3 p;
varying vec3 g;
varying vec3 weather;
varying vec3 shift;
varying flat float role;
varying flat float near_eye;
varying flat float pose;
varying flat float phase;

vec3 local_color(vec3 q){
 if(OUTPUT_IS_SRGB)return q;
 return pow(max(vec3(0.),q),vec3(2.2));
}

void vertex(){
 p=VERTEX;
 g=NORMAL;
 role=round(COLOR.r*15.);
 weather=COLOR.gba;
 shift=vec3(1.,0.,0.);
 if(COLOR.b>.947){
  role+=16.;
  vec3 v=abs(NORMAL);
  weather.g=.132+(1.061-max(v.x,max(v.y,v.z)))*1.491;
 }
 near_eye=1.-smoothstep(11.,29.,length(MODELVIEW_MATRIX[3].xyz));
 pose=UV.x>4.999?floor(UV.x):0.;
 phase=dot(MODEL_MATRIX[3].xz,vec2(.341,.783));
 if(pose>4.5){
  vec2 arm=vec2(2.5*(fract(UV.x)-.5),UV.y);
  float time=clock+phase;
  if(pose<5.5){
   float edge=smoothstep(.052,.192,arm.y);
   float drift=.024*sin(time*1.94+arm.x*5.26)+.014*cos(time*3.73+arm.x*8.191);
   VERTEX.x+=edge*.014*sin(time*1.9374);
   VERTEX.y+=edge*.127*abs(drift);
   VERTEX.z+=edge*drift;
  }else if(pose<7.5){
   float theta=pose<6.5?clock*1.016+.374*sin(time*.851)+1.744*phase:.097*sin(time*1.738)+.047*cos(time*2.623);
   float c=cos(theta),s=sin(theta);
   mat2 rot=mat2(vec2(c,s),vec2(-s,c));
   VERTEX.xy+=rot*arm-arm;
   shift.xy=vec2(c,s);
   NORMAL.xy=rot*NORMAL.xy;
  }else{
   float heat=sin(5.641*time+15.864*arm.x+17.46*p.x)+.73*cos(11.761*time+24.86*p.x);
   float hot=smoothstep(.0,.316,arm.y);
   VERTEX.y+=arm.y*.13*heat*hot;
   VERTEX.x+=hot*(.039*sin(4.81*time)+.026*heat);
   VERTEX.z+=hot*.016*heat;
  }
 }
}

void fragment(){
 vec3 n=normalize(g);
 vec3 mag=abs(n);
 vec3 ax=vec3(1.,0.,0.),ay=vec3(0.,-1.,0.);
 if(mag.x>mag.y && mag.x>mag.z)ax=vec3(0.,0.,1.);
 else if(mag.y>mag.z)ay=vec3(0.,0.,1.);
 vec2 q=vec2(dot(ax,p),dot(ay,p));
 vec2 t=q*1.21+vec2(.329,.725);
 vec3 corrosion=texture(scale_iron,t).rgb;
 vec2 arm=texture(scale_arm,t).rg;
 vec2 bump=texture(scale_relief,t).rg*2.-1.;
 float grit=dot(corrosion,vec3(.284,.429,.287));
 float edge=weather.g,age=weather.b;
 float stress=smoothstep(.425,.831,.706*arm.g+.397*grit+.342*age-.427*edge);
 float scatter=clamp(.722+grit*.684+.125*arm.r,.631,1.127);
 float patina=stress*.782;
 float shine=.159,rough=.382,metal=.791,depth=.194;
 vec3 col=vec3(.204,.221,.244);
 vec3 tarnish=vec3(.126,.134,.139);
 vec3 gleam=vec3(.0);
 if(role<.5){
  col=vec3(.149,.179,.192);
  shine=.273;
 }else if(role<1.5){
  col=vec3(.787,.814,.816);tarnish=vec3(.349,.393,.414);
  metal=.914;rough=.239;shine=.091;patina*=.481;
 }else if(role<3.5){
  if(role<2.5){
   col=vec3(.654,.421,.208);tarnish=vec3(.127,.324,.302);
   rough=.334;metal=.83;shine=.214;
  }else{
   col=vec3(.958,.716,.394);tarnish=vec3(.474,.266,.136);
   rough=.261;metal=.842;shine=.167;patina*=.799;
  }
 }else if(role<4.5){
  col=vec3(.087,.344,.316);tarnish=vec3(.071,.153,.197);
  rough=.336;depth=.174;metal=.532;shine=.113;
 }else if(role<5.5){
  col=vec3(.101,.09,.084);shine=.061;rough=.661;metal=.337;
 }else if(role<7.5){
  vec2 wood=q*vec2(.548,1.462)+vec2(.71,.331);
  vec3 grain=texture(timber,wood).rgb;
  bump=texture(timber_relief,wood).rg*2.-1.;
  float varnish=step(6.5,role);
  col=mix(vec3(.374,.186,.106),grain*vec3(1.182,.834,.563),.61);
  col=mix(col,vec3(.412,.053,.038)+grain*vec3(.616,.147,.069),varnish);
  tarnish=mix(vec3(.171,.129,.11),vec3(.223,.046,.041),varnish);
  rough=.644-.224*varnish;metal=.019;depth=.634;shine=.139;patina*=.655;
 }else if(role<8.5){
  col=vec3(.838,.734,.546);tarnish=vec3(.496,.364,.241);
  rough=.56;metal=.032;depth=.329;
 }else if(role<9.5 || (role>18.5 && role<19.5)){
  vec2 uv=t*.524;
  vec3 stone=texture(granite,uv).rgb;
  bump=texture(granite_relief,uv).rg*2.-1.;
  col=role>12.?vec3(.484,.446,.41)+stone*.777:vec3(.219,.241,.251)+stone*vec3(.738,.86,.875);
  tarnish=vec3(.249,.236,.149);
  rough=.762;metal=.024;depth=.883;shine=.093;patina*=.694;
 }else if(role<11.5){
  col=role<10.5?vec3(.324,.059,.043):vec3(.927,.114,.048);
  tarnish=vec3(.236,.072,.054);depth=.349;metal=.057;rough=role<10.5?.661:.343;shine=.106;
 }else if(role<15.5){
  float t0=clock*3.17+phase+4.13*p.y+7.82*p.x;
  float wave=.702+.082*sin(t0)+.036*sin(t0*2.166);
  metal=.173;rough=.37;depth=.103;shine=.079;patina*=.331;
  col=vec3(.933,.417,.136);
  gleam=vec3(1.,.409,.092)*wave;
  if(role>12.5 && role<13.5){
   col=vec3(.136,.636,.573);
   gleam=col*(.349+.116*sin(t0*.31));
  }else if(role>14.5){
   float rib=1.-smoothstep(.0,.128,abs(fract(p.y*25.)-.5));
   gleam=vec3(1.,.573,.201)*(.831+.192*wave-.283*rib*near_eye);
  }else if(pose>7.5){
   float burnt=smoothstep(.847,1.479,p.y);
   gleam=mix(vec3(1.,.769,.296),vec3(.914,.102,.013),burnt)*(.864+.164*sin(1.97*t0));
   col*=1.-burnt*.72;
  }
 }else{
  metal=.0;rough=.677;depth=.246;shine=.067;patina*=.231;
  if(role<17.5 || (role>22.5 && role<23.5)){
   vec2 weft=q*vec2(379.,301.);
   vec2 visible=1.-smoothstep(vec2(.977),vec2(3.1),fwidth(weft));
   vec2 fibre=sin(weft)*visible;
   bump+=fibre*.177;scatter*=1.+.082*(fibre.x+fibre.y);
   col=role<16.5?vec3(.961,.866,.721):(role<17.5?vec3(.076,.497,.481):vec3(.682,.107,.093));
   // Sun-bleached linen has a darker, waxed top. Keep the white courier
   // and the pale blades distinct in hard midday lighting.
   float oiled=step(2.05,p.y)*(1.-step(5.5,pose))*step(.41,abs(n.y));
   col*=mix(vec3(.882,.887,.916),vec3(.566,.597,.639),oiled);
   if(pose>5.5&&pose<6.5)col*=1.06;
   tarnish=vec3(.319,.253,.161);depth=.469;rough=.884;
  }else if(role<18.5){
   col=vec3(.943,.866,.696);rough=.716;
  }else if(role<20.5){
   float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),.0,1.),2.64);
   bump=texture(granite_relief,q*.883-vec2(.023,.014)*clock).rg-.5;
   col=vec3(.091,.273,.317)+vec3(.271,.317,.377)*rim;
   gleam=col*.112;rough=.176;metal=.364;depth=.598;
  }else if(role<21.5){
   col=mix(vec3(.196,.331,.143),vec3(.589,.677,.289),age);
   tarnish=vec3(.293,.204,.087);depth=.312;
  }else{
   col=role<22.5?vec3(.826,.863,.833):vec3(.571,.179,.387);
   metal=.159;rough=.26;depth=.087;
  }
 }
 float bright=smoothstep(.21,.747,edge)*(.641+.41*grit);
 vec3 coat=mix(col,tarnish,patina)+bright*shine*vec3(1.,.884,.721);
 float light=weather.r*scatter*(.93+.117*weather.b);
 ALBEDO=local_color(coat)*light;
 METALLIC=metal*(1.-.293*patina);
 ROUGHNESS=clamp(rough+.211*patina+.122*(arm.g-.42)-.103*bright,.169,.936);
 SPECULAR=.39;
 AO=clamp(weather.r*arm.r,.131,1.);
 EMISSION=local_color(gleam);
 vec3 deviation=ax*bump.x-ay*bump.y;
 vec3 perturbed=normalize(n+(deviation-n*dot(n,deviation))*depth*(.149+.851*near_eye));
 if(pose>5.5 && pose<7.5)perturbed.xy=mat2(shift.xy,vec2(-shift.y,shift.x))*perturbed.xy;
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}

