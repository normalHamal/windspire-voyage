shader_type spatial;
render_mode cull_disabled;
// Local grain keeps the exposed courses aligned when an island rotates.
// COLOR.a is a material selection, never opacity. Most triangles can share a draw.
uniform sampler2D block_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D block_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D block_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D tile_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tile_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D crag_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D crag_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D crag_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D soil_diff : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 base;
varying vec3 colour;
varying float medium;
varying float depth;
void vertex(){
 p=VERTEX;
 base=NORMAL;
 colour=COLOR.rgb;
 medium=COLOR.a;
 depth=length(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
 if(OUTPUT_IS_SRGB)colour=max(vec3(0.),1.055*pow(colour,vec3(.41666667))-.055);
}
float hash(vec2 s){
 vec3 v=fract(s.xyx*vec3(.1541,.1097,.1451));
 v+=dot(v,v.zxy+13.5723);
 return fract((v.x+v.y)*v.z);
}
float cloud(vec2 s){
 vec2 a=floor(s),f=fract(s);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
float lum(vec3 c){return dot(c,vec3(.259,.622,.119));}
void fragment(){
 vec3 n=normalize(base);
 vec3 axis=abs(n);
 vec3 x=abs(n.y)>.994?vec3(1.,0.,0.):normalize(cross(vec3(0.,1.,0.),n));
 vec3 y=normalize(cross(x,n));
 vec2 uv=vec2(dot(p,x),dot(p,y));
 float brightness=lum(colour);
 vec3 enamel=colour;
 bool tile=medium<.196;
 bool chalk=medium>.197 && medium<.302;
 bool forge=medium>.302 && medium<.377;
 bool ledge=medium>.377 && medium<.472;
 bool brass=medium>.472 && medium<.576;
 bool dirt=medium>.672 && medium<.791;
 bool leaf=medium>.791 && medium<.895;
 if(medium>.94){
  chalk=brightness>.692&&colour.r>.819&&colour.g>.733&&colour.b>.532;
  brass=(colour.r>.867&&colour.g>.575&&colour.b<.417)||(colour.b>colour.r*1.297&&colour.g<.445);
 }
 float fleck=cloud(p.xz*.817+p.y*vec2(.731,.27));
 float wash=cloud(uv*vec2(3.716,.717));
 vec3 albedo=enamel;
 vec3 glow=vec3(0.);
 vec2 perturb=vec2(0.);
 float rough=.761;
 float metal=.0;
 float cavity=1.;
 float factor=.628;
 if(tile){
  vec2 interval=uv*vec2(.292,.326);
  vec3 old=texture(tile_diff,interval).rgb;
  float porous=lum(old);
  albedo=colour*(.151+1.971*porous)*vec3(1.037,1.082,1.117);
  albedo=mix(albedo,old*.652,.178*step(.447,colour.r));
  perturb=texture(tile_nor,interval).rg*2.-1.;
  cavity=clamp(.448+porous*1.384,.566,1.);
  rough=.553+.203*fleck;
  factor=.944;
 }else if(chalk||forge){
  vec2 interval=uv*(forge?vec2(.384,.441):vec2(.292,.37));
  vec3 old=texture(block_diff,interval).rgb;
  vec2 arm=texture(block_arm,interval).rg;
  perturb=texture(block_nor,interval).rg*2.-1.;
  float porous=lum(old);
  float peel=smoothstep(.34,.766,1.-wash*.671-fleck*.314+.377*(1.-arm.r));
  float under=smoothstep(.0,.971,p.y+.037);
  if(forge){
   albedo=colour*(.173+1.618*porous);
   albedo=mix(albedo,vec3(.175,.112,.083),.332*peel);
   cavity=arm.r;
   factor=.961;
  }else{
   albedo=colour*(.553+porous*1.017);
   albedo=mix(albedo,old*vec3(1.091,.943,.874),.139+.459*peel);
   cavity=mix(arm.r,1.,.338);
   factor=.322+.452*peel;
  }
  albedo*=.707+.268*under;
  rough=arm.g;
 }else if(ledge){
  vec2 interval=uv*vec2(.179,.201);
  vec3 stone=texture(crag_diff,interval).rgb;
  vec2 arm=texture(crag_arm,interval).rg;
  perturb=texture(crag_nor,interval).rg*2.-1.;
  float wet=smoothstep(.276,.741,fleck*.63+.37*wash+.147*n.y);
  vec3 body=stone*(.512+colour*.819);
  albedo=mix(body,vec3(.194,.221,.122)*(.53+lum(stone)*1.141),wet*.724);
  cavity=arm.r;
  factor=1.33;
  rough=arm.g;
 }else if(dirt){
  vec3 grain=texture(soil_diff,p.xz*.273).rgb;
  vec3 grit=texture(crag_diff,p.xz*.526).rgb;
  perturb=texture(crag_nor,p.xz*.338).rg*2.-1.;
  float grass=smoothstep(.427,.866,lum(grain)+fleck*.39);
  albedo=colour*(.347+.769*lum(grain)+.693*lum(grit));
  albedo=mix(albedo,grain*(colour*.44+.611),grass*.644);
  factor=.91;
 }else if(medium>.898 && medium<.941){
  vec2 s=p.xz;
  vec2 a=vec2(sin(.83*s.x-.69*TIME),cos(s.y*1.481+.58*TIME));
  vec2 tide=texture(crag_nor,s*.329+a*.035+vec2(.016,.011)*TIME).rg*2.-1.;
  float riffle=cloud(s*.619+a*.079);
  float froth=cloud(s*1.94+tide*.493);
  perturb=tide*.298+a*.071;
  float edge=smoothstep(.444,.864,riffle+froth*.194+.02*a.y);
  float rimwater=pow(1.-abs(dot(NORMAL,VIEW)),2.367);
  albedo=mix(vec3(.087,.173,.181),vec3(.214,.353,.299),edge);
  glow=vec3(.19,.273,.334)*(.174+rimwater)+vec3(.113,.143,.132)*smoothstep(.61,.933,froth);
  rough=.19;
  factor=.371;
 }else if(leaf){
  albedo=colour*(.83+fleck*.204);
  glow=albedo*.091;
 }else if(brass){
  vec2 interval=uv*vec2(.738,.476);
  vec3 patina=texture(crag_diff,interval).rgb;
  albedo=colour*(.611+.889*lum(patina));
  albedo=mix(albedo,vec3(.139,.253,.223),.429*smoothstep(.526,.901,fleck*.513+wash*.487));
  metal=.447;
  rough=.343+.339*fleck;
  perturb=texture(crag_nor,interval).rg*2.-1.;
  factor=.187;
 }else{
  vec2 grain=uv*vec2(.544,.618);
  vec3 board=texture(wood_diff,grain).rgb;
  perturb=texture(wood_nor,grain).rg*2.-1.;
  float porous=lum(board);
  albedo=colour*(.409+2.079*porous);
  albedo=mix(albedo,board*vec3(1.129,.928,.719),.139);
  factor=.733;
  rough=.708;
 }
 float ao=(.819+.158*smoothstep(.0,.898,p.y+.106));
 if(p.y<0.)ao=mix(ao,.481,smoothstep(.0,12.,-p.y));
 float haze=smoothstep(31.,89.,depth);
 ALBEDO=albedo*ao*(.858+.158*fleck+.078*wash)*mix(vec3(1.),vec3(.919,.982,1.033),haze);
 EMISSION=glow;
 vec3 detail=(perturb.x*x+perturb.y*y)*factor;
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*normalize(n+detail));
 ROUGHNESS=clamp(rough,.185,.968);
 METALLIC=metal;
 AO=cavity;
 SPECULAR=.294+.386*metal;
}

