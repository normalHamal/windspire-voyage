shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform vec3 fill : source_color=vec3(.525,.616,.758);
uniform vec3 haze : source_color=vec3(.701,.837,.861);
uniform float lightness=1.;
uniform float emission=0.;
uniform float frost=0.;
uniform float mist=1.;
uniform float bend=0.;
uniform float clock=0.;
uniform float cutaway=0.;
uniform vec3 tint : source_color = vec3(1.);
varying vec3 hue;
varying vec3 norm;
varying float fog;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if (bend>0.){
		float a=sin(clock*1.7+point.x*.91+sin(point.z*.78)*1.8)*.5;
		float b=sin(clock*2.5+point.z*.69+point.x*.4)*.5;
		VERTEX.x+=bend*(a+b)*max(0.,UV.y);
		VERTEX.z+=bend*a*.42*max(0.,UV.y);
	}
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	hue=COLOR.rgb;
	if(OUTPUT_IS_SRGB)hue=max(vec3(0.),1.055*pow(hue,vec3(.41666667))-.055);
	hue*=tint;
	float d=length(point-CAMERA_POSITION_WORLD);
	fog=mist*clamp((1.-exp(-max(0.,d-8.5)*.013))*.89+smoothstep(26.,166.,d)*.196+smoothstep(5.,25.,-point.y)*.52,0.,.993);
	if(PROJECTION_MATRIX[3][3]>.5)fog*=.08;
	POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	if(cutaway>0.){
		float near_eye=distance(point,CAMERA_POSITION_WORLD);
		if(near_eye<cutaway+.39 && near_eye<cutaway+.39*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))) discard;
	}
	vec3 n=normalize(norm);
	float sky=clamp(n.y*.49+.51,0.,1.);
	float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
	vec3 base=hue*lightness;
	float f=clamp(fog+frost,0.,1.);
	ALBEDO=base*(1.-f);
	vec3 ambient=base*(mix(fill*vec3(.56,.578,.61),fill*.972,sky)+emission);
	ambient+=rim*vec3(.96,.98,1.)*(.022+sky*.048);
	vec3 fog_color=mix(haze,vec3(.98,.875,.487),min(1.,frost));
	EMISSION=mix(ambient,fog_color,f);
}
void light(){
	float d=dot(normalize(NORMAL),LIGHT);
	float n=clamp(.715*d+.282,0.,1.);
	float shade=ATTENUATION;
	vec3 warmth=LIGHT_COLOR/PI*shade;
	float glint=pow(max(0.,dot(normalize(NORMAL),normalize(LIGHT+VIEW))),32.);
	DIFFUSE_LIGHT+=warmth*n*.773;
	SPECULAR_LIGHT+=warmth*.061*glint;
}
