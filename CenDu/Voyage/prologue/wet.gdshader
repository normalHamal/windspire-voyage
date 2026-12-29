// Low, uneven lenses of drizzle that have gathered at the foot of the bag.
shader_type spatial;
render_mode cull_back,unshaded;
varying vec3 wn;
varying float slope;
void vertex(){
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 slope=NORMAL.y;
}
void fragment(){
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 N=normalize(wn);
 float g=pow(1.-max(dot(N,v),.0),3.);
 vec3 r=reflect(-v,N);
 float sky=smoothstep(.04,.67,r.y);
 float glint=pow(max(.0,dot(r,normalize(vec3(-.614,.58,-.42)))),46.);
 float lamp=pow(max(.0,dot(r,normalize(vec3(-.89,.12,-.395)))),28.);
 vec3 tone=mix(vec3(.053,.113,.108),vec3(.53,.746,.795),sky);
 tone+=vec3(1.,.564,.213)*lamp+vec3(1.,.936,.85)*glint;
 ALBEDO=tone;
 ALPHA=clamp(.32+g*.49+glint*.86+.51*lamp-.182*slope,.065,.94);
}

