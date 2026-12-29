shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://harbor/salt.gdshaderinc"

uniform sampler2D timber:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibres:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ashlar:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D chisel:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D roofing:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D tile_cut:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D etching:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float night:hint_range(.0,1.)=.0;
uniform float wave:hint_range(.0,1.)=.0;
uniform float tide=.0;
uniform float cycle=.0;
varying flat float swatch;
varying vec3 dye;
varying vec3 mount;
varying vec3 axis;
varying vec3 aging;
varying vec3 pbr;
varying vec3 reflected_lamp;

float cast(vec3 rgb){return dot(rgb,vec3(.264,.631,.105));}
void vertex(){
 int index=int(round(COLOR.r*31.));
 swatch=float(index);
 dye=harbor_tint(index);
 pbr=harbor_pbr(index);
 aging=COLOR.gba;
 mount=VERTEX;
 axis=NORMAL;
 float address=clamp(floor(UV2.x*1024.),.0,812.);
 float first=.984*address/812.;
 int district=address<102.?0:(address<239.?1:(address<325.?2:(address<423.?3:(address<557.?4:(address<670.?5:6)))));
 float cue=night*smoothstep(first,first+.016,wave);
 float hush=.968+.024*cos(address+cycle*3.);
 reflected_lamp=cue*UV2.y*harbor_lamp(district)*vec3(.556,.344,.236)*hush;
 if(night>.001 && wave>.0){
 // The gallery below the furnace and the copper weather vane catch the
 // last echoes from the stairwells. Their clocks follow those actual wards.
 vec2 head=mount.xz-vec2(16.775,-23.195);
 float shaft=1.-smoothstep(4.8,6.21,length(head));
 float brass=(index>=19 && index<=21)?1.:.0;
 float age_light=smoothstep(.950,.997,wave)*night;
 float turn=sin(cycle*2.+head.x*.329-head.y*.765);
 float spill=exp(-.132*abs(mount.y-24.5));
 float lantern=shaft*age_light*(.767+.135*turn)*(.043+.148*spill+.188*brass);
 float crown=exp(-.419*length(mount-vec3(-32.81,21.28,-25.2)));
 float court=night*smoothstep(.232,.298,wave)*crown*(.257+.57*brass);
 float mould=night*smoothstep(.456,.528,wave)*exp(-.377*length(mount-vec3(-51.2,15.59,-25.37)));
 float rim=night*smoothstep(.577,.693,wave)*exp(-.253*length(mount-vec3(53.195,21.62,-37.76)));
 float berth=night*smoothstep(.0,.091,wave)*exp(-.529*length(mount-vec3(1.16,4.432,-2.27)));
 reflected_lamp+=vec3(1.,.497,.211)*(lantern+court+.75*rim+.43*berth)+vec3(1.,.281,.082)*mould*.28;
 }
}
void fragment(){
 int code=int(round(swatch));
 vec3 tint=dye;
 float occlusion=clamp(aging.x,.11,1.);
 float grain=aging.y;
 float age=aging.z;
 float metal=pbr.x;
 float rough=pbr.y;
 float spec=.327;
 vec3 emit=vec3(.0);
 vec3 bump=vec3(.5,.5,1.);
 float relief=.0;
 vec2 alkali=vec2(mount.x+.671*mount.y,mount.z-.234*mount.y)*.467;
 vec3 dust=to_srgb(texture(salt,alkali).rgb);
 float soot=cast(dust);
 float streak=mount.y+.126*sin(mount.x*3.33+mount.z*1.4)+.216*(soot-.48);
 float wash=1.-smoothstep(.067,.876,streak-tide);
 float dew=1.-smoothstep(.59,2.42,streak);
 if(code<=2 || (code>=24 && code<=26)){
  vec2 warp=UV*vec2(.741,.961);
  float planks=cast(to_srgb(texture(timber,warp).rgb));
  float chips=smoothstep(.34,.717,soot*.811+grain+.239*(1.-planks));
  tint*=.719+1.171*planks;
  tint=mix(tint,vec3(.643,.389,.243),chips*(code>=24?.323:.071));
  if(code==2)tint*=vec3(1.03,1.06,1.);
  rough+=.262*(.231-planks)+.079*(soot-.427);
  bump=texture(fibres,warp).rgb;
  relief=.451-.236*dew;
 }else if(code==5 || code==8 || code==16 || code==17){
  vec2 stone_uv=UV*vec2(.647,.639);
  vec3 stone=to_srgb(texture(ashlar,stone_uv).rgb);
  float value=cast(stone);
  tint*=.452+value*1.287;
  tint*=mix(vec3(1.),stone+.484,.362);
  tint=mix(tint,vec3(.183,.247,.207),dew*.213+wash*.244);
  rough+=.266*(.489-value);
  bump=texture(chisel,stone_uv).rgb;
  relief=.486;
  occlusion*=.644+.356*smoothstep(.146,.449,value);
 }else if(code<10 || code==18){
  vec3 dry=to_srgb(texture(salt,UV*.806).rgb);
  float stain=cast(dry);
  tint*=.732+stain*.557;
  float haze=.327*smoothstep(.472,.724,soot*.642+(1.-stain)*.531);
  tint=mix(tint,vec3(.714,.572,.412),haze);
  bump=texture(etching,UV*.806).rgb;
  relief=code==18?.775:.18;
  rough+=.219*(stain-.549);
 }else if(code<=15){
  vec2 course=UV*vec2(1.236,1.013);
  float patina=cast(to_srgb(texture(roofing,course).rgb));
  tint*=.623+1.116*patina;
  tint=mix(tint,vec3(.419,.592,.477),.232*smoothstep(.417,.816,soot*.738+patina*.415));
  bump=texture(tile_cut,course).rgb;
  relief=.526;
  rough+=.208+.166*(patina-.46);
  metal*=.56;
  spec=.221;
 }else if(code<=22){
  float oxide=.551*smoothstep(.392,.713,soot+.21*grain);
  float wearing=.421*smoothstep(.41,.792,age*.341+.972*soot);
  tint=mix(tint,code==22?vec3(.311,.214,.136):vec3(.165,.367,.31),oxide);
  tint=mix(tint,code==22?vec3(.415,.451,.437):vec3(1.,.775,.412),wearing*.89);
  tint*=.822+.386*soot;
  rough+=.118*oxide-.041*grain;
  metal-=.193*oxide;
  spec=.461;
  bump=texture(etching,alkali).rgb;
  relief=.173+grain*.24;
  if(code==20)emit=vec3(.029,.023,.014)*(1.-night*.62);
 }else if(code==23){
  float woven=cos(46.*UV.x+19.23*UV.y)/(1.+fwidth(46.*UV.x+19.23*UV.y));
  tint*=.844+.379*soot+.123*woven;
  bump=vec3(.5+.236*woven,.5-.144*woven,1.);
  relief=.462;
 }else if(code==27 && grain>.76){
  vec3 pine=vec3(.143,.296,.209);
  vec3 rust=vec3(.637,.317,.136);
  vec3 sage=vec3(.244,.458,.341);
  tint=mix(mix(pine,rust,smoothstep(.279,.512,age)),sage,smoothstep(.642,.875,age));
  tint*=.638+.872*soot;
  rough=.837;
  metal=.011;
  spec=.184;
  bump=texture(etching,alkali).rgb;
  relief=.29;
 }else if(code>=30){
  float val=sin(cycle*3.+mount.x*.638+mount.z*2.);
  tint*=.84+.274*soot;
  float gate=smoothstep(.004,.19,wave);
  if(age>.83)gate=smoothstep(.827,.961,wave);
  else if(age<.192)gate=smoothstep(.019,.106,wave);
  else if(age<.328)gate=smoothstep(.142,.264,wave);
  else if(age<.437)gate=smoothstep(.292,.385,wave);
  if(code==31 && mount.z< -64.)gate=smoothstep(.042,.139,wave);
  emit=code==31 ? vec3(1.,.608,.219)*((.15+.61*(1.-night))+night*gate*(1.457+.042*val)) : vec3(.027,.138,.149);
 }else{
  tint*=.77+.398*soot;
  bump=texture(etching,UV).rgb;
  relief=.134;
 }
 float wet=pbr.z*clamp(wash*.813+dew*.292+max(axis.y,.0)*.214,.0,1.);
 tint*=1.-wet*.297;
 rough=mix(rough,.207+.161*soot,wet);
 tint*=.855+.296*age;
 tint*=mix(.063,1.,occlusion);
 // Blue skylight reaches the alleys even at night.
 vec3 bounce=vec3(.012,.019,.032)*(.412+.646*max(.0,axis.y))*(.35+.65*night);
 float vertical=clamp(.31+.563*axis.z+.129*axis.y,.15,1.);
 bounce+=to_engine(tint)*vec3(.123,.146,.178)*vertical*(1.-night);
 bounce+=to_engine(tint)*vec3(.019,.036,.076)*(.573+.278*vertical)*night;
 if(axis.y>.57){
  float gloss=night*smoothstep(.64,.899,axis.y);
  spec*=1.-.432*gloss;
  rough+=gloss*.164;
 }
 ALBEDO=to_engine(clamp(tint,vec3(.0),vec3(1.)));
 SPECULAR=spec;
 ROUGHNESS=clamp(rough,.124,.937);
 METALLIC=clamp(metal,.0,.905);
 EMISSION=emit+bounce+reflected_lamp*(.774+tint*.808);
 AO=occlusion;
 NORMAL_MAP=bump;
 NORMAL_MAP_DEPTH=relief;
}





