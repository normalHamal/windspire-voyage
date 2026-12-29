shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
varying float strength;
varying vec2 grit;
void vertex(){
 vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 strength=1.-smoothstep(16.,33.,length(CAMERA_POSITION_WORLD-at));
 grit=at.xz;
}
void fragment(){
 vec2 p=UV*2.-1.;
 p.x=abs(p.x);
 float arch=max(p.x,max(-p.y,length(vec2(.274+p.x,p.y*.821-.172))-.272));
 float rim=1.-smoothstep(.748,.956,arch);
 float contour=1.-smoothstep(.028,.134,abs(arch-.652));
 float bar=smoothstep(.024,.117,min(p.x,abs(p.y-.067)));
 float crossbar=1.-smoothstep(.021,.111,abs(p.y*1.519+p.x-.823));
 vec3 pale=vec3(.648,.813,1.);
 vec3 amber=vec3(1.,.622,.216);
 float stress=.906+.096*cos(grit.x*14.12+grit.y*8.2)+.051*cos(grit.y*19.1-grit.x*5.31);
 ALBEDO=mix(pale,amber,max(contour,crossbar)*.91);
 ALPHA=rim*(.044+.176*bar*(1.-crossbar*.74))*strength*stress;
}

