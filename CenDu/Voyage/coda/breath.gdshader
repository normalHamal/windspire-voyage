// The same seamless field supplies the tea steam and the cloud deck.
// The phase is explicit. Absolute seeking never advances a particle system.
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,blend_mix,depth_draw_never;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform float phase=.0;
uniform int mode=0;
uniform bool night=false;
uniform float alpha=.84;
varying vec3 local_mark;
void vertex(){
 vec3 centre=MODEL_MATRIX[3].xyz;
 vec3 up=vec3(.0,1.,.0);
 vec3 right=normalize(INV_VIEW_MATRIX[0].xyz);
 float width=length(MODEL_MATRIX[0].xyz);
 float height=length(MODEL_MATRIX[1].xyz);
 float seed=dot(centre.xz,vec2(14.6,11.24));
 local_mark=vec3(seed,width,height);
 float cycle=6.2831853*phase;
 if(mode==1){
  centre.x+=.181*width*sin(seed+cycle);
  up=normalize(INV_VIEW_MATRIX[1].xyz);
 }
 if(mode==2){
  up=normalize(INV_VIEW_MATRIX[1].xyz);
 }
 vec3 point=centre+VERTEX.x*width*right+VERTEX.y*height*up;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}
void fragment(){
 vec2 p=vec2(UV.x,1.-UV.y);
 float seed=local_mark.x;
 float cycle=6.2831853*phase;
 vec3 rgb=vec3(.995,.919,.786);
 float mask=.0;
 if(mode==0){
  float v=p.y;
  float a=smoothstep(.0,.11,v)*(1.-smoothstep(.34,.973,v));
  vec2 f=texture(weather,p*vec2(.32,.548)+vec2(fract(seed),seed*.48-3.*phase)).rg;
  vec2 g=texture(weather,p*vec2(.92,1.13)+vec2(seed*.1,seed*.73-4.*phase)).rg;
  float centre=.472+(.103*sin(9.*v-cycle*3.+seed)+.054*sin(11.*v+seed*1.79+cycle))*v;
  float width=.059+.184*v;
  float x=p.x-centre+(.061+.276*v)*(f.r-.5);
  float veil=exp(-pow(abs(x)/(width+.003),1.66));
  float rough=mix(f.x,g.x,.272);
  mask=a*veil*smoothstep(.214,.87,rough)*(.621+.379*f.y)*alpha;
  rgb=mix(vec3(.819,.929,1.),vec3(1.,.793,.565),night?.645:.261);
 }else if(mode==1){
  vec2 q=p*2.-1.;
  vec2 tex=p*vec2(.618,.282)+vec2(.041*seed+phase,.273*seed);
  vec2 fine=texture(weather,tex).rg;
  vec2 pair=texture(weather,tex*2.+vec2(.01723*seed,phase)).rg;
  q.y+=.618*(fine.x-.51)+.396*(pair.x-.521);
  float roll=(1.-smoothstep(.023,1.,length(q)));
  float rim=.58*pair.x+.42*fine.y;
  mask=roll*(.148+.793*smoothstep(.156,.836,rim))*alpha;
  rgb=mix(vec3(.122,.209,.31),vec3(.531,.681,.756),clamp(.367+.17*q.y+.367*rim,.0,1.));
  if(!night)rgb=mix(vec3(.738,.674,.571),vec3(1.,.926,.829),clamp(.4+.51*rim,.0,1.));
 }else{
  vec2 q=p*2.-1.;
  float r=dot(q,q);
  mask=exp(-5.95*r)*(1.-smoothstep(.68,1.,r))*alpha;
  rgb=vec3(1.31,.696,.219);
 }
 ALPHA=clamp(mask,0.,.786);
 ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.0)),vec3(2.2));
}

