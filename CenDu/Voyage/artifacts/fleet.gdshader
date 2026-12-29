shader_type spatial;
// Each ship is one opaque mesh. Coloured cuts are attached to the same
// wind basis as the sail they were sewn into. Wood, rigging, hardware
// and lanterns remain in the rigid boat frame.
uniform sampler2D wood_diff:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D wood_arm:filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_nor_gl:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D salt_arm:filter_linear_mipmap,repeat_enable;

varying vec3 p;
varying vec3 displaced;
varying vec3 nn;
varying vec2 pattern;
varying float kind;
varying float luff;
varying float exposure;
varying float variation;
varying flat float detail;

void vertex(){
 p=VERTEX;
 // Fade the scans across ten metres. Once a ship passes 27 m its
 // shadowless convoy shader path needs no texture fetches.
 detail=1.-smoothstep(17.,27.,length(MODELVIEW_MATRIX[3].xyz));
 nn=NORMAL;
 kind=round(COLOR.r*15.);
 luff=step(.5,COLOR.b);
 pattern=COLOR.ga;
 exposure=mix(COLOR.g,(COLOR.b-.5)*2.,luff);
 variation=COLOR.a;
 if(luff>.5){
  float phase=dot(MODEL_MATRIX[3].xz,vec2(.169,.074));
  float t=TIME*1.512+phase;
  float gust=.744+.237*cos(t*.451);
  // Both coefficients are affine over every face, including the
  // relief panels cut from the same parent triangle.
  vec2 pulse=vec2(sin(t),cos(t));
  float travel=dot(UV,pulse);
  float twist=dot(UV,vec2(pulse.y,-pulse.x));
  VERTEX.z+=gust*(travel*.112+twist*.039);
  VERTEX.y+=gust*(twist*.026+travel*.012);
  VERTEX.x-=gust*travel*.022;
  variation=.493+.342*cos(pattern.x*11.187+pattern.y*7.409);
 }
 displaced=VERTEX;
}
vec3 dye(vec3 tone){
 if(OUTPUT_IS_SRGB)return tone;
 return pow(max(vec3(0.),tone),vec3(2.2));
}
float thread_line(float cycle,float half_width){
 float d=abs(fract(cycle+.5)-.5);
 float pixel=clamp(fwidth(cycle)*.51,.0009,.46);
 float outer=1.-smoothstep(half_width-pixel,half_width+pixel,d);
 float coverage=clamp(half_width/pixel,.0,1.);
 return outer*mix(.72,1.,coverage)*min(1.,coverage*2.);
}
void fragment(){
 vec3 n=normalize(nn);
 vec3 geometric=cross(dFdx(displaced),dFdy(displaced));
 if(luff>.5 && dot(geometric,geometric)>.000000000001){
  geometric=normalize(geometric);
  if(dot(geometric,n)<0.)geometric=-geometric;
  n=normalize(mix(n,geometric,.237));
 }
 vec3 mag=abs(n);
 vec3 ax=vec3(1.,0.,0.);
 vec3 ay=vec3(0.,-1.,0.);
 if(mag.x>mag.y && mag.x>mag.z)ax=vec3(0.,0.,1.);
 else if(mag.y>mag.z)ay=vec3(0.,0.,1.);
 vec2 q=vec2(dot(ax,p),dot(ay,p));
 vec2 salt_uv=q*.646+vec2(.143,.296);
 // A projection switch must not show up as a stripe on bent canvas.
 if(luff>.5 && detail>.0){
  salt_uv=pattern*vec2(1.71,1.39)+vec2(.143,.296);
  vec2 a=dFdx(pattern), b=dFdy(pattern);
  vec3 u=dFdx(displaced)*b.y-dFdy(displaced)*a.y;
  vec3 v=dFdy(displaced)*a.x-dFdx(displaced)*b.x;
  float orient=sign(a.x*b.y-a.y*b.x);
  if(orient!=.0 && dot(u,u)>.00000000000001 && dot(v,v)>.00000000000001){
   ax=normalize(u)*orient;
   ay=normalize(v)*orient;
  }
 }
 vec3 scales=dye(vec3(.304,.229,.186));
 vec2 slope=vec2(.0);
 vec3 arm=vec3(.939,.664,.0);
 if(detail>.0){
  scales=mix(scales,texture(salt_diff,salt_uv).rgb,detail);
  slope=(texture(salt_nor_gl,salt_uv).rg*2.-1.)*detail;
  arm=mix(arm,texture(salt_arm,salt_uv).rgb,detail);
 }
 float grain=dot(scales,vec3(.32,.437,.243));
 float wear=smoothstep(.292,.8,grain*.671+arm.g*.307+.213*variation);
 float rubbed=clamp(2.9*(1.02-max(mag.x,max(mag.y,mag.z))),.0,1.);
 float depth=.129;
 float rough=.54;
 float metallic=.127;
 float spec=.371;
 vec3 body=vec3(.267,.168,.107);
 vec3 light=vec3(.0);
 float value=exposure*(.907+.171*variation);
 float ao=exposure;
 if(kind<3.5){
  // Wood grain follows the horizontal laps of the hull and the deck.
  vec2 uv=q*vec2(.403,.444)+vec2(.156,.733);
  vec3 lignin=dye(vec3(.293,.251,.211));
  vec3 wood=vec3(.946,.691,.0);
  if(detail>.0){
   lignin=mix(lignin,texture(wood_diff,uv).rgb,detail);
   wood=mix(wood,texture(wood_arm,uv).rgb,detail);
   slope=(texture(wood_nor_gl,uv).rg*2.-1.)*detail;
  }
  float pore=dot(lignin,vec3(.563,.279,.158));
  float streak=sin(19.56*q.y+2.34*pore+q.x*1.836);
  float used=clamp(.632*wear+.207*variation+.074*streak-.21*rubbed,.0,.616);
  vec3 warm=vec3(.483,.275,.154);
  vec3 faded=vec3(.328,.258,.193);
  if(kind<.5){
   warm=vec3(.109,.076,.058);
   faded=vec3(.197,.127,.086);
  }else if(kind>1.5 && kind<2.5){
   warm=vec3(.327,.163,.093);
   faded=vec3(.164,.129,.089);
  }else if(kind>2.5){
   warm=vec3(.067,.272,.274);
   faded=vec3(.078,.162,.157);
   metallic=.247;
  }
  vec3 varnish=dye(mix(warm,faded,used));
  body=varnish*clamp(.601+1.947*pore,.524,1.389)+dye(vec3(.193,.144,.104))*(rubbed*.657);
  ao=exposure*wood.r;
  depth=kind>2.5?.231:.438;
  rough=clamp(.357+.314*wood.g-.172*rubbed,.188,.81);
  if(kind>2.5)rough*=.793;
 }else if(kind<5.5 || kind>14.5){
  vec3 fresh=kind<4.5?vec3(.708,.47,.233):vec3(.944,.706,.397);
  vec3 tarnish=kind<4.5?vec3(.147,.291,.237):vec3(.521,.304,.137);
  if(kind>14.5){
   fresh=vec3(.21,.229,.241);
   tarnish=vec3(.253,.147,.076);
  }
  float oxide=clamp(1.166*wear-.395*rubbed,.0,.717);
  body=dye(mix(fresh,tarnish,oxide))*(.819+.614*grain);
  metallic=.813-.259*oxide;
  rough=clamp(.323+.286*oxide+.257*(arm.g-.613)-.107*rubbed,.154,.837);
  depth=.149;
  if(kind>4.5 && kind<5.5)light=dye(fresh)*(.053+.038*rubbed);
 }else if(kind<6.5){
  float phase=UV.x*18.85+UV.y*64.17;
  float hemp=1.-smoothstep(.411,4.914,fwidth(phase));
  body=dye(vec3(.586,.422,.207))*(.796+grain*.636+.114*cos(phase)*hemp);
  rough=.679;depth=.316;metallic=.051;spec=.273;
 }else if(kind<7.5){
  // A warm paper lantern remains readable even behind the prow.
  float horizontal=thread_line(p.y*14.674,.061);
  float vertical=thread_line(q.x*5.927,.044);
  float wick=.94+.046*sin(3.833*TIME+p.x)+.029*cos(TIME*8.03);
  float core=clamp(1.-abs(n.y)*1.667,.0,1.);
  vec3 lamp=dye(mix(vec3(.862,.281,.063),vec3(1.,.708,.291),core));
  body=lamp*.29;
  light=lamp*(wick-.145*horizontal-.081*vertical)*1.116;
  metallic=.0;rough=.389;spec=.259;depth=.047;
 }else if(kind<12.5){
  // Bleaching and stains stay tied to the unbent cut pattern. The main
  // horizontal seam sits between two rows of wear from the needle.
  vec3 thread=vec3(.766,.707,.576);
  if(kind>8.5 && kind<9.5)thread=vec3(.089,.289,.319);
  if(kind>9.5 && kind<10.5)thread=vec3(.717,.169,.127);
  if(kind>10.5 && kind<11.5)thread=vec3(.444,.089,.079);
  if(kind>11.5)thread=vec3(.868,.603,.259);
  body=dye(thread)*.934;
  float scar=.444;
  if(detail>.0){
   vec2 paper=pattern;
   float rag=step(5.81,p.y);
   float count=7.-5.*rag;
   float warp=paper.x*6. + .014*cos(paper.y*19.714+paper.x*6.013);
   float join=paper.y*count + .016*cos(paper.x*31.347);
   float gore=thread_line(warp,.008);
   float seam=thread_line(join,.016);
   float stitched=thread_line(paper.x*136.,.21)*thread_line(join+.029,.0095);
   float hem=thread_line(join-.028,.01);
   float rubbed_edge=1.-smoothstep(.019,.236,abs(fract(warp+.5)-.5));
   float wet=.133*smoothstep(.768,.971,paper.y);
   scar=mix(scar,smoothstep(.141,.543,grain+.107*variation),detail);
   // A fine uneven twill and a wider radial wrinkle. Cull the twill
   // when one texel is smaller than a screen sample.
   vec2 fibers=(paper+vec2(.0008*sin(join*3.17),.00097*sin(warp*2.089)))*vec2(2947.,3321.);
   vec2 weft=(vec2(1.)-smoothstep(vec2(.918),vec2(3.412),fwidth(fibers)))*sin(fibers);
   float braid=(.038*weft.x+.034*weft.y)*luff;
   vec2 corner=vec2(.5-abs(.5-paper.x),1.-paper.y);
   float distance_to_seam=length(corner);
   float tension=1.-smoothstep(.039,.536,distance_to_seam);
   float spoke=atan(corner.x+.028,corner.y+.004)*15.86+distance_to_seam*17.967;
   float fan=sin(spoke)*tension*(1.-smoothstep(.673,3.24,fwidth(spoke)));
   float longfold=sin(warp*6.28+1.226*cos(7.441*paper.y));
   float woven=(.947+.077*scar+.030*longfold+.048*fan);
   float borders=(.123*stitched+.105*hem-.234*seam-.176*gore-.071*rubbed_edge-wet)*luff;
   vec3 cloth=dye(thread*(.932+.151*grain));
   body=mix(body,cloth*(woven+braid+borders),detail);
   slope=slope*.438+(weft*.16+vec2(longfold*.089,fan*.254))*luff*detail;
  }
  depth=.371;metallic=kind>11.5?.188:.0;rough=kind>11.5?.574:.827;spec=.214;
  // A little transmitted light on both sides, no transparent pass.
  float facing=clamp(abs(dot(normalize(NORMAL),VIEW)),.0,1.);
  light=body*(.084+.051*facing+.029*scar)*luff;
 }else if(kind<13.5){
  body=dye(mix(vec3(.126,.233,.081),vec3(.368,.507,.223),variation));
  depth=.258;rough=.693;metallic=.0;spec=.349;
 }else{
  float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),.0,1.),2.);
  vec3 glaze=dye(mix(vec3(.048,.394,.343),vec3(.301,.846,.697),rim));
  body=glaze;light=glaze*.311;metallic=.487;rough=.179;depth=.084;
 }
 // Local light caught by the post, frame and stem at night. It falls
 // off before the closest cargo, and adds no light nodes to the game.
 if(luff<.5 && abs(p.x)>1.826 && p.y>1.112 && abs(kind-7.)>.51){
  vec3 lamp=(p.x<.0 ? vec3(-2.677,2.174,.0):vec3(2.596,2.06,.0))-p;
  float lamp_distance=length(lamp);
  float incident=max(.0,dot(n,lamp/max(.0001,lamp_distance)));
  float local=(1.-smoothstep(.144,.813,lamp_distance))*(.213+.667*incident);
  light+=body*dye(vec3(1.,.664,.297))*local*(.976+.021*sin(TIME*3.833+p.x));
 }
 ALBEDO=body*value;
 AO=clamp(ao,.093,1.);
 EMISSION=light;
 SPECULAR=spec;
 ROUGHNESS=rough;
 METALLIC=metallic;
 vec3 bumps=ax*slope.x-ay*slope.y;
 vec3 raised=normalize(n+(bumps-n*dot(n,bumps))*depth);
 NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*raised);
}

