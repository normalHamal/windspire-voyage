shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// All organs share one opaque surface. UV.y = class*2 + along, RGB is a
// local sRGB pigment swatch, alpha is continuous wind influence, not coverage.
uniform float cycle=0.;
uniform float strength=0.;
uniform bool roadside=false;
// Gallery only. Scale after the highlight roll-off, before display conversion.
uniform float study_gain:hint_range(.5,1.5,.01)=1.;
uniform int flower=0;
varying flat float organ;
varying float along;
varying vec3 point;
varying flat vec3 undertone;
vec3 swatch(vec3 c){
 c=max(c,vec3(0.));
 return OUTPUT_IS_SRGB?c:mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));
}
float speck(vec2 xy){
 vec3 k=fract(vec3(xy.xyx)*vec3(.1031,.1030,.0973));
 k+=dot(k,k.yzx+33.33);
 return fract((k.x+k.y)*k.z);
}
void vertex(){
 point=VERTEX;
 organ=round(UV.y*.5-.25);
 along=clamp(UV.y-2.*organ,.0,1.);
 float phase=roadside?dot(MODEL_MATRIX[3].xz,vec2(.743,.361)):.0;
 float t=cycle+phase;
 float a=sin(t+dot(VERTEX,vec3(.674,.791,.377)));
 float b=sin(t*2.+dot(VERTEX,vec3(-.493,1.34,.705)));
 float c=sin(t*5.+dot(VERTEX,vec3(1.021,4.892,-1.418)));
 vec3 wind=vec3(.064*a-.008*b+.009*c,.007*b+.002*c,.021*a+.014*b-.003*c);
 VERTEX+=wind*(strength*COLOR.a);
 // Ducked behind a bed and looking up, the third-person lens can meet a
 // leaf at eye level. Ease only those foreground stems out of each view.
 if(roadside){ // low lens
  vec3 eye=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
  float distance_xz=length(eye.xz);
  float pitch=-INV_VIEW_MATRIX[2].y;
  if(distance_xz<2.24 && pitch>.039){
   float scale=length(MODEL_MATRIX[1].xyz);
   float crown=1.087*scale;
   float low=max(.055,eye.y-.047);
   float top=mix(low,.974,smoothstep(.0,4.07,distance_xz-.41*scale));
   float across=abs(dot(INV_VIEW_MATRIX[0].xyz,eye));
   float strength_x=1.-smoothstep(.289*scale+.117,.701*scale+.23,across);
   float close=1.-smoothstep(1.245,2.24,distance_xz);
   float upright=smoothstep(.039,.167,pitch)*smoothstep(.0,.117,crown-top);
   VERTEX*=1.-close*upright*strength_x*clamp(1.-top/crown,.0,.948);
  }
 }
 float season=roadside?sin(phase*4.776):.0;
 undertone=vec3(1.+.111*season,1.+.025*season,1.-.061*season);
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 int mode=int(organ+.16);
 float t=along;
 float x=abs(UV.x*2.-1.);
 float near_by=roadside?1.-smoothstep(3.,11.,-VERTEX.z):1.;
 float grain=.5;
 if(near_by>.01){
  vec2 grain_at=(point.xz+vec2(.431,1.459)*point.y)*2032.;
  grain=mix(.5,speck(floor(grain_at)),near_by);
 }
 vec3 paint=COLOR.rgb*undertone;
 float transmissive=.0;
 float shine=.214;
 float rough=.692;
 float glow=.0;
 float rim=1.-abs(dot(NORMAL,VIEW));
 if(mode==1||mode==2){
  // Oblique branching veins on leaves and fine fluting on the corolla.
  float ribs=mode==1?49.*t-12.*x+sin(x*4.+t*7.):33.*x+5.24*sin(3.*t+x);
  float frequency=length(vec2(dFdx(ribs),dFdy(ribs)));
  float level=near_by*(1.-smoothstep(.44,2.47,frequency));
  float ridge=pow(.5+.5*cos(ribs),9.);
  float fold=mode==1?.15:.064;
  float vein=(ridge-.19)*fold+(1.-smoothstep(0.,.051,x))*(mode==1?.137:.043);
  float edge=mode==1?.061:.037;
  float shine_rim=pow(rim,3.);
  paint*=1.+level*(vein+edge*smoothstep(.792,1.,x))+.062*shine_rim;
  if(!FRONT_FACING)paint*=mode==1?vec3(.861,.923,.947):vec3(.963,.937,.96);
  transmissive=mode==1?.219:.343;
  rough=mode==1?.536:.694;
  shine=mode==1?.353:.194;
  glow=mode==1?.018:.062;
 }else if(mode==3){
  rough=.487;shine=.259;transmissive=.127;
 }else if(mode==4){
  rough=.416;shine=.319;glow=.148;
 }else if(mode==5){
  rough=.448;shine=.293;transmissive=.261;glow=.082;
 }else if(mode==6){
  float ring=pow(rim,2.3);
  paint=mix(paint,vec3(.81,.97,1.),.66*ring);
  rough=.107;shine=.774;glow=.144*ring;
 }else if(mode==7||mode==9){
  paint*=1.+(grain-.588)*.076;
  rough=.936;shine=.16;
 }else if(mode==8){
  rough=.374;shine=.267;transmissive=.187;glow=.124+.137*t;
 }else{
  float grain_a=.94+.06*cos(UV.x*31.416+1.218*t);
  paint*=mix(1.,grain_a,near_by);
  rough=.679;shine=.233;
 }
 paint*=1.+.041*(grain-.5);
 if(roadside){
  if(mode==1)glow=.075;
  if(mode==2)glow=.133;
  if(mode==4)glow=.194;
  if(mode==5)glow=.27;
  if(mode==7||mode==9)paint*=.87+.13*smoothstep(.003,.027,point.y);
 }
 if(!roadside){
  // The gallery has a warm key, a cool fill and two rim sources. In
  // compatibility mode their sum can clip the white petals and gold pollen.
  // A luminance shoulder preserves colour separation and fine fluting.
  float peak=max(max(paint.r,paint.g),paint.b);
  float papery=min(min(paint.r,paint.g),paint.b);
  float brightness=smoothstep(.347,1.037,peak);
  float white=smoothstep(.31,.961,papery);
  float veil=.901-.169*brightness-.139*white;
  if(mode==2)veil*=.964;
  paint*=study_gain*veil;
  transmissive*=.621;
  shine*=.852;
  if(mode==2 && flower==1){
   paint*=mix(vec3(1.),vec3(.997,1.031,1.147),smoothstep(.32,.84,papery));
  }else if(mode==2 && flower==3){
   float flared=smoothstep(.12,.941,t);
   paint*=mix(vec3(1.,1.052,1.107),vec3(1.076,1.162,1.276),flared);
   transmissive*=1.27;
   glow=.119+.181*flared;
  }
 }
 vec3 hue=swatch(paint);
 ALBEDO=hue;
 ROUGHNESS=clamp(rough+.053*(grain-.54),.062,.978);
 SPECULAR=shine;
 BACKLIGHT=hue*transmissive;
 AO=.703+.297*smoothstep(.009,.263,point.y);
 EMISSION=hue*(glow*(roadside?.779:.563));
}


