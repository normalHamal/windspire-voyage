shader_type spatial;
uniform vec4 upper : source_color=vec4(1.,.412,.098,1.);
uniform vec4 heart : source_color=vec4(1.,.787,.374,1.);
varying float phase;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 phase=dot(p.xz,vec2(.67,-.293));
}
void fragment(){
 vec2 p=UV-.5;
 float ring=1.-smoothstep(.041,.171,abs(fract(17.*UV.y)-.5));
 float border=smoothstep(.186,.54,abs(p.y));
 float grain=sin(UV.x*23.)*sin(UV.y*79.);
 float fiber=sin(5.13*TIME+phase)*.04+sin(2.76*TIME+phase*3.479)*.061;
 float falloff=.166*ring+.318*border+.083*grain;
 float weight=clamp(.971-border*.81+fiber*.66-.157*abs(p.x),.0,1.);
 vec3 col=mix(upper.rgb,heart.rgb,weight);
 ALBEDO=col*(.199-falloff*.143);
 EMISSION=col*(1.173-falloff+fiber);
 SPECULAR=.179;
 ROUGHNESS=.651;
}
