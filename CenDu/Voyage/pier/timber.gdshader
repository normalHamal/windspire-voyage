shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "res://pier/dye.gdshaderinc"
// Geometry contains separate weathered timbers rather than a tiled deck image.
uniform sampler2D wood:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibre:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D resin:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D etch:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D stain:filter_linear_mipmap,repeat_enable;
uniform sampler2D mica:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float damp:hint_range(0.,1.)=.91;
varying flat float swatch;
varying vec3 aging;
varying vec3 mount;
varying vec3 local_n;
void vertex(){
 swatch=round(COLOR.r*31.);
 aging=COLOR.gba;
 mount=VERTEX;
 local_n=NORMAL;
}
float cast(vec3 c){
 return dot(c,vec3(.24,.604,.156));
}
float wet_edge(vec2 q,float seam){
 vec3 tide=srgb_view(texture(salt,q*.154+vec2(.175,.5)).rgb);
 float trace=sin(q.x*1.31-.43*q.y)+.463*cos(q.y*3.29+.433*q.x);
 float edge=smoothstep(1.71,3.61,max(abs(q.x)*.825,abs(q.y)));
 return damp*clamp(.167+.419*edge+.457*smoothstep(.246,.55,cast(tide)+trace*.086+.075*seam),.0,1.);
}
void fragment(){
 int code=int(swatch+.1);
 float ao=clamp(aging.x,.26,1.);
 float wear=aging.y;
 float tint=aging.z;
 vec3 color=dry_dye(code);
 float metal=.016;
 float rough=.52;
 float spec=.316;
 vec3 bump=vec3(.5,.5,1.);
 float relief=.0;
 vec3 glow=vec3(.0);
 if(code<=5 || code==24 || code==28){
  vec2 st=UV;
  vec3 planks=srgb_view(texture(wood,st).rgb);
  vec2 polish=texture(resin,st).rg;
  bump=texture(fibre,st).rgb;
  vec3 oxide=srgb_view(texture(salt,(mount.xz+mount.y*vec2(.773,.931))*.577).rgb);
  float age=cast(oxide);
  float rim=smoothstep(.61,1.,wear*.714+.638*age+.183*polish.g);
  float scar=smoothstep(.351,.639,cast(planks))*.16;
  bool old_paint=code==3 || code==4;
  if(old_paint){
   // Lost lacquer reveals a warm exposed substrate.
   float chip=smoothstep(.413,.749,rim*.496+(1.-polish.x)*.477+age*.595+scar*.811);
   color=mix(color,vec3(.714,.484,.268),chip);
  }
  float dry=.612+1.237*cast(planks);
  color*=dry*(.843+.294*tint);
  if(code==0 || code==24)color*=vec3(.793,.895,.944);
  if(code==3)color*=vec3(.871,.973,.96);
  if(code==4)color*=vec3(1.,.924,.968);
  color=mix(color,vec3(.814,.656,.443),rim*.146+scar*.23);
  rough=(old_paint?.37:.556)+.254*(polish.g-.631)-.13*wear;
  float wet=(code==0 || code==24)?wet_edge(mount.xz,wear):.179*damp;
  color*=1.-wet*.157;
  rough=mix(rough,.345+.161*(polish.g-.47),wet);
  spec=.244+wet*.044;
  if(code==0 || code==24){
   float bead=smoothstep(.358,.672,age*.581+.282*planks.g+.186*tint);
   rough=max(.299,rough+.019-.171*bead);
   spec=.211+.132*bead;
   color*=1.-wet*bead*.293;
  }
  relief=(old_paint?.33:.619)*(1.-.344*wet);
  ao*=.661+.339*polish.x;
 }else if(code==6 || code==25){
  // A diagonal four-plait lay along the transported tube frame.
  vec2 p=UV*vec2(5.4,1.73);
  vec3 twist=srgb_view(texture(salt,p).rgb);
  float strand=(UV.x*33.+UV.y*13.5)*6.2831853;
  float k=cos(strand)/(1.+.61*fwidth(strand));
  color*=.766+.514*cast(twist)+.104*k;
  rough=.792;
  bump=vec3(.5+.189*k,.5-.093*k,1.);
  relief=.644;
 }else if(code>=7 && code<=11){
  vec2 st=UV*1.271+(mount.xz+.721*mount.y)*.153;
  vec3 ox=srgb_view(texture(salt,st).rgb);
  vec2 patina=texture(stain,st).rg;
  bump=texture(etch,st).rgb;
  float mottling=cast(ox);
  float dry=smoothstep(.312,.685,mottling*.737+.426*patina.g-.614*wear);
  float green=smoothstep(.006,.102,ox.g-ox.r+.01)*dry;
  vec3 base=(code==11)?vec3(.699,.441,.197):vec3(.095,.296,.262);
  vec3 worn=(code==7)?vec3(.558,.489,.405):vec3(.931,.704,.353);
  color=mix(color,base,.632*green*(code==7?.491:1.));
  color=mix(color,worn,(.079+.223*wear)*(.421+.728*mottling));
  color*=.734+.662*mottling;
  float grit=.383*(patina.g-.551)+.163*(1.-patina.x)-wear*.089;
  if(code==11)color*=vec3(.96,.835,.859);
  if(code==10)glow=vec3(.173,.104,.043);
  if(code==9)glow=vec3(.033,.017,.008);
  rough=(code==10?.218:(code==11?.483:.36))+grit;
  metal=(code==11?.417:.789)-.339*green;
  relief=.231+dry*.213;
  spec=.474;
  ao*=.61+.39*patina.x;
 }else if(code==12 || code==13 || code==23){
  vec2 st=(UV+vec2(.277,.146))*.792;
  vec3 al=srgb_view(texture(mica,st).rgb);
  bump=texture(grain,st).rgb;
  float density=cast(al);
  color*=(.793+1.574*density)*(.863+.249*tint);
  float washing=smoothstep(.08,.34,density);
  if(code==13){
   rough=.428-.156*damp+.181*(1.-washing);
   relief=.218;
   color=mix(color,vec3(.571,.634,.538),.142*washing*wear);
   spec=.462;
  }else{
   rough=.721-damp*.153;
   relief=.516;
   color+=vec3(.068,.059,.034)*washing;
  }
 }else{
  vec3 ox=srgb_view(texture(salt,UV*2.253).rgb);
  bump=texture(etch,UV*2.253).rgb;
  float val=cast(ox);
  rough=.718;
  relief=.147;
  color*=.863+.372*val;
  if(code==14){
   rough=.459;
   relief=.231;
   color=mix(color,vec3(.739,.459,.261),.283*wear);
  }
  if(code==27 || code==19 || code==20 || code==30){
   rough=.226;
   spec=.528;
   metal=code==20?.313:.109;
   relief=.076;
  }
  if(code==19)glow=vec3(1.,.58,.243)*.586;
  if(code==20)glow=vec3(.029,.142,.107)*.286;
 }
 color*=.311+.716*ao;
 ALBEDO=pigment(clamp(color,vec3(.0),vec3(1.)));
 METALLIC=clamp(metal,.0,.96);
 ROUGHNESS=clamp(rough,.163,.947);
 SPECULAR=spec;
 NORMAL_MAP=bump;
 NORMAL_MAP_DEPTH=relief;
 EMISSION=glow;
 AO=clamp(ao,.346,1.);
}

