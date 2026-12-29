shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int stock=0;
uniform vec3 dark:source_color = vec3(.124,.057,.029);
uniform vec3 high:source_color = vec3(.392,.214,.103);
varying vec3 here;
float hash21(vec2 c){
 vec3 p=fract(c.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+19.19);
 return fract((p.x+p.y)*p.z);
}
float n(vec2 c){
 vec2 i=floor(c);vec2 b=fract(c);
 b=b*b*(3.-2.*b);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),b.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),b.x),b.y);
}
void vertex(){
 here=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=here.xz;
 float w=n(p*vec2(14.,8.));
 float o=n(p*vec2(9.,17.)+vec2(18.,17.));
 float scuff=hash21(floor(p*2210.));
 float fine=0.;
 float lightness=.0;
 if(stock==0){
  // Elliptic grain with irregular annual bands, broken pores and hairline checks.
  float dist=length((p-vec2(.132,-.067))*vec2(8.,16.));
  float bend=sin(p.x*13.17+.61*n(p*20.))*.003+.0018*o+.0008*n(p*vec2(11.,71.))+.009*exp(-dist*dist);
  vec2 u=vec2(p.x+o*.04,p.y+bend+w*.0107);
  float q=n(u*vec2(27.,990.))-.5;
  float ring=.5+.5*sin(u.y*819.+n(u*vec2(4.,82.))*13.);
  float vein=n(u*vec2(23.,694.));
  fine=q*.67+scuff*.14+vein*.34;
  lightness=.14+.233*w+.218*o+q*.27+.143*pow(ring,3.)+.224*vein+.063*scuff;
  lightness-=.3*smoothstep(.845,.953,n(u*vec2(53.,1454.)));
  lightness-=.19*pow(abs(sin(u.y*329.)),34.)*(.2+.75*w);
  ROUGHNESS=.414+.113*w+.16*q;
  SPECULAR=.312;
 }else{
  vec2 cloth=p*vec2(961.,1191.);
  vec2 threads=.5+.5*sin(cloth*6.283+o*3.12);
  fine=threads.x*threads.y;
  float brocade=pow(abs(cos(p.x*135.3+p.y*114.)*cos(p.x*135.3-p.y*114.)),5.);
  lightness=.142+.242*o+.146*scuff+.312*fine+brocade*.188;
  ROUGHNESS=.843;
  SPECULAR=.167;
 }
 vec2 fall=here.xz-vec2(.01,.007);
 float window=clamp(1.03-2.53*dot(fall,fall),.472,1.);
 vec3 c=mix(dark,high,clamp(lightness,.0,1.));
 ALBEDO=c*window;
 vec2 relief=vec2(dFdx(fine),dFdy(fine));
 NORMAL=normalize(NORMAL+vec3(-relief*.146,.0));
}
