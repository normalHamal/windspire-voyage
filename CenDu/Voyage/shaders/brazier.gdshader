shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
varying float phase;
varying float far_blur;
void vertex(){
 vec3 center=MODEL_MATRIX[3].xyz;
 vec3 view=(VIEW_MATRIX*vec4(center,1.)).xyz;
 // Keep the foot of the flame anchored inside the bowl, including at a steep pitch.
 vec3 up=(VIEW_MATRIX*vec4(MODEL_MATRIX[1].xyz,0.)).xyz;
 vec3 pos=view + up*VERTEX.y + vec3(VERTEX.x,0.,.0);
 POSITION=PROJECTION_MATRIX*vec4(pos,1.);
 far_blur=smoothstep(11.,37.,length(view));
 phase=center.x*.732+center.z*.479+center.y;
}
float rnd(vec2 p){
 vec3 u=fract(p.xyx*vec3(.1031,.1030,.0973));
 u+=dot(u,u.yzx+33.33);
 return fract((u.x+u.y)*u.z);
}
float fume(vec2 p){
 vec2 b=floor(p);
 vec2 i=fract(p); i=i*i*(3.-2.*i);
 return mix(mix(rnd(b),rnd(b+vec2(1.,0.)),i.x),mix(rnd(b+vec2(0.,1.)),rnd(b+1.),i.x),i.y);
}
void fragment(){
 vec2 at=vec2(UV.x*2.-1.,1.-UV.y);
 float t=TIME*1.972+phase;
 float h=at.y;
 float x=at.x+(.067*sin(t*4.3-h*7.)+.147*sin(t*2.-h*16.)+.081)*h;
 float a=fume(vec2(x*3.743,h*4.481-t));
 float b=fume(vec2(x*11.249+t*.51,h*7.881-t*2.086));
 float c=fume(vec2(x*23.163,h*12.707-t*2.545));
 float wave=.449*a+.391*b+.16*c;
 float lift=max(.0,1.-h*1.21)*(1.-.148*cos(x*13.2+h*7.71-t*4.65));
 float heat=lift+.592*(wave-.39)-1.259*abs(x+.343*(a-.5)*h);
 float opacity=smoothstep(.053,.271,heat)*smoothstep(.037,.116,h)*(1.-smoothstep(.826,.985,h));
 vec3 redness=vec3(1.,.174,.012);
 vec3 amber=vec3(1.,.732,.118);
 vec3 white=vec3(1.,.963,.733);
 vec3 col=mix(redness,amber,smoothstep(.136,.454,heat));
 col=mix(col,white,smoothstep(.397,.817,heat));
 ALBEDO=col;
 ALPHA=opacity*(1.-far_blur*.12);
}
