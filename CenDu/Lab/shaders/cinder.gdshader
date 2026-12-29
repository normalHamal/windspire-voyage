// Soft cuticle edge at the root, with a narrow cool rim grazing the silhouette.
shader_type spatial;
render_mode depth_prepass_alpha,cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 tint:source_color=vec3(.892,.829,.803);
void fragment(){
 vec4 fiber=texture(atlas,UV);
 float root=1.-UV.y;
 float clump=.5+.28*cos(89.*UV.x+7.*root)+.19*sin(329.*UV.x);
 float soft=smoothstep(.0,.074+.056*clump,root);
 ALPHA=fiber.a*COLOR.a*mix(.813,1.,soft);
 ALBEDO=fiber.rgb*tint;
 ROUGHNESS=.539+.094*clump;
 SPECULAR=.218;
 RIM=.24;
 RIM_TINT=.74;
}
