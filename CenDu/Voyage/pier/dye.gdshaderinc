// Solar surface palette. Code occupies the red vertex channel.
vec3 dry_dye(int code){
 if(code==0) return vec3(0.58039,0.39608,0.29020); // deck
 if(code==1) return vec3(0.52157,0.33333,0.21176); // elm
 if(code==2) return vec3(0.33333,0.21569,0.14902); // smoke
 if(code==3) return vec3(0.61569,0.24314,0.16863); // red
 if(code==4) return vec3(0.12549,0.39608,0.36471); // teal
 if(code==5) return vec3(0.70980,0.52549,0.33333); // pine
 if(code==6) return vec3(0.64706,0.51373,0.34118); // hemp
 if(code==7) return vec3(0.18824,0.19216,0.20392); // iron
 if(code==8) return vec3(0.58039,0.35294,0.19216); // copper
 if(code==9) return vec3(0.78824,0.56471,0.28235); // brass
 if(code==10) return vec3(0.91373,0.72157,0.41961); // gilt
 if(code==11) return vec3(0.21961,0.45098,0.40784); // rust
 if(code==12) return vec3(0.43529,0.47451,0.44706); // stone
 if(code==13) return vec3(0.21961,0.35294,0.38431); // tile
 if(code==14) return vec3(0.43137,0.24314,0.17255); // hide
 if(code==15) return vec3(0.79608,0.67059,0.48235); // wrap
 if(code==16) return vec3(0.88235,0.81961,0.68627); // ivory
 if(code==17) return vec3(0.68627,0.28235,0.21961); // flag
 if(code==18) return vec3(0.19216,0.47843,0.47451); // silk
 if(code==19) return vec3(1.00000,0.75294,0.45490); // amber
 if(code==20) return vec3(0.20000,0.67451,0.64706); // glass
 if(code==21) return vec3(0.15294,0.21176,0.25882); // ink
 if(code==22) return vec3(0.80784,0.41176,0.23137); // orange
 if(code==23) return vec3(0.25490,0.32549,0.36471); // slate
 if(code==24) return vec3(0.65098,0.48627,0.32941); // drift
 if(code==25) return vec3(0.35294,0.27059,0.20000); // twine
 if(code==26) return vec3(0.43922,0.27451,0.32549); // plum
 if(code==27) return vec3(0.74118,0.79216,0.72941); // clay
 if(code==28) return vec3(0.15686,0.13333,0.12157); // black
 if(code==29) return vec3(0.31373,0.38431,0.44314); // denim
 if(code==30) return vec3(0.65098,0.19608,0.13725); // seal
 return vec3(0.93725,0.87843,0.76471); // paper
}
vec3 pigment(vec3 value){
 return OUTPUT_IS_SRGB ? value : pow(max(value,vec3(.0)),vec3(2.2));
}
vec3 srgb_view(vec3 value){
 return OUTPUT_IS_SRGB ? value : pow(max(value,vec3(.0)),vec3(.45454545));
}

