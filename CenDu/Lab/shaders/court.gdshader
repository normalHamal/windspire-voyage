shader_type spatial;
// Limestone pavers, the tidal dial and the brass finework are all in metres.
varying vec3 p_world;
void vertex(){
 p_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p) {
 vec3 h=fract(vec3(p.xyx)*.1031);
 h += dot(h,h.yzx + 19.19);
 return fract((h.x+h.y)*h.z);
}
float grain(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),b.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),b.x),b.y);
}
float band(float x,float a,float w){
 return 1.-smoothstep(max(.0,w-a),w+a,abs(x));
}
void fragment(){
 vec2 p=p_world.xz;
 float r=length(p);
 float theta=atan(p.y,p.x);
 float aa=clamp(fwidth(r)*.612,.00043,.09);
 float tide=grain(p*3.61);
 float px=max(length(dFdx(p)),length(dFdy(p)));
 float fleck=mix(grain(p*23.25),.5,smoothstep(.012,.06,px));
 float dust=mix(grain(p*66.5),.5,smoothstep(.004,.017,px));
 float patina=grain(p*.56+vec2(4.18,7.21))*.6+tide*.4;
 vec2 uv=p*vec2(.835,1.467)+vec2(.43,.165);
 vec2 uv_aa=max(fwidth(p)*.62,vec2(.0006));
 uv.x+=floor(uv.y)*.5;
 vec2 block=floor(uv);
 vec2 d=(.5-abs(fract(uv)-.5))/vec2(.835,1.467);
 d+=(fleck-.5)*.005;
 vec2 grouting=(1.-smoothstep(max(vec2(0.),vec2(.005)-uv_aa),vec2(.005)+uv_aa,d))*min(vec2(1.),.007/uv_aa);
 float mortar=max(grouting.x,grouting.y);
 float lip=band(min(d.x,d.y)-.011,aa,.004)*min(1.,.006/aa);
 float slab=hash(block);
 float h=.0985*(slab-.5)+.094*(tide-.5)+.163*(patina-.46)+.075*(fleck-.5)+.057*(dust-.5);
 vec3 stone=mix(vec3(.414,.395,.33),vec3(.283,.357,.371),slab*.55+patina*.43);
 float dark=band(r-9.43,aa,.354)+band(r-2.968,aa,.12)+band(r-1.27,aa,.105);
 stone=mix(stone,vec3(.119,.185,.194),dark);
 stone*=1.+lip*.087-mortar*.55;
 float angle=acos(clamp(cos(theta*8.),-.99999,.99999))/8.;
 vec2 arrow=r*vec2(cos(angle),sin(angle));
 float outer=band(r-9.096,aa,.016)+band(r-9.747,aa,.019)+band(r-8.99,aa,.0091);
 float rim=band(r-9.43,aa,.191)*step(.965,cos(theta*64.));
 float centre=band(r-2.86,aa,.015)+band(r-3.076,aa,.018)+band(r-3.19,aa,.008);
 centre+=band(r-1.178,aa,.012)+band(r-1.365,aa,.018)+band(r-.645,aa,.016);
 float point=abs(arrow.x-1.794)*.219+arrow.y;
 centre+=band(point-.197,aa,.017)*(1.-smoothstep(2.6,2.79,r));
 centre+=band(r-.275,aa,.2);
 float brass=clamp(outer+rim+centre,0.,1.)*(.77+patina*.33);
 ALBEDO=mix(stone+h,vec3(.731,.479,.189)+h,brass);
 METALLIC=brass*.59;
 ROUGHNESS=.79+.13*(.5-patina)-brass*.243;
 NORMAL_MAP=vec3(.5+(fleck-.5)*.097,.5+(dust-.5)*.081,.985);
}

