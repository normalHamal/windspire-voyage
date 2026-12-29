shader_type sky;
uniform vec3 zenith : source_color=vec3(.09,.221,.378);
uniform vec3 air : source_color=vec3(.369,.573,.72);
uniform vec3 mist : source_color=vec3(.914,.883,.773);
uniform vec3 sun_dir=vec3(.691,.479,.51);
uniform float clock=0.;
uniform float starlight=0.;
float hash(vec2 p){
 vec3 a=fract(p.xyx*vec3(.107,.123,.113));
 a+=dot(a,a.yzx+38.749);
 return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
 vec2 i=floor(p),t=fract(p);t=t*t*(3.-2.*t);
 return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
float body(vec2 p){
 mat2 r=mat2(vec2(.881,.473),vec2(-.473,.881));
 float m=noise(p)*.515;
 p=r*p*2.137;
 m+=.252*noise(p);
 p=r*p*2.014;
 m+=.123*noise(p);
 p=r*p*2.179;
 m+=.066*noise(p);
 return m+.044*noise(p*3.18);
}
void sky(){
 vec3 v=EYEDIR;
 vec3 ray=normalize(sun_dir);
 float h=max(0.,v.y);
 float dot0=max(.0,dot(v,ray));
 float distance0=distance(v,ray);
 float dusk=1.-starlight;
 vec3 c=mix(mist,air,smoothstep(-.018,.483,h));
 c=mix(c,zenith,smoothstep(.283,.946,h));
 // Clear air, stacked cirrus and drifting lower cloud banks.
 vec3 halo=vec3(1.,.697,.384)*dusk;
 c+=halo*(.106*pow(dot0,2.14)+.234*pow(dot0,8.7));
 vec2 p=v.xz/max(.097,h+.149);
 vec2 wind=vec2(-.0095,.0049)*clock;
 vec2 e=p*vec2(1.331,1.837)+wind;
 float curvature=body(e*.546+wind*1.982);
 float altitude=smoothstep(-.01,.194,h);
 float cloud=body(e+curvature*1.426);
 float cirrus=body(p*vec2(.877,4.937)+wind*1.986);
 float airglow=pow(dot0,4.21);
 float light_face=body(e+curvature*1.426+vec2(.094,-.059));
 float lit=clamp(.477+4.78*(cloud-light_face)+airglow*.266,0.,1.);
 vec3 cotton=mix(vec3(.513,.609,.653),vec3(.987,.958,.869),lit);
 cotton=mix(cotton,vec3(.364,.446,.517),smoothstep(.491,.887,cloud)*.646);
 cotton+=halo*airglow*.18;
 c=mix(c,cotton,smoothstep(.433,.673,cirrus)*altitude*.276);
 c=mix(c,cotton,smoothstep(.437,.631,cloud)*altitude*.824);
 c+=halo*(.192*exp(-distance0*4.94)+.47*exp(-distance0*14.761));
 c=mix(c,vec3(1.,.984,.833),dusk*(1.-smoothstep(.024,.027,distance0)));
 if(v.y<.0){
  vec2 bed=v.xz/max(.015,-v.y)*1.069+wind;
  float under=body(bed*.817);
  vec3 veil=mix(vec3(.484,.618,.682),vec3(.947,.94,.856),smoothstep(.264,.762,under));
  c=mix(c,veil,smoothstep(.0,.245,-v.y));
 }
 if(starlight>.0){
  vec2 cell=v.xz/max(.03,.18+h)*139.;
  float seed=hash(floor(cell));
  float pin=(1.-smoothstep(.026,.133,length(fract(cell)-.5)))*step(.976,seed)*smoothstep(.024,.297,h);
  c=mix(c,c*vec3(.252,.345,.536),starlight*.731);
  c+=starlight*pin*vec3(1.,.938,.841)*(.764+.198*sin(clock*2.+seed*287.));
 }
 COLOR=c;
}

