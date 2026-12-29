shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec4 color : source_color=vec4(0.,.1,.2,.5);
uniform float inner=0.;
uniform float soft=.53;
uniform bool face_camera=false;
uniform bool sparkle=false;
uniform bool line=false;
void vertex(){
	if(face_camera){
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
		vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
	}
}
void fragment(){
	vec2 p=abs(UV*2.-1.);
	float d=length(p);
	if(sparkle)d=pow(sqrt(p.x)+sqrt(p.y),2.);
	float glow=1.-smoothstep(1.-soft,1.,d);
	if(inner>0.)glow*=smoothstep(inner-soft*.66,inner+.04,d);
	if(line)glow=1.-p.y;
	ALBEDO=color.rgb;
	ALPHA=color.a*glow;
}
