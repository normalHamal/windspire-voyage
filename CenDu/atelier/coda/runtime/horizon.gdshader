shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform vec3 sun = vec3(-.32,.127,-1.);
uniform bool night=false;
uniform float phase=0.;
varying vec3 sky_ray;
void vertex(){
 sky_ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
float hash(vec2 site){
 vec3 q=fract(vec3(site.xyx)*vec3(.1173,.0982,.087));
 q+=dot(q,q.yzx+31.32);
 return fract((q.x+q.z)*q.y);
}
void fragment(){
 vec3 d=normalize(sky_ray);
 float h=clamp(d.y,.0,1.);
 float cycle=6.2831853*phase;
 vec3 light=normalize(sun);
 float separation=length(d-light);
 float zenith=pow(h,.581);
 vec2 dome=.351*d.xz/(.277+h);
 vec2 wind=vec2(sin(cycle),cos(cycle));
 vec2 a=texture(weather,dome*.417+.0181*wind).rg;
 vec2 b=texture(weather,dome*vec2(.689,1.568)+.363+.024*wind.yx).rg;
 vec2 c=texture(weather,dome*vec2(2.047,5.83)+.533+.045*wind).rg;
 float height=a.x*.543+a.y*.114+b.x*.246+b.y*.044+c.x*.053;
 float coverage=smoothstep(.488,.642,height);
 float ragged=.151*(a.y-.307)+.233*(b.y-.413)+.206*(c.y-.41);
 float haze=smoothstep(-.01,.123,d.y)*(1.-smoothstep(.578,.922,d.y));
 float cirrus=smoothstep(.564,.726,b.x*.44+c.x*.297+c.y*.259);
 vec3 result;
 if(!night){
  vec3 base=mix(vec3(.987,.736,.482),vec3(.249,.468,.604),smoothstep(.012,.882,zenith));
  float halo=exp(-3.37*separation);
  float rose=smoothstep(.075,.268,h)*(1.-smoothstep(.263,.593,h));
  base+=rose*vec3(.072,-.025,.021);
  base+=halo*vec3(.166,.185,.152);
  vec3 underside=mix(vec3(.774,.592,.592),vec3(.53,.493,.558),smoothstep(.057,.405,h));
  float lip=1.-smoothstep(.545,.648,height);
  vec3 rim=mix(vec3(1.,.749,.578),vec3(1.13,.975,.746),halo);
  vec3 cloud=mix(underside,rim,.553*lip+halo*.361);
  cloud+=vec3(ragged*.431);
  result=mix(base,cloud,coverage*haze*.89);
  result=mix(result,vec3(1.,.857,.666),haze*cirrus*.215);
  result+=vec3(1.,.815,.452)*.753*exp(-19.*separation);
  float disc=1.-smoothstep(.0245,.0267,separation);
  result+=vec3(1.75,1.524,.893)*disc;
  float dusty=exp(-9.52*abs(d.y));
  result=mix(result,vec3(1.,.824,.702),dusty*.28);
 }else{
  result=mix(vec3(.342,.461,.573),vec3(.022,.047,.097),smoothstep(.01,.887,zenith));
  vec2 atlas=vec2(atan(d.x,-d.z),d.y)*182.;
  vec2 site=floor(atlas);
  vec2 tile=fract(atlas);
  float seed=hash(site);
  float dot_light=length(tile-vec2(.23+.54*hash(site+.34),.19+.61*hash(site+1.291)));
  float flare=smoothstep(.973,.999,seed)*exp(-113.*dot_light*dot_light);
  float blink=.882+.118*cos(2.*cycle+seed*749.);
  result+=vec3(.936,.874,.724)*blink*flare*smoothstep(.036,.374,h);
  float halo=exp(-6.66*separation);
  result+=vec3(.339,.431,.592)*halo;
  vec3 cloud=mix(vec3(.101,.151,.225),vec3(.463,.561,.648),halo+ragged*.42);
  result=mix(result,cloud,coverage*haze*.942);
  float moon=1.-smoothstep(.0179,.0197,separation);
  result+=vec3(.851,.921,1.06)*moon;
  result=mix(result,vec3(.481,.379,.461),exp(-16.*abs(d.y))*.47);
 }
 ALBEDO=OUTPUT_IS_SRGB?result:pow(max(result,vec3(0.)),vec3(2.2));
}

