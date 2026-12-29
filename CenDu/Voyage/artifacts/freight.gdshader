shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Pine with the long fibres aligned to each sawn piece. A blackened
// iron finish, overhand knots and a shipping docket distinguish supplies.
uniform sampler2D wood_diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_arm:filter_linear_mipmap,repeat_enable;
varying vec3 pos;
varying vec3 normal;
varying vec3 traits;
varying flat float kind;
varying flat float resolution;
varying flat float tint;
vec3 in_scene(vec3 v){
 return OUTPUT_IS_SRGB?v:pow(max(v,vec3(.0)),vec3(2.2));
}
void vertex(){
 normal=NORMAL;pos=VERTEX;
 kind=round(15.*COLOR.r);
 traits=COLOR.gba;
 if(COLOR.b>.947){
  kind+=16.;
  vec3 d=abs(NORMAL);
  traits.g=.139+1.41*(1.057-max(d.x,max(d.y,d.z)));
 }
 tint=fract(dot(MODEL_MATRIX[3].xz,vec2(.471,.359))+.32);
 resolution=1.-smoothstep(9.72,19.,length(MODELVIEW_MATRIX[3].xyz));
}
void fragment(){
 vec3 n=normalize(normal);
 vec3 d=abs(n);
 vec3 x=vec3(1.,0.,0.);
 vec3 y=vec3(0.,-1.,0.);
 if(d.x>d.y&&d.x>d.z)x=vec3(0.,0.,1.);
 else if(d.y>d.z)y=vec3(0.,0.,1.);
 vec2 s=vec2(dot(x,pos),dot(y,pos))*.941+vec2(.834,.743)+tint*vec2(.11,.35);
 if(kind==6.)s=UV+vec2(.517,.163)+vec2(.143,.172)*tint;
 float noise=.279;
 vec2 slope=vec2(.0);
 vec3 arm=vec3(1.,.637,.0);
 if(resolution>.001){
  if(kind==6.){
   noise=dot(texture(wood_diff,s).rgb,vec3(.33,.463,.207));
   slope=texture(wood_nor_gl,s).rg*2.-1.;
   arm=texture(wood_arm,s).rgb;
  }else{
   noise=dot(texture(salt_diff,s).rgb,vec3(.33,.463,.207));
   slope=texture(salt_nor_gl,s).rg*2.-1.;
   arm=texture(salt_arm,s).rgb;
  }
  noise=mix(.279,noise*(OUTPUT_IS_SRGB?1.:3.461),resolution);
 }
 float grain=clamp(.758+.832*noise,.69,1.26);
 float ao=traits.r;
 float edge=smoothstep(.213,.819,traits.g);
 float fade=traits.b;
 float patina=smoothstep(.52,.883,.63*arm.g+.352*noise+.182*fade-.298*edge);
 float dust=1.-smoothstep(.06,.36,pos.y);
 vec3 c=vec3(.151,.142,.139);
 float metallic=.661;
 float rough=.691;
 float depth=.239;
 float spec=.347;
 if(kind==6.){
  float gleam=clamp(1.537*noise+.187*fade,.0,1.);
  c=mix(vec3(.269,.151,.08),vec3(.684,.456,.237),gleam);
  c*=.913+.129*tint;
  c=mix(c,vec3(.57,.461,.324),.133*patina);
  c+=edge*vec3(.134,.108,.082);
  c*=1.-.19*dust;
  depth=.628;metallic=.0;rough=.671;spec=.261;
 }else if(kind==16.){
  // UV.x winds around the line, UV.y is the distance along its path.
  float t=UV.x*3.+UV.y*18.168;
  float w=1.-smoothstep(.22,.542,fwidth(t));
  float twine=cos(t*6.28318)*w;
  float fiber=sin(t*25.132)*(1.-smoothstep(.082,.211,fwidth(t)));
  c=vec3(.734,.543,.318)*(.979+.217*twine+.067*fiber);
  c=mix(c,vec3(.467,.291,.163),.497*patina);
  slope+=twine*vec2(.21,-.35)+fiber*.158;
  rough=.844;metallic=.0;spec=.207;depth=.589;
 }else if(kind==18.||kind==8.||kind==13.){
  c=mix(vec3(.864,.78,.581),vec3(.487,.329,.194),.37*patina);
  rough=.825;metallic=.0;spec=.204;depth=.166;
 }else if(kind==11.){
  c=vec3(.49,.088,.051);
  rough=.471;metallic=.084;depth=.128;
 }else if(kind==10.){
  c=vec3(.247,.109,.051);
  rough=.627;metallic=.0;depth=.224;
 }else if(kind==1.){
  c=vec3(.384,.383,.369)+edge*.071;
  c=mix(c,vec3(.36,.204,.129),.452*patina);
  rough=.431;metallic=.784;
 }else if(kind==0.){
  c=mix(vec3(.174,.192,.204),vec3(.354,.173,.105),.591*patina);
  c+=edge*vec3(.088,.066,.046);
  rough=.548;
 }
 ALBEDO=in_scene(c)*ao*grain*(.93+.147*fade);
 ROUGHNESS=clamp(rough+resolution*(arm.g-.58)*.219,.244,.98);
 AO=clamp(arm.r*ao,.278,1.);
 METALLIC=metallic;
 SPECULAR=spec;
 vec3 offset=x*slope.x-y*slope.y;
 vec3 perturbed=normalize(n+(offset-n*dot(offset,n))*depth*resolution);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*perturbed);
}
