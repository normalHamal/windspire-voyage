shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Eight rigid local frames. Number zero is the open escapement above the
// keystone, the remaining seven belong to the successive regions.
uniform vec4 joints[8];
uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
uniform bool detail = true;
uniform float unity = 0.;
varying vec3 pigment;
varying vec3 local_position;
varying float alloy;
varying float awake;

void vertex(){
 float code=round(COLOR.a*255.0);
 int slot=int(floor(code*(1.0/32.0)));
 float mode=mod(code,4.0);
 alloy=floor(mod(code,32.0)*.25);
 vec4 k=joints[slot];
 awake=k.w;
 pigment=COLOR.rgb;
 local_position=VERTEX;
 if(mode>.5){
  float a=mode>1.5 && mode<2.5 ? -1.27*k.z : k.z;
  float cs=cos(a);
  float sn=sin(a);
  mat2 turn=mat2(vec2(cs,sn),vec2(-sn,cs));
  VERTEX.xy=k.xy+turn*(VERTEX.xy-k.xy);
  NORMAL.xy=turn*NORMAL.xy;
 }
}
void fragment(){
 vec3 base=OUTPUT_IS_SRGB ? pow(max(pigment,vec3(.001)),vec3(.45455)) : pigment;
 vec3 glow=vec3(0.);
 float tarnish=.38;
 if(detail){
  vec2 u=local_position.xy*vec2(.79,.52)+local_position.z*vec2(.327,.438);
  vec3 grains=texture(patina,u).rgb;
  tarnish=dot(grains,vec3(.25,.57,.18));
  if(!OUTPUT_IS_SRGB)tarnish=sqrt(max(.001,tarnish));
 }
 float rough=.453;
 float metal=.54;
 float fade=.077;
 if(alloy<.5){
  metal=.04;
  rough=.82;
  fade=.012;
 }else if(alloy<1.5){
  metal=.64;
  rough=.431;
  fade=.017;
 }else if(alloy<2.5){
  metal=.645;
  float wear=smoothstep(.52,.793,tarnish);
  vec3 oxide=OUTPUT_IS_SRGB?vec3(.123,.266,.235):vec3(.011,.058,.042);
  base=mix(base,oxide,wear*.492);
  rough=.318+.321*tarnish;
 }else if(alloy<3.5){
  metal=.47;
  rough=.372+.23*tarnish;
  fade=.066+.523*awake;
 }else if(alloy<4.5){
  metal=.753;
  rough=.227+.149*tarnish;
  fade=.192+awake*.068;
 }else if(alloy<5.5){
  metal=.251;
  rough=.278;
  fade=.056;
 }else{
  rough=.193;
  metal=.117;
  fade=.214+awake*1.537;
 }
 if(alloy>5.5 || (alloy>2.5 && alloy<3.5)){
  vec3 amber=OUTPUT_IS_SRGB?vec3(1.,.642,.305):vec3(1.,.371,.084);
  base=mix(base,amber,clamp(awake*unity,0.,.851));
 }
 base*=.802+.441*tarnish;
 glow=base*fade;
 ALBEDO=base;
 METALLIC=metal;
 SPECULAR=.443;
 ROUGHNESS=rough;
 EMISSION=glow;
}

