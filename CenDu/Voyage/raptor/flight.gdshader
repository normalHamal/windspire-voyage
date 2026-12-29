shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// One surface on each flight LOD, no feather texture fetches in the distance.
varying vec3 coat;
void vertex(){
 coat=COLOR.rgb;
 if(OUTPUT_IS_SRGB)coat=mix(coat*12.92,1.055*pow(max(vec3(.0),coat),vec3(1./2.4))-.055,step(vec3(.0031308),coat));
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=coat;
 ROUGHNESS=.751;
 SPECULAR=.189;
}
