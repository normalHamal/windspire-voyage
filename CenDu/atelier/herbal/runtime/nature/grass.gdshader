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
 // Only a low, upward orbit needs a clear strip past the near plane.
 // Keep the grass rooted and leave the rest of the scene untouched.
 float tilt=-INV_VIEW_MATRIX[2].y;
 if(tilt>.097){
  vec3 eye=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
  float range2=dot(eye.xz,eye.xz);
  if(range2<3.4969 && eye.y<1.074){
   float scale=length(MODEL_MATRIX[1].xyz);
   float dist=sqrt(range2);
   float along=max(.0,dist-.332*scale);
   float room=max(.073,eye.y-.061+.214*along);
   float ratio=clamp(room/max(.074,.646*scale),.113,1.);
   float across=abs(dot(eye,INV_VIEW_MATRIX[0].xyz));
   float aisle=1.-smoothstep(.193*scale+.127,.416*scale+.261,across);
   float fade=1.-smoothstep(.864,1.87,dist);
   fade*=1.-smoothstep(.861,1.074,eye.y);
   VERTEX.y*=mix(1.,ratio,aisle*fade*smoothstep(.097,.242,tilt));
  }
 }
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

