shader_type spatial;
render_mode cull_disabled;
// Construction colors carry the material assignment from the masonry kit.
// Gray = cut stone, tan = plaster, ochre = metal, teal = slate, warm brown = oak.
uniform sampler2D block_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D block_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D block_nor : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D tile_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tile_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D tile_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D grit_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grit_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float cutaway=.296;
uniform float emission=.0;
uniform float warmth=.0;
uniform float mist=.0;
uniform float lightness=1.;
uniform float grit=.789;
uniform float masonry=1.;
uniform float size=2.486;
uniform float exposure=1.;
uniform bool local_space=false;
uniform bool weather=false;
uniform vec3 tint : source_color=vec3(1.);
varying vec3 world;
varying vec3 surface;
varying vec3 normal;
varying vec3 hue;
varying float near_fade;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 surface=local_space?VERTEX:world;
 normal=local_space?NORMAL:normalize(MODEL_NORMAL_MATRIX*NORMAL);
 hue=COLOR.rgb;
 if(OUTPUT_IS_SRGB)hue=max(vec3(0.),1.055*pow(hue,vec3(.41666667))-.055);
 hue*=tint;
 near_fade=smoothstep(12.,38.,length(CAMERA_POSITION_WORLD-world));
}
float grain(vec2 x){
 vec3 p=fract(x.xyx*vec3(.113,.139,.157));
 p+=dot(p,p.yzx+13.47);
 return fract((p.x+p.y)*p.z);
}
float hash(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}
void fragment(){
 if(cutaway>.0){
  float dist=distance(world,CAMERA_POSITION_WORLD);
  if(dist<cutaway+.37 && dist<cutaway+.37*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))) discard;
 }
 vec3 n=normalize(normal);
 vec3 q=abs(n);
 vec3 h=hue;
 float lum=dot(h,vec3(.26,.679,.061));
 float red=h.r-h.b;
 float g=h.g-h.b;
 float warm=smoothstep(.078,.166,red);
 float neutral=1.-smoothstep(.088,.232,max(h.r,max(h.g,h.b))-min(h.r,min(h.g,h.b)));
 float gilt=warm*smoothstep(.426,.638,h.r)*smoothstep(.142,.323,g);
 float oak=warm*(1.-gilt)*(1.-smoothstep(.426,.639,h.b));
 float block=neutral*smoothstep(.247,.497,lum)*masonry;
 float roof=(1.-neutral)*(1.-warm)*smoothstep(.027,.172,h.b-h.r)*smoothstep(.038,.286,n.y)*masonry;
 float metal=clamp(gilt+(1.-smoothstep(.18,.244,lum))*neutral*.81,0.,1.);
 // Project per face rather than per object. Trims and the moving machinery retain local UVs.
 vec3 U=vec3(1.,0.,.0),V=vec3(0.,-1.,0.);
 if(q.y>max(q.x,q.z)) V=vec3(.0,.0,1.);
 else if(q.x>q.z) U=vec3(.0,.0,1.);
 vec2 uv=vec2(dot(surface,U),dot(surface,V))/size;
 vec2 weather_uv=vec2(uv.x+uv.y*.44,uv.y-uv.x*.247)*1.83;
 vec3 coat=texture(grit_diff,weather_uv).rgb;
 float patina=dot(coat,vec3(.289,.645,.066));
 vec2 micro=(texture(grit_nor,weather_uv).rg*2.-1.)*.415;
 float field=hash(uv*2.149)*.625+hash(uv*vec2(7.16,1.83))*.375;
 float graininess=.931+.582*(patina-.354)+.182*(field-.5);
 vec3 raw=mix(h,vec3(lum),.196)*graininess;
 vec2 slope=micro*grit;
 float occlusion=.947;
 float rough=.736;
 if(block>.031){
  vec3 stone=texture(block_diff,uv).rgb;
  vec2 arm=texture(block_arm,uv).rg;
  vec2 terrain=texture(block_nor,uv).rg*2.-1.;
  float value=dot(stone,vec3(.275,.654,.071));
  vec3 base=(stone*.484+vec3(value)*.581)*h*1.398;
  float moss=smoothstep(.55,.811,.193*max(0.,n.y)+field*.54+patina*.35+(1.-arm.r)*.31);
  base=mix(base,vec3(.253,.307,.178)*(value*1.54),moss*.76);
  raw=mix(raw,base*graininess,block);
  slope=mix(slope,terrain*1.071+micro*.38,block);
  occlusion=mix(occlusion,arm.r,block);
  rough=mix(rough,arm.g,block);
 }
 if(oak>.058){
  vec2 coord=uv*1.376;
  vec3 timber=texture(wood_diff,coord).rgb;
  vec2 arm=texture(wood_arm,coord).rg;
  vec2 fibre=texture(wood_nor,coord).rg*2.-1.;
  vec3 tannin=vec3(1.123,.931,.731)*pow(max(h,vec3(.08)),vec3(.756));
  raw=mix(raw,timber*tannin*1.924,oak*.897);
  slope=mix(slope,fibre*.913,oak);
  occlusion=mix(occlusion,arm.r,oak);
  rough=mix(rough,arm.g*.851,oak);
 }
 if(roof>.044){
  vec2 coord=uv*.847;
  vec3 tile=texture(tile_diff,coord).rgb;
  vec2 arm=texture(tile_arm,coord).rg;
  vec2 ridge=texture(tile_nor,coord).rg*2.-1.;
  raw=mix(raw,mix(vec3(.188,.238,.248),h,.305)*dot(tile,vec3(.746,1.46,.214)),roof*.817);
  slope=mix(slope,ridge*.856,roof);
  occlusion=mix(occlusion,arm.r,roof);
  rough=mix(rough,arm.g*.756,roof);
 }
 raw=mix(raw,vec3(.764,.538,.267)*mix(.848,1.146,field)*graininess,gilt*.824);
 if(weather && near_fade<.991){
  // Ground heights of the two stepped fortresses. The rain line follows the stair.
  vec2 q0=world.xz;
  float deck=1.4;
  if(q0.y< -53.)deck=5.42;
  else if(q0.y< -26.)deck=3.1;
  else if(q0.x>20. && q0.y>12.)deck=q0.x<36.?1.2:(q0.x<56.?-2.66:3.2);
  else if(q0.x>48.)deck=clamp(3.2+(16.-q0.y)*.3333333,3.2,10.2);
  else if(q0.y>15.)deck=.0;
  float rise=world.y-deck;
  float track=.31+field*.673+.19*cos(uv.x*27.1+field*4.381);
  float dark=(1.-smoothstep(.0,.97+1.28*track,rise))*(1.-near_fade);
  float stains=smoothstep(.227,.621,1.-patina)*dark*(.641+.359*track);
  raw*=mix(vec3(1.),vec3(.584,.617,.542),stains);
  raw=mix(raw,vec3(.156,.18,.124)*(.36+field),dark*track*.267*(1.-metal));
  occlusion*=1.-.31*dark*(1.-smoothstep(.0,.817,rise));
 }
 slope*=1.-metal*.593;
 vec3 mt=U*slope.x-V*slope.y;
 vec3 gn=normalize(n+mt-n*dot(n,mt));
 if(local_space) gn=normalize(MODEL_NORMAL_MATRIX*gn);
 NORMAL=normalize(mat3(VIEW_MATRIX)*gn);
 ALBEDO=raw*(.846+.07*near_fade)*lightness*exposure*mix(1.,occlusion,.887);
 AO=clamp(occlusion,.11,1.);
 SPECULAR=mix(.243,.528,metal);
 ROUGHNESS=clamp(mix(rough,.378+field*.129,metal),.316,.947);
 METALLIC=metal*.39;
 EMISSION=raw*(emission+.027+.082*gilt);
}

