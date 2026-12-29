shader_type spatial;
render_mode cull_disabled;

// The live actor's albedo, weave and metal have been sampled at each vertex.
// One material and the same three index ladders serve all split-screen seats.
uniform sampler2D portraits : source_color, hint_default_white, filter_linear_mipmap;
varying vec3 dye;
void vertex() {
  dye=COLOR.rgb;
  if (!OUTPUT_IS_SRGB) {
    vec3 high=pow((dye+vec3(0.055))/1.055,vec3(2.4));
    dye=mix(dye/12.92,high,step(vec3(0.04045),dye));
  }
}
void fragment() {
  if (UV.x < -0.5) {
    vec2 pt=vec2(-1.-UV.x,UV.y);
    ALBEDO=dye*texture(portraits,pt).rgb;
    ROUGHNESS=(pt.x>0.5 && pt.y>0.75) ? 0.237 : 0.586;
    METALLIC=0.;
  } else {
    ALBEDO=dye;
    ROUGHNESS=UV.x;
    METALLIC=UV.y;
  }
  SPECULAR=COLOR.a;
}
