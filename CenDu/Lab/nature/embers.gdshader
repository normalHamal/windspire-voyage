shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
varying float glow;
varying float height;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float h=INSTANCE_CUSTOM.r;
 float phase=INSTANCE_CUSTOM.g;
 float width=INSTANCE_CUSTOM.b;
 float radius=INSTANCE_CUSTOM.a;
 float life=fract(TIME*(.577+.694*phase)+h);
 float theta=h*44.1+life*2.29;
 vec2 drift=vec2(cos(theta),sin(theta))*radius*(.104+.381*life);
 drift+=vec2(.513,-.216)*life*life;
 p.xz+=drift;
 p.y+=life*(.591+1.279*phase);
 vec3 center=(VIEW_MATRIX*vec4(p,1.)).xyz;
 float angle=sin(theta)*.318;
 float diameter=.014+.023*width;
 vec2 q=VERTEX.xy*diameter*vec2(1.,2.413);
 q=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*q;
 POSITION=PROJECTION_MATRIX*vec4(center+vec3(q,.0),1.);
 height=life;
 glow=(1.-life*life)*smoothstep(.07,.174,life)*(1.-smoothstep(16.,29.,-center.z));
}
void fragment(){
 float light=1.-smoothstep(.03,.49,length(UV-.5));
 ALBEDO=mix(vec3(1.,.867,.311),vec3(1.,.193,.073),height);
 ALPHA=light*glow;
}
