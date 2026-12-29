## A visiting character reuses a resident's performance, never their quest ID.
## These conversations describe the set and the guest's home region.
extends RefCounted
const ORDER=["ling","mu","lu","yan","su","po","chi","bai","ke","jin","lou","nia","yuan","li"]
const WORDS={
	"ling":["我在门口折了只白鸟，给第一次来的人引路。你说，鸟嘴该朝哪边？","初风台的信箱有两层。上层寄给活人，下层留给没有地址的信。每天早上，两层我都开。"],
	"mu":["借我一面朝风的墙。线穿好了，得先听听这块布会怎么响。","小孩拿旧纽扣来换风筝线。那一袋纽扣我没舍得用，整整齐齐缝在了回家的帆上。"],
	"lu":["在这里也能办一场听证。带两把椅子，背靠背摆好，谁都不用先低头。","最难办的一桩案子，是两兄弟都说船归对方。后来把船劈成两半，各做了一张饭桌。"],
	"yan":["你留了多少空地？正好，我可以抄一条长街。街名先空着，等住客自己填。","我抄了三遍同一份契约。第一遍收钱，第二遍给识字不多的人念，第三遍藏进灯座。"],
	"su":["备两只碗吧。第一碗茶要敬水。没有池子也无妨，露水还在草尖上呢。","有个孩子每晚把一盏茶放在船头。她说船夫总坐在最后，怕他一路都没喝上热的。"],
	"po":["渡口嘛，未必要靠水。两个人一前一后停下来等对方的地方，就是个好渡口。","我拉过一船空藤椅。到了对岸，椅背上的露珠一颗没掉。做了这么多年渡工，最得意的就是这趟。"],
	"chi":["给我找块石头，离床铺远些。我一兴奋，天刚亮就想抡锤。","白栖唱一声，我敲三下。年轻时嫌她老叫停。如今听不见她那一声，我连炉门都不敢开。"],
	"bai":["别急着开炉。听见了吗？这里的石头有两种声音，近处发脆，远处像在叹气。","冰面开裂之前会先拔高半个音。师父教我时，让我趴在雪地里听了一整个冬天。"],
	"ke":["这地方少了样东西。先别猜，闭眼数十下。对，少了一段没人打断的安静。","我在空钟壳里藏过一小袋豆子。夜班工人睡着了，我轻轻转一下轮，整座塔就下起了雨。"],
	"jin":["地方不错。给我留一道窄门，送夜饭的篮子能穿过去就行。","井下那班人爱把碗叠得老高。每次吊上来都晃得我心惊。偏偏这么多年，一只都没碎。"],
	"lou":["站岗先看退路。你让人从哪里进，就得想好扶着伤员从哪里出去。","卸甲那天，最年轻的一个报完名字就哭了。我们假装没听清，请他再说一遍。第二遍他说得很响。"],
	"nia":["空地给隼留着吧。它们落脚之前总要多绕两圈，看看这儿有没有藏着好吃的。","我的第一只信隼怕打雷。我只好把信揣在怀里，背着它跑过了整座断风桥。"],
	"yuan":["从这里看星，少了王城那一排屋檐。原来我算错的那颗星，一直躲在窗沿下面。","我曾把一颗慢行的光点记进星表。三夜后它转了个弯。是一艘迷路的驿舟。"],
	"li":["请你在身旁留一个空位。等会儿大家说话的时候，迟到的人也能听得清。","第一次领唱，我在空拍上出了声。老师说，没关系，下一轮你就知道自己该听谁了。"]
}
const ANSWERS=[
	["guest_day","说说你在这里的见闻","book"],
	["guest_home","讲讲家乡的风俗","map"],
	["guest_again","再聊聊这里","continue"],
	["bye","告辞","back"]
]
static func line(id:String,topic:String,area:Dictionary)->String:
	if topic=="guest_home":return area.custom
	return WORDS[id][1 if topic=="guest_day" else 0]

# The V2 file keeps only original terrain and prop types in plan.parts. Older
# installations ignore the optional table and retain their original object IDs.
# New installations restore the same ordering, including undo / redo edits.
static func archived(data:Dictionary)->Dictionary:
	if not data.has("plan"):return data
	var parts:Array=data.plan.parts
	var saved:=[]
	var guests:=[]
	for i in parts.size():
		if parts[i].type=="guest":guests.append([i,parts[i]])
		else:saved.append(parts[i])
	if guests.is_empty():return data
	var copy:=data.duplicate()
	var blueprint:Dictionary=data.plan.duplicate()
	blueprint.parts=saved
	blueprint.visitors=guests
	copy.plan=blueprint
	return copy

static func number(value)->bool:return (value is float or value is int) and is_finite(float(value))

static func expand(data:Dictionary)->bool:
	if not data.get("plan") is Dictionary or not data.plan.has("visitors"):return true
	var p:Dictionary=data.plan
	if not p.get("parts") is Array or not p.visitors is Array or p.visitors.size()>ORDER.size():return false
	var occupied:={}
	for part in p.parts:
		if not part is Dictionary:return false
		if not number(part.get("x")) or not number(part.get("z")):return false
		if part.get("type")=="object" or part.get("k") in ["spike","poison","lava"]:
			occupied[Vector2(part.x,part.z)]=true
	for entry in p.visitors:
		if not entry is Array or entry.size()!=2 or not entry[1] is Dictionary:return false
		var d:Dictionary=entry[1]
		if d.get("type")!="guest" or d.get("k") not in ORDER:return false
		if not number(entry[0]) or not number(d.get("x")) or not number(d.get("z")):return false
		if entry[0]<0 or entry[0]>1000000:return false
		var at:=Vector2(d.x,d.z)
		# An older editor may have placed an object or painted a hazard
		# where a guest used to stand. Its newer edit has priority.
		if occupied.has(at):continue
		p.parts.insert(clampi(int(entry[0]),0,p.parts.size()),d)
		occupied[at]=true
	p.erase("visitors")
	return true
