shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform vec4 warmth:source_color=vec4(1.,.847,.593,1.);
uniform float intensity=.076;
varying float weight;
varying float phase;
varying vec3 world;
void vertex(){
 vec3 middle=MODEL_MATRIX[3].xyz;
 vec3 axis=MODEL_MATRIX[1].xyz;
 vec3 sun=normalize(axis);
 vec3 viewer=normalize(CAMERA_POSITION_WORLD-middle);
 vec3 lateral=cross(sun,viewer);
 float incident=max(0.,dot(-viewer,sun));
 float opposed=clamp(length(lateral),.03,1.);
 // Dynamic cross-section of the illuminated air column. The facing factor
 // approximates forward scattering. The beam narrows near the high canopy.
 float width=length(MODEL_MATRIX[0].xyz);
 vec3 band=lateral/max(.02,length(lateral))*width*(.76+.62*UV.y);
 world=middle+axis*VERTEX.y+band*VERTEX.x;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
 weight=INSTANCE_CUSTOM.r*(.23+.87*incident*incident)*smoothstep(.084,.36,opposed);
 phase=middle.x*.374-middle.z*.62;
}
void fragment(){
 vec2 d=UV*2.-1.;
 float radius=abs(d.x);
 float fringe=1.-smoothstep(.019,1.,radius);
 float veil=fringe*fringe;
 float lengthwise=smoothstep(.0,.163,UV.y)*(1.-smoothstep(.624,1.,UV.y));
 float dist=length(world-CAMERA_POSITION_WORLD);
 float fade=smoothstep(.524,3.17,dist)*(1.-smoothstep(20.,41.,dist))*smoothstep(.022,1.1,world.y);
 float shimmer=.92+.064*cos(TIME*.61+phase+d.x*.5)+.046*sin(d.x*5.7+TIME*.769+phase);
 ALBEDO=warmth.rgb;
 ALPHA=intensity*weight*fade*veil*lengthwise*shimmer;
}
