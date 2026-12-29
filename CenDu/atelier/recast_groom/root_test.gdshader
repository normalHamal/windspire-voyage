shader_type spatial;
render_mode depth_prepass_alpha,cull_disabled,diffuse_burley;
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
 vec4 base=texture(atlas,UV);
 float turn=abs(UV.x-2.5);
 float wave=sin(UV.x*98.+sin(43.*UV.x))*0.3+0.5+sin(1487.*UV.x)*.2;
 float edge=smoothstep(.0,.139+.027*wave,1.057-UV.y);
 ALPHA=mix(1.,edge,1.-smoothstep(.38,.742,turn));
 ALBEDO=base.rgb*vec3(.894,.856,.813)*COLOR.rgb;
 NORMAL_MAP=texture(detail,UV).rgb;
 NORMAL_MAP_DEPTH=.412;
 METALLIC=.032;
 ROUGHNESS=.673;
 SPECULAR=.173;
}
