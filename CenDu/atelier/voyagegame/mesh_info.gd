extends SceneTree
func _initialize():
 for k in ["ImporterMesh","ArrayMesh","SurfaceTool","Mesh","MeshInstance3D","GeometryInstance3D"]:
  for m in ClassDB.class_get_method_list(k,true):
   if "lod" in m.name or "surface" in m.name and k=="ImporterMesh":
    var a=[]
    for v in m.args:a.append(v.name)
    print(k,".",m.name,"(",a,")")
 quit()

