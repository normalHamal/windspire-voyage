shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 shale : source_color=vec4(.221,.264,.281,1.);
uniform vec4 undergrowth : source_color=vec4(.084,.197,.166,1.);
varying vec3 p;
varying float slope;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 slope=(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
 vec2 uv=vec2(p.x*.178+p.z*.151,-p.y*.097);
 vec3 veins=texture(slate,uv).rgb;
 float v=dot(veins,vec3(.32,.42,.26));
 float plants=smoothstep(.42,.814,slope+.381*v+.081*COLOR.g);
 vec3 base=mix(shale.rgb,undergrowth.rgb,plants);
 float edge=clamp(.61+COLOR.r*.392+v*.264,.49,1.);
 ALBEDO=base*edge*clamp(.719+1.88*v,.649,1.574);
 ROUGHNESS=.927;
 SPECULAR=.12;
}
