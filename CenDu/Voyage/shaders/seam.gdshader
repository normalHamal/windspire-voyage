shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
varying float strength;
varying vec2 spot;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 strength=1.-smoothstep(17.,36.,length(CAMERA_POSITION_WORLD-p));
 spot=p.xz;
}
void fragment(){
 float spread=clamp(1.-UV.y*1.119,0.,1.);
 float outer=smoothstep(.0,.441,UV.x)*smoothstep(.0,.441,1.-UV.x);
 float groove=pow(spread,3.17)*.434+pow(spread,1.372)*.227;
 float sharp=pow(spread,14.21)*.184;
 float variation=.915+.113*sin(spot.x*2.951+spot.y*2.34+cos(spot.x*7.13-spot.y*3.21));
 ALBEDO=vec3(.064,.058,.043);
 ALPHA=(groove*variation+sharp)*outer*strength;
}

