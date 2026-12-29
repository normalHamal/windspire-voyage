// One surface, with metal and roughness stored in the spare colour byte.
// Vertex colour already includes offline contact. Texture coordinates for
// the fine hammering live on the object, even while turning or stamping.
shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D temper : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float dye : hint_range(0.,1.)=.0;
varying vec3 item;
varying vec3 tint;
varying vec3 chart;
varying vec2 finish;
varying float relief_scale;

void vertex(){
 item=VERTEX*1000.;
 relief_scale=length(MODEL_MATRIX[0].xyz);
 vec3 norm=abs(NORMAL);
 vec3 ratio=norm*norm;
 ratio*=ratio;
 chart=ratio/max(.01,ratio.x+ratio.y+ratio.z);
 float code=floor(COLOR.a*255.+.5);
 finish=vec2(mod(code,16.),floor(code/16.))/15.;
 tint=COLOR.rgb;
 if(OUTPUT_IS_SRGB){
  vec3 hi=1.055*pow(max(vec3(.0),tint),vec3(.416666667))-.055;
  tint=mix(tint*12.92,hi,step(vec3(.0031308),tint));
 }
}
vec3 pigment(vec3 c){
 if(OUTPUT_IS_SRGB)return c;
 return pow(max(c,vec3(.0)),vec3(2.2));
}
void fragment(){
 vec3 p=item*.0674;
 vec3 g=chart.x*texture(temper,p.zy).rgb+chart.y*texture(temper,p.xz).rgb+chart.z*texture(temper,p.xy).rgb;
 float metal=finish.x;
 float rough=finish.y;
 float contact=1.-smoothstep(.012,.141,item.y+26.);
 float stain=contact*clamp(dye*(1.12-.135*g.r)+.078*pow(1.-g.b,3.),.0,1.);
 vec3 red=pigment(vec3(.566,.112,.072)*(.811+.349*g.b));
 float age=(g.b-.5)*.1;
 float brace=mix(.183,.41,metal);
 vec3 c=tint*(1.+(g.r-.864)*brace+age);
 float gray=dot(c,vec3(.274,.615,.111));
 c=mix(c,gray*vec3(1.06,.973,.908),.093);
 c*=1.-.105*smoothstep(.383,.93,gray);
 float ceramic=(1.-smoothstep(.086,.56,metal))*(1.-smoothstep(.24,.42,rough));
 ALBEDO=mix(c,red,stain);
 EMISSION=pigment(vec3(.045,.018,.012))*stain;
 METALLIC=mix(metal,.083,stain);
 ROUGHNESS=mix(clamp(rough+.158*(g.g-.48)+.093*(.48-g.b),.224,.726),.386,stain);
 SPECULAR=mix(.377,.474,metal);
 // Surface-gradient microrelief in view metres. Derivatives remove the
 // need for an interpolated tangent and keep all three projections smooth.
 float h=(g.g-.488)*relief_scale*mix(.0000051,.0000136,metal)*mix(1.,.641,ceramic);
 vec3 u=dFdx(VERTEX);
 vec3 v=dFdy(VERTEX);
 vec3 n=normalize(NORMAL);
 vec3 a=cross(v,n);
 vec3 b=cross(n,u);
 float det=dot(a,u);
 vec3 grad=(a*dFdx(h)+b*dFdy(h))*sign(det)/max(1.e-14,abs(det));
 NORMAL=normalize(n-grad);
}

