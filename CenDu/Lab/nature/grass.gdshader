shader_type spatial;
render_mode cull_disabled;
uniform vec4 straw : source_color=vec4(.742,.669,.417,1.);
uniform vec4 sage : source_color=vec4(.351,.446,.213,1.);
uniform float wind=.037;
varying vec3 tone;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float t=sin(dot(p.xz,vec2(.48,.846))+.271*p.y+TIME*1.912);
 float f=.73+.231*sin(dot(p.xz,vec2(.795,.651)));
 VERTEX+=vec3(.64,.159,-.64)*wind*COLOR.b*COLOR.b*(t+.24*sin(TIME*3.01+p.z*3.192+p.x));
 tone=mix(straw.rgb,sage.rgb,COLOR.g)*f*COLOR.r;
}
void fragment(){
 ALBEDO=tone;
 float vein=.902+.098*smoothstep(.37,.48,abs(UV.x-.5));
 ALBEDO*=vein;
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ROUGHNESS=.892;
 SPECULAR=.149;
 BACKLIGHT=ALBEDO*.261;
}
