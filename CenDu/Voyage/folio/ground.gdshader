shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_never;
varying vec3 wpos;
void vertex(){
 wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float band(float x,float w,float a){
 return 1.0-smoothstep(max(.0,w-a),w+a,abs(x));
}
void fragment(){
 vec2 p=wpos.xz;
 float r=length(p);
 float a=max(.0008,fwidth(r)*.584);
 vec3 gold=vec3(.56,.42,.263);
 float theta=atan(p.x,p.y);
 float notch=step(.982,cos(theta*72.))*band(r-1.595,.013,a);
 float marks=(band(r-1.54,.003,a)*.73+band(r-1.622,.0025,a)+band(r-1.759,.0015,a)*.543+notch);
 marks+=step(.9987,cos(theta*8.))*band(r-1.569,.033,a);
 float core=exp(-r*r*.793);
 float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.0671,.005834))))-.5;
 vec3 ink=mix(vec3(.063,.095,.114),vec3(.171,.207,.226),core);
 ALBEDO=mix(ink,gold,clamp(marks*.764,0.,1.))+grain*.008;
 ROUGHNESS=.891;
 ALPHA=1.0-smoothstep(.97,3.921,r);
}
