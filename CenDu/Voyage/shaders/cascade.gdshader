shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform float clock=0.;
varying vec3 p;
varying vec3 n;
varying vec4 jet;
varying vec2 sheet;
float hash(vec2 x){
 vec3 a=fract(x.xyx*vec3(.107,.127,.171));
 a+=dot(a,a.yzx+17.89);
 return fract((a.x+a.y)*a.z);
}
float noise(vec2 p0){
 vec2 i=floor(p0);
 vec2 t=fract(p0);
 t=t*t*(3.-2.*t);
 return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
void vertex(){
 jet=COLOR;
 sheet=UV;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float phase=jet.g*36.38+jet.r*6.167;
 if(jet.b>.6){
  sheet=sign(UV);
  float w=sin(clock*.827+phase);
  vec3 centre=VERTEX+vec3(.216*w,.361*sin(clock*1.14+phase),.361*w);
  vec3 across=INV_VIEW_MATRIX[0].xyz;
  vec3 top=INV_VIEW_MATRIX[1].xyz;
  VERTEX=centre+(across*UV.x+top*UV.y)*(.867+.167*w);
 }else{
  float tremor=sin(clock*3.743+phase-UV.y*7.472);
  vec3 lateral=cross(NORMAL,vec3(.0,1.,.0));
  float fall=smoothstep(.011,.349,jet.a);
  VERTEX+=lateral*(.044*tremor+.043*sin(7.311*UV.y-clock*2.061))*fall;
 }
}
void fragment(){
 vec3 col;
 float alpha;
 float seed=jet.g*18.93;
 float f=smoothstep(-25.,-9.,p.y);
 if(jet.b>.6){
  // Wind spreads a fine haze around the lip and at the first ledge.
  float r=dot(sheet,sheet);
  float plume=noise(sheet*2.44+vec2(seed+clock*.371,clock*.717));
  float puff=noise(sheet*5.61+vec2(clock*.473,seed-clock*.311));
  float mass=(1.-smoothstep(.04,.966,r))*(.497*plume+.503*puff);
  alpha=mass*jet.r*.571*f;
  col=mix(vec3(.624,.768,.776),vec3(.957,.996,.994),plume);
 }else{
  float time=sheet.y-clock;
  float stream=sheet.x;
  bool fine=jet.b>.18;
  float edge=smoothstep(.0,fine?.361:.044,min(stream,1.-stream));
  vec2 q=vec2(stream*(fine?5.114:16.369)+seed,time*3.403);
  float wave=noise(q*.412+vec2(time*.176,seed));
  float white=noise(q+vec2(wave*.834,seed));
  float pearl=noise(q*vec2(2.711,2.873)+white*.567);
  float crest=1.-smoothstep(.0,.173,abs(sheet.y-.136));
  float spray=noise(vec2(q.x*5.338+wave*.73,q.y*4.132+white*.633));
  float foam=clamp(.471*white+.243*pearl+.206*wave+.15*crest+.247*spray,.0,1.);
  float taper=smoothstep(-.16,.0,sheet.y);
  float rough=smoothstep(.017,.094,jet.a);
  float glint=smoothstep(.607,.843,pearl)*(.47+.426*crest);
  float view=abs(dot(n,normalize(CAMERA_POSITION_WORLD-p)));
  float light=clamp(foam+.176*glint-.127*view+.127*rough,.0,1.);
  col=mix(vec3(.267,.482,.526),vec3(.869,.948,.957),light);
  col+=vec3(.115,.102,.082)*glint+vec3(.063)*(spray-.5);
  alpha=(.127+.909*foam+.078*(spray-.531))*f*edge*taper;
  if(fine)alpha*=smoothstep(.251,.814,white)*.893;
  else alpha*=.637+.344*jet.r+.173*crest;
 }
 ALBEDO=col;ALPHA=clamp(alpha,.0,.974);
}

