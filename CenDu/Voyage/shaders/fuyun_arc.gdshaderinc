// Generated from CenDu.Stage.glb by atelier/visage/arc.py.
// x and y are transformed back to head rest space in millimetres.
// Lids are packed as upper left, lower left, upper right, lower right.
vec3 aperture_light(vec2 site, vec4 actuators){
 float whose=sign(site.x);
 vec2 flexion=site.x>=0.0?actuators.xy:actuators.zw;
 float t=clamp((abs(site.x)-33.0)/14.0,-1.0,1.0);
 float roof=(5.1621508 + t*(1.0745208 + t*(-3.3796200 + t*(2.6898182 + t*(-2.5531805 + t*(-2.7050169 + t*(0.9984944 + t*2.0196347)))))))
   + flexion.x*(17.8466644 + t*(-0.8685731 + t*(-3.8973069 + t*(5.4049937 + t*-15.7630562))))
   + whose*(0.1121793 + t*(0.2085475 + t*-0.1330389))
   + flexion.x*flexion.x*(-7.5232198 + t*(1.9600941 + t*3.4286924));
 float rim=(-3.0706194 + t*(-1.0202702 + t*(1.4035670 + t*(4.6018573 + t*(0.1873237 + t*(-0.4945171 + t*(1.5753851 + t*-1.4945714)))))))
   + flexion.y*(13.4527313 + t*(-1.4628769 + t*(-4.9819933 + t*(0.2385113 + t*-2.2144804))))
   + whose*(0.0221955 + t*(0.0399451 + t*0.0313444))
   + flexion.y*flexion.y*(63.1748219 + t*(28.9442269 + t*-97.8915340));

 float softness=clamp(0.47*length(fwidth(site)),0.03,1.77);
 float topEdge=roof-site.y;
 float lowEdge=site.y-rim;
 float overhead=1.0-smoothstep(-0.36-softness,2.71+softness,topEdge);
 float sheltered=1.0-smoothstep(-0.27-softness,0.79+softness,lowEdge);
 float endFold=smoothstep(0.59,1.01,abs(t));
 float shade=1.0-(1.0-0.491*overhead)*(1.0-0.278*sheltered)*(1.0-0.433*endFold);
 float wet=1.0-smoothstep(0.046,0.24+softness,abs(lowEdge-0.27));
 float width=1.0-smoothstep(0.63,2.1,softness);
 return vec3(shade,endFold,wet*width)*(1.0-smoothstep(1.0,1.42,actuators.x));
}
