extends RefCounted
## Static PBR material factory. Reuse the returned material per group of walls.
const SURFACE=preload("res://nature/masonry.gdshader")
static func maps(m,tag:String,prefix:String="stone"):
 var path="res://nature/%s/%s_"%[tag,tag]
 m.set_shader_parameter(prefix+"_diff",load(path+"diff_1k.jpg"))
 m.set_shader_parameter(prefix+"_arm",load(path+"arm_1k.jpg"))
 if prefix!="moss":m.set_shader_parameter(prefix+"_nor",load(path+"nor_gl_1k.jpg"))
static func material(tag:String,span:float,tint:Color,moss:float,grit:float,tone:float):
 var m=ShaderMaterial.new()
 m.shader=SURFACE
 maps(m,tag)
 maps(m,"lichen_rock","moss")
 m.set_shader_parameter("tint",tint)
 m.set_shader_parameter("span",span)
 m.set_shader_parameter("moss",moss)
 m.set_shader_parameter("grit",grit)
 m.set_shader_parameter("tone",tone)
 return m
static func wall(span_in_metres:float=3.6,tint:Color=Color.WHITE,moss:float=.27):
 return material("old_stone_wall_02",span_in_metres,tint,moss,1.094,.71)
static func stone(span_in_metres:float=2.1,tint:Color=Color.WHITE,moss:float=.23):
 var m=material("dark_rock",span_in_metres,tint,moss,.914,.886)
 m.set_shader_parameter("base_lift",.217)
 return m
static func ashlar(span_in_metres:float=2.85,tint:Color=Color.WHITE,moss:float=.28):
 return material("mossy_sandstone",span_in_metres,tint,moss,.824,.63)
static func rock(span_in_metres:float=4.6,tint:Color=Color.WHITE,moss:float=.31):
 return material("lichen_rock",span_in_metres,tint,moss,1.04,.67)
static func timber(span_in_metres:float=1.82,tint:Color=Color.WHITE,moss:float=.031):
 return material("dark_wooden_planks",span_in_metres,tint,moss,.684,.08)
static func tiles(span_in_metres:float=2.45,tint:Color=Color(.62,.754,.814),moss:float=.103):
 return material("clay_roof_tiles_02",span_in_metres,tint,moss,.994,.988)
