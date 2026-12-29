shader_type spatial;
// A single opaque surface for the glass, the raised cames, the cast bronze
// and the limestone surround. Gallery walls are solid, so light transmitted
// through the glazing is modelled locally instead of alpha blending.
uniform sampler2D stone_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_nor:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D tarnish:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 lower:source_color;
uniform vec3 middle:source_color;
uniform vec3 upper:source_color;
uniform vec3 clear:source_color;
uniform vec3 gold:source_color;
uniform vec3 sparks:source_color;
uniform float transmission=1.;
varying vec3 p;
varying vec3 nn;
varying float family;
varying vec3 dye;
varying float seed;
void vertex(){
 p=VERTEX;
 nn=NORMAL;
 family=round(COLOR.r*15.);
 dye=COLOR.gba;
 seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.331,.277)));
}
vec3 in_scene(vec3 srgb){
 if(OUTPUT_IS_SRGB)return srgb;
 return pow(max(srgb,vec3(.0)),vec3(2.2));
}
void fragment(){
 vec3 n=normalize(nn);
 vec3 mag=abs(n);
 vec3 ax=vec3(1.,0.,0.);
 vec3 ay=vec3(0.,-1.,0.);
 if(mag.x>mag.y && mag.x>mag.z)ax=vec3(0.,0.,1.);
 else if(mag.y>mag.z)ay=vec3(0.,0.,1.);
 vec2 q=vec2(dot(ax,p),dot(ay,p));
 vec2 uv=q*.481+vec2(seed,.57*seed);
 vec2 copper_uv=q*.952+vec2(seed,.708);
 float seam_width=UV.y;
 float footprint=max(.0008,fwidth(UV.x)*.51);
 float lum=dye.r;
 float variation=dye.b;
 float spec=.39;
 float depth=.13;
 float metal=.04;
 float rough=.58;
 float shade=lum;
 vec3 light=vec3(.0);
 vec3 color=vec3(.0);
 vec2 slope=vec2(.0);
 if(family<6.5){
  vec3 block=texture(stone_diff,uv).rgb;
  vec3 arm=texture(stone_arm,uv).rgb;
  vec3 film=texture(tarnish,copper_uv).rgb;
  float value=dot(film,vec3(.287,.523,.19));
  float fleck=dot(block,vec3(.364,.327,.309));
  slope=texture(relief,copper_uv).rg*2.-1.;
  float upkeep=smoothstep(.149,.729,.54*variation+.843*value-.241*lum);
  vec3 intact=vec3(.116,.137,.158);
  vec3 aged=vec3(.056,.052,.039);
  if(family>.5 && family<2.5){
   // The limestone and the recessed tuff share the same moss and pits.
   slope=texture(stone_nor,uv).rg*2.-1.;
   float moss=smoothstep(.348,.796,fleck*.587+variation*.213+value*.261+.147*arm.r);
   vec3 stone=mix(in_scene(vec3(.349,.331,.287)),block,.521);
   color=stone*in_scene(family<1.5?vec3(.771,.791,.836):vec3(1.36,1.319,1.271));
   color=mix(color,film*.763,moss*.316);
   depth=.892;
   rough=.613+.312*arm.g;
   metal=.0;
   shade=lum*arm.r;
  }else{
   depth=.22;
   metal=.64;
   rough=.369;
   if(family>2.5 && family<3.5){
    intact=vec3(.676,.437,.209);
    aged=vec3(.193,.287,.242);
    metal=.838;
   }else if(family>3.5 && family<4.5){
    intact=vec3(.941,.714,.366);
    aged=vec3(.672,.353,.125);
    rough=.193;
    metal=.801;
    depth=.113;
    light=in_scene(intact)*.074*lum;
   }else if(family>4.5 && family<5.5){
    intact=vec3(.184,.472,.406);
    aged=vec3(.138,.239,.217);
    metal=.763;
   }else if(family>5.5){
    intact=vec3(.061,.056,.064);
    aged=vec3(.031,.035,.037);
   }
   rough=clamp(rough+.211*upkeep,.169,.836);
   color=in_scene(mix(intact,aged,.742*upkeep))*(.776+.752*value);
  }
 }else{
  // Coloured cullet varies in thickness around the came. Rippled glass
  // turns highlights as the observer moves past the window.
  slope=texture(relief,uv*.788).rg*2.-1.;
  vec2 ripple=texture(stone_nor,copper_uv*.611+slope*.019).rg*2.-1.;
  vec2 warped=q+slope*.115+ripple*.023;
  float grit=texture(tarnish,warped*.619).g;
  float mottling=sin(dot(warped,vec2(9.21,6.394)))+sin(dot(warped,vec2(-4.313,7.59)));
  float wave=sin(warped.x*4.074+warped.y*1.982+seed*9.41);
  float fresnel=pow(1.-clamp(dot(normalize(NORMAL),VIEW),.0,1.),2.);
  float glass=smoothstep(seam_width-footprint,seam_width+footprint,UV.x);
  float wrap=smoothstep(seam_width-.002,seam_width+.018+footprint,UV.x);
  float grain=texture(stone_arm,uv*3.173+slope*.061).r;
  float shimmer=.58+.143*variation+.193*wave+.096*mottling+.319*grit+.128*grain;
  float sparkle=smoothstep(.121,.535,abs(slope.y+.207*ripple.x));
  float flare=1.-smoothstep(.0,.179,abs(.406*mottling+.792*wave));
  vec3 enamel=lower;
  if(family<7.5)enamel=in_scene(vec3(.321,.232,.163));
  else if(family<8.5)enamel=lower;
  else if(family<9.5)enamel=middle;
  else if(family<10.5)enamel=upper;
  else if(family<11.5)enamel=clear;
  else if(family<12.5)enamel=gold;
  else if(family<13.5)enamel=mix(gold,in_scene(vec3(1.,.979,.737)),.611);
  else if(family<14.5)enamel=in_scene(vec3(.894,.953,1.));
  else enamel=sparks;
  float beam=(.571+.429*wrap)*shimmer*dye.g*(.871+.139*seed);
  vec3 bloom=(.036*flare+.128*sparkle+.053*fresnel)*upper;
  light=(enamel*beam+bloom)*glass*transmission;
  color=mix(in_scene(vec3(.101,.103,.124)),enamel*.214,glass);
  rough=mix(.481,.214+.052*wave,glass);
  metal=mix(.62,.039,glass);
  depth=mix(.097,.223,glass);
  spec=.323;
  slope=slope*.772+ripple*.116;
 }
 ALBEDO=color*shade;
 AO=clamp(shade,.139,1.);
 EMISSION=light;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=spec;
 vec3 offset=ax*slope.x-ay*slope.y;
 vec3 perturbed=normalize(n+(offset-n*dot(n,offset))*depth);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}

