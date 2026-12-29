// The two reflections remain on the curved surface of the animated iris.
// Integrating over a pixel prevents distant sparkling when four cameras share it.
vec3 lens_glint(vec3 view,vec3 n,float glimmer){
 vec3 mirror=reflect(-view,n);
 float meniscus=clamp(dot(view,n),.0,1.);
 vec3 key=normalize(vec3(-.461,.379,.793));
 vec3 fill=normalize(vec3(.683,.116,.723));
 float d=max(0.,dot(mirror,key));
 float secondary=max(0.,dot(mirror,fill));
 float beam=pow(d,117.)*.967+pow(d,23.)*.092;
 float edge=pow(secondary,247.)*.447+pow(secondary,26.)*.035;
 float veil=smoothstep(.062,.897,mirror.y)*.061;
 float fade=1.-smoothstep(.229,.663,length(fwidth(mirror)));
 float visible=smoothstep(.358,.82,meniscus)*fade*glimmer;
 return (vec3(.941,.959,.993)*(beam+veil)+vec3(.695,.813,1.)*edge)*visible;
}
