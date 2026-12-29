shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
varying vec3 paint;
varying float entropy;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 paint=COLOR.rgb;
 if(OUTPUT_IS_SRGB)paint=max(vec3(.0),1.055*pow(paint,vec3(.41666667))-.055);
 entropy=fract(dot(MODEL_MATRIX[3].xz,vec2(14.339,17.549)));
}
void fragment(){
 float gilt=smoothstep(.29,.55,paint.r-paint.b);
 float foot=1.-smoothstep(.17,.438,paint.b);
 float iron=(1.-gilt)*(1.-foot);
 float t=world.y*129.8+(world.x-world.z)*19.47;
 float line=.5+.5*sin(t+sin(t*1.772+16.61*world.x));
 float wear=.85+.135*line+.056*sin(world.y*77.+world.x*97.-world.z*17.);
 float pulse=.716+.244*sin(TIME*3.26+entropy*4.3);
 ALBEDO=paint*wear;
 METALLIC=.473+.212*iron;
 ROUGHNESS=.346+.224*line+.124*foot;
 SPECULAR=.519;
 EMISSION=vec3(1.,.312,.042)*gilt*pulse*.324+paint*iron*.153;
}

