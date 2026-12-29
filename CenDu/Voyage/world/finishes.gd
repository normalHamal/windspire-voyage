## Material instances are shared by the main scene, the builder and the prologue.
extends RefCounted
const TIMEWORN=preload("res://shaders/antique.gdshader")
const Masonry=preload("res://nature/masonry.gd")
const SURFACES={
 "grass":["grass_path_3","forest_ground_04",2.716],
 "stone":["mossy_cobblestone","grass_path_3",3.844],
 "wood":["dark_wooden_planks","grass_path_3",1.817],
 "mud":["forest_ground_04","grass_path_3",2.568],
 "ice":["mossy_sandstone","lichen_rock",2.391],
 "lava":["lichen_rock","grass_path_3",2.483],
 "poison":["forest_ground_04","lichen_rock",2.187],
 "spike":["lichen_rock","grass_path_3",1.647]
}
var materials:Dictionary={}
func base(mat:ShaderMaterial,k:String):
 var pair= SURFACES[k]
 Masonry.maps(mat,pair[0],"under")
 Masonry.maps(mat,pair[1],"dust")
 mat.set_shader_parameter("metres",pair[2])
 if k=="stone":mat.set_shader_parameter("depth_field",load("res://nature/mossy_cobblestone/mossy_cobblestone_disp_1k.jpg"))
func material(key:String="castle")->ShaderMaterial:
 if key in materials:return materials[key]
 var m:=ShaderMaterial.new()
 var setup={}
 match key:
  "hall":setup={"size":3.172,"cutaway":.326,"lightness":1.047}
  "village":
   m.shader=preload("res://shaders/village.gdshader")
   Masonry.maps(m,"old_stone_wall_02","block")
   Masonry.maps(m,"lichen_rock","crag")
   for pair in [["wood","dark_wooden_planks"],["tile","clay_roof_tiles_02"]]:
    var base_path="res://nature/%s/%s_"%[pair[1],pair[1]]
    m.set_shader_parameter(pair[0]+"_diff",load(base_path+"diff_1k.jpg"))
    m.set_shader_parameter(pair[0]+"_nor",load(base_path+"nor_gl_1k.jpg"))
   m.set_shader_parameter("soil_diff",load("res://nature/grass_path_3/grass_path_3_diff_1k.jpg"))
  "mechanism":setup={"local_space":true,"masonry":.26,"grit":.589,"size":1.491,"lightness":1.211}
  "timber":setup={"masonry":.24,"grit":.846,"size":2.184,"lightness":1.052}
  "guild":setup={"local_space":true,"masonry":.11,"grit":.529,"size":1.251,"lightness":1.231}
  "glass":setup={"masonry":.11,"emission":.57,"grit":.247,"size":1.26}
  "cliff":m=Masonry.rock(5.614,Color(1.201,1.176,1.122),.316)
  "ashlar":m=Masonry.ashlar(2.525,Color(1.158,1.097,.987),.319)
  "field":m=Masonry.wall(3.651,Color(1.123,1.127,1.104),.312)
  "rock":m=Masonry.stone(2.225,Color(1.314,1.287,1.261),.297)
  "planks":m=Masonry.timber(2.518,Color(1.597,1.417,1.242),.093)
  "tiles":m=Masonry.tiles(2.64,Color(.672,.893,1.013),.106)
 if m.shader==null:
  m.shader=TIMEWORN
  Masonry.maps(m,"old_stone_wall_02","block")
  m.set_shader_parameter("weather",key in ["hall","castle"])
  Masonry.maps(m,"dark_wooden_planks","wood")
  Masonry.maps(m,"clay_roof_tiles_02","tile")
  Masonry.maps(m,"lichen_rock","grit")
  for k in setup:m.set_shader_parameter(k,setup[k])
 materials[key]=m
 return m
func prop(key:String)->ShaderMaterial:
 if key in ["gatehouse","arch","wall","pillar","obelisk","broken","rampart","bastion","lancet","turret","stack","belfry"]:return material("castle")
 if key in ["axe","hammer","arrow","camp","chest","anvil","orrery","letterbox","lantern","folio","wheelshop","ferry","airmail","crate","flag","font","post"]:return material("guild")
 if key in ["stone1","stone2","stone3","stone4","rock"]:return material("rock")
 return null

