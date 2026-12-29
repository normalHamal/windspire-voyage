shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bough : filter_linear_mipmap,repeat_enable;
uniform vec4 trunk : source_color=vec4(.147,.132,.121,1.);
void fragment(){
 float density=texture(bough,UV).r;
 if(COLOR.a>.51 && density<.139)discard;
 ALBEDO=COLOR.a>.51?COLOR.rgb*(.741+.386*density):trunk.rgb;
 ROUGHNESS=.947;
 SPECULAR=.077;
}
