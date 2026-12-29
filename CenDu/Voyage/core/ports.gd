## Device-bound input latches. Menu actions and gameplay presses share the same source.
extends RefCounted
const KB=-1
const KEYS=-2
const NONE=-99
const KEYMAP={
	KEY_W:"up",KEY_S:"down",KEY_A:"left",KEY_D:"right",KEY_SHIFT:"sprint",KEY_SPACE:"jump",
	KEY_CTRL:"crouch",KEY_ALT:"roll",KEY_E:"interact",KEY_TAB:"lock",KEY_F:"heavy",
	KEY_Q:"skill",KEY_R:"heal",KEY_1:"stick",KEY_2:"spear",KEY_3:"bow",KEY_4:"sword",KEY_C:"use",
	KEY_Z:"quick_prev",KEY_X:"quick",KEY_H:"water",KEY_G:"food",KEY_V:"cure",KEY_T:"next",
	KEY_I:"bag",KEY_B:"build",KEY_M:"map",KEY_ESCAPE:"pause",KEY_F5:"save",KEY_F9:"slots",
	KEY_F2:"book",KEY_F1:"guide",KEY_F11:"screen"
}
const SECOND={
	KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",KEY_RIGHT:"right",
	KEY_U:"panleft",KEY_O:"panright",KEY_P:"panup",KEY_SEMICOLON:"pandown",
	KEY_ENTER:"attack",KEY_BACKSPACE:"guard",KEY_SLASH:"jump",KEY_PERIOD:"roll",KEY_COMMA:"interact",
	KEY_BRACKETRIGHT:"next",KEY_BRACKETLEFT:"lock",KEY_L:"skill",KEY_APOSTROPHE:"bag",
	KEY_K:"use",KEY_J:"quick",KEY_BACKSLASH:"heavy",KEY_N:"heal",KEY_MINUS:"crouch",KEY_EQUAL:"sprint"
}
const MOUSE={
	MOUSE_BUTTON_LEFT:"attack",MOUSE_BUTTON_RIGHT:"guard",MOUSE_BUTTON_MIDDLE:"lock",
	MOUSE_BUTTON_WHEEL_UP:"prev",MOUSE_BUTTON_WHEEL_DOWN:"next",MOUSE_BUTTON_XBUTTON1:"roll",
	MOUSE_BUTTON_XBUTTON2:"heavy"
}
const PAD={
	JOY_BUTTON_A:"interact",JOY_BUTTON_X:"jump",JOY_BUTTON_Y:"attack",JOY_BUTTON_B:"roll",
	JOY_BUTTON_LEFT_SHOULDER:"skill",JOY_BUTTON_RIGHT_SHOULDER:"heavy",
	JOY_BUTTON_DPAD_LEFT:"prev",JOY_BUTTON_DPAD_RIGHT:"next",JOY_BUTTON_DPAD_UP:"quick",
	JOY_BUTTON_DPAD_DOWN:"use",JOY_BUTTON_LEFT_STICK:"sprint",JOY_BUTTON_RIGHT_STICK:"lock",
	JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"bag"
}
const PAD_MENU={
	JOY_BUTTON_A:"accept",JOY_BUTTON_B:"back",JOY_BUTTON_X:"extra",JOY_BUTTON_Y:"more",
	JOY_BUTTON_LEFT_SHOULDER:"before",JOY_BUTTON_RIGHT_SHOULDER:"after",
	JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_DPAD_LEFT:"left",
	JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_START:"start",JOY_BUTTON_BACK:"select",
	JOY_BUTTON_RIGHT_STICK:"stick",JOY_BUTTON_LEFT_STICK:"leftstick"
}
const KB_MENU={
	KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",KEY_ESCAPE:"back",KEY_BACKSPACE:"back",
	KEY_DOWN:"down",KEY_UP:"up",KEY_LEFT:"left",KEY_RIGHT:"right",
	KEY_W:"up",KEY_A:"left",KEY_S:"down",KEY_D:"right",KEY_Q:"before",KEY_E:"after",
	KEY_X:"extra",KEY_Y:"more",KEY_TAB:"select",KEY_F2:"book",KEY_F1:"guide",KEY_F11:"screen"
}
var layout:Array=[KB]
var opts:Dictionary={}
var buttons:Dictionary={}
var taps:Dictionary={}
var sticks:Dictionary={}
var mouse:=Vector2.ZERO
var last:=KB
var auto_device:=KB
var latch:Dictionary={}
var paused:Dictionary={}
var synthetic:Dictionary={}
var locks:Dictionary={}
var repeat_at:Dictionary={}
var seen_time:=0.
var using_mouse:=true

static func name_for(device:int)->String:
	if device==KB:return "键盘与鼠标"
	if device==KEYS:return "方向键区"
	if device==NONE:return "待加入"
	return "手柄 "+str(device+1)
func model_name(device:int)->String:
	return Input.get_joy_name(device) if device>=0 else ""
static func key_hint(device:int,action:String)->String:
	var map:Dictionary={
		"interact":["E",",","A"],"attack":["鼠标左键","回车","Y"],"guard":["鼠标右键","退格","LT"],"roll":["Alt",".","B"],"crouch":["Ctrl","-","LS"],
		"skill":["Q","L","LB"],"lock":["Tab","[","RS"],"jump":["空格","/","X"],"bag":["I","'","View"],
		"next":["滚轮","]","→"],"use":["C","K","↓"],"quick":["X","J","↑"],"heal":["R","N","LT+LB"],"pause":["Esc","Esc","Menu"],
		"map":["M","Esc","Menu"],"build":["B","Esc","Menu"],"heavy":["F","反斜线","RB"]
	}
	if not map.has(action):return action
	return map[action][0 if device==KB else (1 if device==KEYS else 2)]
func setup(players:Array,settings:Dictionary):
	layout=players.duplicate()
	auto_device=layout[0] if not layout.is_empty() else KB
	opts=settings
	reset()
func reset():
	mouse=Vector2.ZERO
	buttons.clear()
	taps.clear()
	sticks.clear()
	latch.clear()
	repeat_at.clear()
	locks.clear()
func forget_taps():
	mouse=Vector2.ZERO
	taps.clear()
func device_for(i:int)->int:
	return auto_device if layout.size()==1 else layout[i]
func slot(dev:int)->int:
	if layout.size()==1:return 0 if dev!=KEYS or layout[0]==KEYS else -1
	return layout.find(dev)
func visit(dev:int):
	if dev==KEYS and not layout.has(KEYS):return
	# A reassigned arrow-key seat can be the last traveller. Let it reclaim
	# focus after using Esc or the mouse, just like an attached controller.
	if layout.size()==1:auto_device=dev
	last=dev
	using_mouse=false
func set_button(dev:int,k:String,down:bool):
	if k=="":return
	if not buttons.has(dev):buttons[dev]={}
	if down:
		if not buttons[dev].has(k):
			if not taps.has(dev):taps[dev]={}
			taps[dev][k]=true
			visit(dev)
		buttons[dev][k]=true
	else:buttons[dev].erase(k)
func feed(ev:InputEvent)->int:
	var dev:=KB
	if ev is InputEventKey:
		if ev.echo:return NONE
		var key:Key=ev.physical_keycode if ev.physical_keycode!=KEY_NONE else ev.keycode
		if SECOND.has(key):dev=KEYS
		var value:String=SECOND.get(key,"") if dev==KEYS else KEYMAP.get(key,"")
		set_button(dev,value,ev.pressed)
	elif ev is InputEventJoypadButton:
		dev=ev.device
		set_button(dev,PAD.get(ev.button_index,""),ev.pressed)
	elif ev is InputEventJoypadMotion:
		dev=ev.device
		if not sticks.has(dev):sticks[dev]={}
		sticks[dev][ev.axis]=ev.axis_value
		if absf(ev.axis_value)>.39:visit(dev)
		if ev.axis==JOY_AXIS_TRIGGER_LEFT:set_button(dev,"guard",ev.axis_value>.42)
		if ev.axis==JOY_AXIS_TRIGGER_RIGHT:set_button(dev,"attack",ev.axis_value>.39)
	elif ev is InputEventMouseButton:
		var value:String=MOUSE.get(ev.button_index,"")
		set_button(KB,value,ev.pressed)
		if ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:set_button(KB,value,false)
		using_mouse=true
		last=KB
	elif ev is InputEventMouseMotion:
		mouse+=ev.screen_relative if ev.screen_relative!=Vector2.ZERO else ev.relative
		if ev.relative.length()>.01:
			using_mouse=true
			last=KB
			if layout.size()==1:auto_device=KB
	else:return NONE
	return dev
func axis(dev:int,k:int)->float:return float(sticks.get(dev,{}).get(k,0.))
func stick(dev:int,x:int)->Vector2:
	var raw:=Vector2(axis(dev,x),axis(dev,x+1)).limit_length()
	var eps:float=opts.get("deadzone",.182)
	if raw.length()<=eps:return Vector2.ZERO
	return raw.normalized()*((raw.length()-eps)/(1.-eps))
func move(dev:int)->Vector2:
	if dev>=0:return stick(dev,JOY_AXIS_LEFT_X)
	var down:Dictionary=buttons.get(dev,{})
	return Vector2(float("right" in down)-float("left" in down),float("down" in down)-float("up" in down)).limit_length()
func frame(dt:float,index:int)->Dictionary:
	var dev:=device_for(index)
	var tap:Dictionary=taps.get(dev,{}).duplicate()
	taps.erase(dev)
	var hold:Dictionary=buttons.get(dev,{}).duplicate()
	var look:=Vector2.ZERO
	var inv:float=-1. if opts.get("inverse",false) else 1.
	if dev==KB:
		look=Vector2(mouse.x,-mouse.y*inv)*.00229*float(opts.get("sensitivity",1.))
		mouse=Vector2.ZERO
	elif dev==KEYS:
		look=Vector2(float("panright" in hold)-float("panleft" in hold),float("panup" in hold)-float("pandown" in hold))*Vector2(2.18,1.6*inv)*dt
	else:
		var v:=stick(dev,JOY_AXIS_RIGHT_X)
		look=v*(v.length()*.61+.39)*Vector2(3.18,-2.41*inv)*float(opts.get("pad",1.))*dt
		if "guard" in hold and "skill" in tap:
			tap.erase("skill")
			tap.heal=true
		if "sprint" in tap:
			if move(dev).length()<.1:tap.crouch=true
			else:locks[dev]=not locks.get(dev,false)
		if move(dev).length()<.1:locks[dev]=false
		hold.erase("sprint")
		if locks.get(dev,false):hold.sprint=true
	return {"walk":move(dev),"look":look,"hold":hold,"tap":tap,"source":dev}
func frames(dt:float)->Array:
	var f:=[]
	for i in layout.size():f.append(frame(dt,i))
	return f
func nav(ev:InputEvent)->String:
	if ev is InputEventKey and ev.pressed:
		var k:Key=ev.physical_keycode if ev.physical_keycode!=KEY_NONE else ev.keycode
		var cmd:String=KB_MENU.get(k,"")
		if ev.echo and cmd not in ["up","down","left","right"]:return ""
		if cmd!="":using_mouse=false;last=KB
		return cmd
	if ev is InputEventJoypadButton and ev.pressed:
		visit(ev.device)
		return PAD_MENU.get(ev.button_index,"")
	if ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var key:int=ev.device*20+ev.axis
		if absf(ev.axis_value)<.29:
			latch.erase(key)
			repeat_at.erase(key)
		elif absf(ev.axis_value)>.62 and not latch.has(key):
			var cmd:="before" if ev.axis==JOY_AXIS_TRIGGER_LEFT else "after"
			if ev.axis==JOY_AXIS_LEFT_X:cmd="right" if ev.axis_value>0 else "left"
			if ev.axis==JOY_AXIS_LEFT_Y:cmd="down" if ev.axis_value>0 else "up"
			latch[key]=cmd
			repeat_at[key]=Time.get_ticks_msec()+336
			visit(ev.device)
			return cmd
	return ""
func repeat_nav()->String:
	var now:=Time.get_ticks_msec()
	for key in latch:
		if now>=repeat_at.get(key,0) and latch[key] in ["up","down","left","right"]:
			repeat_at[key]=now+141
			last=int(key/20)
			return latch[key]
	return ""
func rumble(i:int,weak:float,strong:float,length:float):
	if i<0 or i>=layout.size() or not opts.get("vibration",true):return
	var dev:=device_for(i)
	if dev>=0 and Input.get_connected_joypads().has(dev):
		Input.start_joy_vibration(dev,weak,strong,length)

