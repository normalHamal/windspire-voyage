// One shared atlas for the three witnesses who arrive without gauntlets.
// Skin coordinates live in each finger's bind frame. The contact vertices
// are untouched. UV2.x stores the measured distance from the inner pad.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D chart : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tone : source_color = vec3(0.835,0.82,0.808);
const float tint_mix = .93;
void fragment() {
    vec4 grain = texture(chart, UV);
    float dorsal = smoothstep(.32,.862,UV2.x);
    float keep = smoothstep(.06,.51,UV2.y);
    float pressure = mix(.0,.945,dorsal) * keep;
    float tip = (1. - smoothstep(.035,.31,abs(UV.y-.191))) * keep;
    // The palm keeps a little warmth, even on the side opposite the nail.
    vec3 shade = vec3(1.) + vec3(.052,-.033,-.017)*tip;
    float neutral = OUTPUT_IS_SRGB ? 211./255. : .6514056324;
    vec3 skin = mix(shade,grain.rgb/neutral,pressure*tint_mix);
    ALBEDO = COLOR.rgb*tone*skin;
    METALLIC = .0;
    float wet = max(.0,.5-grain.a)*pressure;
    ROUGHNESS = mix(.635,grain.a,pressure);
    SPECULAR = .178+.52*wet;
}
