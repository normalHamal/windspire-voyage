extends SceneTree
const Desk=preload("res://desk/desk.gd")
const Table=preload("res://desk/table.gd")
const Replies=preload("res://desk/stationery.gd")
const Coffer=preload("res://sealcase/case.gd")
const Ritual=preload("res://desk/ritual.gd")
const Main=preload("res://main.gd")
func _initialize():
 print("INK READY ",Replies.CENTRE," ",Table.BOX," ",Coffer.seat(1)," ",Desk!=null," ",Main!=null)
 quit()
