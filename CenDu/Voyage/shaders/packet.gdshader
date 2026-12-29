shader_type spatial;
render_mode cull_disabled;
uniform sampler2D planks : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D coarse : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool canvas=true;
varying vec3 v;
varying vec3 tone;
varying float cloth;
varying float fold;
void vertex(){
 v=VERTEX;
 tone=COLOR.rgb;
 if(OUTPUT_IS_SRGB)tone=max(vec3(0.),1.055*pow(tone,vec3(.41666667))-.055);
 cloth=canvas?smoothstep(1.759,1.868,v.y)*smoothstep(.107,.144,v.z)*step(abs(v.x),2.01):.0;
 float hem=max(.0,sin((v.y-1.958)*.8526));
 fold=cloth*hem;
 VERTEX.z+=sin(v.x*4.39+v.y*1.583+TIME*1.164)*.057*fold;
 VERTEX.x+=sin(TIME*1.197)*.079*max(.0,v.y-5.78);
}
void fragment(){
 vec2 uv=vec2(v.x,-v.y+v.z*.23);
 vec2 plank_uv=uv*vec2(.384,.773);
 vec3 varnish=texture(planks,plank_uv).rgb;
 vec2 slope=texture(timber,plank_uv).rg*2.-1.;
 vec3 weather=texture(coarse,uv*.74).rgb;
 float stain=dot(weather,vec3(.218,.712,.07));
 float l=dot(tone,vec3(.24,.68,.08));
 vec3 old=mix(tone,vec3(l),.179);
 float yellow=smoothstep(.317,.526,tone.g-tone.b)*smoothstep(.489,.66,tone.r);
 vec3 oak=old*varnish*vec3(2.31,2.22,2.196)*(.814+.62*stain);
 oak=mix(oak,vec3(.673,.432,.199)*(.54+stain),yellow);
 float seam=abs(fract((v.y-1.958)*1.90114+.5)-.5);
 float col=abs(fract((v.x+sin(v.y*1.431)*.047)*3.37+.5)-.5);
 float antialias=min(.23,fwidth(v.x)*2.);
 float thread=.024*smoothstep(.032,.068+antialias,col)-.069*(1.-smoothstep(.0,.043+antialias,seam));
 vec3 broadcloth=mix(old,vec3(.72,.599,.43),.167)*(.731+.648*stain+thread);
 broadcloth*=.877+.116*cos(v.x*14.17+v.y*.876+fold*.651);
 float ember=smoothstep(.671,.884,tone.r)*smoothstep(.384,.66,tone.g)*(1.-smoothstep(.21,.493,tone.b));
 NORMAL=normalize(NORMAL+vec3(slope.x,slope.y,.0)*mix(.279,.132,cloth));
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=mix(oak,broadcloth,cloth);
 EMISSION=mix(oak*.083,broadcloth*.216,cloth)+vec3(1.,.448,.13)*ember*.267;
 METALLIC=mix(yellow*.492,.023,cloth);
 ROUGHNESS=mix(.624,.889,cloth);
 SPECULAR=.294;
}

