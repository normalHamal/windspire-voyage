shader_type canvas_item;
render_mode unshaded;
uniform float grade=1.;
uniform float dusk=0.;
uniform float soft=0.;
uniform float exposure=1.;
void fragment(){
	vec2 uv=UV;
	vec3 c=texture(TEXTURE,uv).rgb;
	if(soft>.02){
		vec2 d=TEXTURE_PIXEL_SIZE*soft;
		vec3 blur=vec3(0.);
		for(int k=0;k<12;k++){
			float a=float(k)*2.4;
			vec2 off=vec2(cos(a),sin(a))*d*sqrt(float(k)+1.);
			blur+=texture(TEXTURE,clamp(uv+off,vec2(0.),vec2(1.))).rgb;
		}
		c=mix(c,blur/12.,min(1.,soft*.5));
	}
	vec2 v=uv*2.-1.;
	float lens=dot(v,v);
	c=(c-vec3(.411))*vec3(.988,.986,.994)+vec3(.411);
	c=mix(c,c*vec3(1.,.951,.92)+vec3(.009,.022,.033),grade*.61);
	c=mix(c,vec3(.036,.114,.145),.143*pow(lens*.5,1.65));
	c=mix(c,vec3(.017,.078,.102),dusk);
	COLOR=vec4(c*exposure,1.);
}
