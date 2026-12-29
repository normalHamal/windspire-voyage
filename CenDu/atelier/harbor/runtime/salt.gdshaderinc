// The glazing, sea walls and sail cloth share authored palette slots.
vec3 to_srgb(vec3 v){ return OUTPUT_IS_SRGB ? v : pow(max(vec3(.0),v),vec3(.45454545)); }
vec3 to_engine(vec3 v){ return OUTPUT_IS_SRGB ? v : pow(max(vec3(.0),v),vec3(2.2)); }
vec3 harbor_tint(int code){
 if(code==0) return vec3(0.1882353,0.1607843,0.1529412); // tar
 if(code==1) return vec3(0.5019608,0.3254902,0.2196078); // oak
 if(code==2) return vec3(0.7254902,0.4980392,0.3215686); // cedar
 if(code==3) return vec3(0.8666667,0.8196078,0.7254902); // lime
 if(code==4) return vec3(0.8352941,0.7176471,0.5450980); // honey
 if(code==5) return vec3(0.6549020,0.3490196,0.2588235); // brick
 if(code==6) return vec3(0.6862745,0.7921569,0.7529412); // dew
 if(code==7) return vec3(0.7372549,0.6000000,0.4313725); // oat
 if(code==8) return vec3(0.4666667,0.5294118,0.5686275); // slate
 if(code==9) return vec3(0.8745098,0.7176471,0.6274510); // coral
 if(code==10) return vec3(0.1411765,0.3960784,0.4509804); // peacock
 if(code==11) return vec3(0.1607843,0.3058824,0.3843137); // ocean
 if(code==12) return vec3(0.2196078,0.4980392,0.4470588); // verdigris
 if(code==13) return vec3(0.2196078,0.2509804,0.2862745); // soot
 if(code==14) return vec3(0.6862745,0.3960784,0.2313725); // ochre
 if(code==15) return vec3(0.5725490,0.2588235,0.1882353); // terracotta
 if(code==16) return vec3(0.5647059,0.5294118,0.4705882); // stone
 if(code==17) return vec3(0.3607843,0.4117647,0.4039216); // sea
 if(code==18) return vec3(0.2980392,0.3137255,0.3058824); // reef
 if(code==19) return vec3(0.8117647,0.5764706,0.3294118); // brass
 if(code==20) return vec3(0.9450980,0.7843137,0.4823529); // gilt
 if(code==21) return vec3(0.6705882,0.3843137,0.2352941); // copper
 if(code==22) return vec3(0.1647059,0.2235294,0.2470588); // iron
 if(code==23) return vec3(0.6000000,0.4509804,0.2627451); // hemp
 if(code==24) return vec3(0.7176471,0.2941176,0.2117647); // vermilion
 if(code==25) return vec3(0.4666667,0.1960784,0.2117647); // carmine
 if(code==26) return vec3(0.1254902,0.3843137,0.3490196); // lagoon
 if(code==27) return vec3(0.4549020,0.2666667,0.3882353); // plum
 if(code==28) return vec3(0.2156863,0.3568627,0.4784314); // blue
 if(code==29) return vec3(0.9294118,0.8666667,0.6823529); // canvas
 if(code==30) return vec3(0.3333333,0.6862745,0.6784314); // glass
 return vec3(0.9529412,0.6980392,0.4313725); // amber
}
vec3 harbor_pbr(int code){
 if(code==0) return vec3(0.0200000,0.6620000,0.8800000); // tar
 if(code==1) return vec3(0.0200000,0.5100000,0.6600000); // oak
 if(code==2) return vec3(0.0100000,0.4390000,0.7420000); // cedar
 if(code==3) return vec3(0.0100000,0.8340000,0.3700000); // lime
 if(code==4) return vec3(0.0200000,0.7720000,0.4380000); // honey
 if(code==5) return vec3(0.0100000,0.6910000,0.6730000); // brick
 if(code==6) return vec3(0.0300000,0.7590000,0.3770000); // dew
 if(code==7) return vec3(0.0200000,0.7740000,0.4170000); // oat
 if(code==8) return vec3(0.0160000,0.7120000,0.5610000); // slate
 if(code==9) return vec3(0.0200000,0.7600000,0.4820000); // coral
 if(code==10) return vec3(0.1400000,0.2920000,0.6740000); // peacock
 if(code==11) return vec3(0.1900000,0.3140000,0.6620000); // ocean
 if(code==12) return vec3(0.2600000,0.3690000,0.5260000); // verdigris
 if(code==13) return vec3(0.1640000,0.3480000,0.4130000); // soot
 if(code==14) return vec3(0.1160000,0.3600000,0.5510000); // ochre
 if(code==15) return vec3(0.0820000,0.4430000,0.5130000); // terracotta
 if(code==16) return vec3(0.0210000,0.7170000,0.7840000); // stone
 if(code==17) return vec3(0.0170000,0.6320000,0.9380000); // sea
 if(code==18) return vec3(0.0100000,0.8180000,0.8580000); // reef
 if(code==19) return vec3(0.7330000,0.2970000,0.4630000); // brass
 if(code==20) return vec3(0.6810000,0.2590000,0.3910000); // gilt
 if(code==21) return vec3(0.6820000,0.3840000,0.4710000); // copper
 if(code==22) return vec3(0.7240000,0.4530000,0.7620000); // iron
 if(code==23) return vec3(0.0100000,0.8660000,0.8800000); // hemp
 if(code==24) return vec3(0.0640000,0.4240000,0.6390000); // vermilion
 if(code==25) return vec3(0.0190000,0.4890000,0.6300000); // carmine
 if(code==26) return vec3(0.1160000,0.3730000,0.6630000); // lagoon
 if(code==27) return vec3(0.0370000,0.5700000,0.5140000); // plum
 if(code==28) return vec3(0.0320000,0.5290000,0.4700000); // blue
 if(code==29) return vec3(0.0160000,0.7680000,0.6360000); // canvas
 if(code==30) return vec3(0.2160000,0.2320000,0.2100000); // glass
 return vec3(0.0560000,0.2710000,0.0740000); // amber
}
vec3 harbor_lamp(int code){
 if(code==0) return vec3(1.0000000,0.8313725,0.5843137); // p
 if(code==1) return vec3(1.0000000,0.7568627,0.4745098); // c
 if(code==2) return vec3(1.0000000,0.8745098,0.6823529); // m
 if(code==3) return vec3(1.0000000,0.5764706,0.3254902); // f
 if(code==4) return vec3(1.0000000,0.7529412,0.4705882); // l
 if(code==5) return vec3(1.0000000,0.8980392,0.7450980); // g
 return vec3(1.0000000,0.7372549,0.5058824); // t
}
