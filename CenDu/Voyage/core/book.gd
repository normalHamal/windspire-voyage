## Windspire's balance data. A hit's force is independent from the number of HP lost.
extends RefCounted

const HP := 96
const MANA := 100
const STEP := 1.0 / 60.0
const WEAPONS := ["stick","spear","bow","sword"]
const QUICK := ["water","apple","cure","tonic","ember"]
# A weapon and a defensive shield are always assigned. Accessories may be removed.
const REMOVABLE := ["足具","护符","腕具"]
const ORDER := ["sword","stick","spear","bow","buckler","water","apple","cure","arrow",
	"reed","cleats","cinder","jade","mirror","ward","feather","tonic","ember","heart","sigil","sun"]
const ITEMS := {
	"sword":["霰 · 归汀长剑","武器","按住攻击，或在收剑前接上下一式。截潮斜劈，挑月反挑，落钟踏步重斩。重击能破盾。","斩击  21 至 37","rare"],
	"stick":["榉木棍","武器","近身横扫，能同时打中多个目标。连续出招第三击可击倒守卫。","横扫  16 至 30","plain"],
	"spear":["逐岚长枪","武器","枪尖的距离优势适合牵制。等敌人举盾结束，重击可破开防线。","刺击  20 至 34","fine"],
	"bow":["白羽弓","武器","按住攻击拉弓，松开发射。蓄满后射程与冲击增强，命中头部伤害更高。","蓄力  14 至 40","fine"],
	"buckler":["橡木圆盾","护盾","面向敌人举盾，抵挡攻击。命中前一瞬举盾可弹反，令对手失衡。","格挡  90%","plain"],
	"water":["山泉水","补给","喝下清凉的山泉。可在风灯旁补满水壶。","灵力  +55","plain"],
	"apple":["红蜜果","补给","咬下一口甘甜的山果。吃东西时会被攻击打断。","生命  +36","plain"],
	"cure":["解毒露","补给","清除体内毒素并解除中毒，短时间内隔绝毒池。","抗毒  18 秒","fine"],
	"arrow":["羽箭","弹药","使用白羽弓时自动消耗。点亮风灯或击败守卫可补充。","白羽弓弹药","plain"],
	"reed":["芦苇长靴","足具","鞋底用中空芦苇编成。装备时不会陷入泥泞。","泥泞减速免疫","fine"],
	"cleats":["霜齿钉靴","足具","鞋底装有短而锋利的冰爪。在冰面停步时能牢牢抓住地面。","冰面打滑免疫","fine"],
	"cinder":["烬石护符","护符","由熔岩凝成的红色结晶，能抵消绝大部分熔岩灼伤。","熔岩伤害  -90%","rare"],
	"jade":["青羽面罩","护符","风灵的羽毛过滤瘴气，还能加快毒素自然消散的速度。","毒素积累免疫","rare"],
	"mirror":["折光重盾","护盾","在冰封庭院中淬炼。完全抵消正面格挡伤害，弹反的时机更宽松。","格挡  100%","rare"],
	"ward":["磐岩护腕","腕具","古代卫士的护腕。抵挡冲击时，后退和硬直减轻一级。","格挡冲击  -1","rare"],
	"feather":["不落之羽","护身","携带时自动消耗。触碰钉刺或坠入云海时，免死一次并返回安全处。","自动生效  1 次","rare"],
	"tonic":["踏云药剂","补给","饮下后脚步轻盈，能安全踏过钉刺，也不会陷入泥中。","踏云  20 秒","rare"],
	"ember":["耐热香露","补给","涂抹后暂时隔绝熔岩的热量。","耐热  25 秒","fine"],
	"heart":["灵泉之心","秘宝","风庭留下的礼物。获得时立即提升最大生命，并恢复所有生命。","最大生命  +12","rare"],
	"sigil":["双翼风印","秘宝","沼泽与霜烬台的风印。找齐两枚即可解除断风桥前的封印。","队伍共享","rare"],
	"sun":["天轮金羽","秘宝","风重新吹过这座群岛。你可以留在这里继续探索，或在造境中改写群岛。","圣所通关纪念","rare"],
}
const FOES := {
	# name, hp, height, speed, radius, pursuit distance, reach
	"scout":["苔面斥候",56,1.62,2.65,.42,11.,2.18],
	"archer":["棘羽弓手",46,1.77,2.32,.42,14.,13.5],
	"guard":["赤角盾卫",86,1.95,2.22,.51,11.,2.55],
	"elite":["霜誓骑士",242,2.68,2.95,.65,15.,3.35],
	"boss":["缚风王",540,4.65,2.45,1.04,19.,4.8]
}
const FLOORS := {
	"grass":["草甸","91bb59"],"stone":["石道","b7b9a5"],"wood":["木板","b57949"],
	"mud":["泥泞","8a5736"],"ice":["冰面","77deed"],"lava":["熔岩","ec5127"],
	"poison":["毒池","9646b2"],"spike":["钉刺","5e6579"],"void":["云海","26435b"]
}
const HAZARD := {
	"mud":"陷入泥泞  ·  移速下降","ice":"冰面湿滑  ·  留意惯性","lava":"熔岩灼烧",
	"poison":"毒素累积","spike":"致命钉刺"
}
const IMPULSE := [
	# hurt, block, knockback speed, camera pitch, camera roll, hit-stop
	[.356,.16,2.2,.039,.027,.026],
	[.637,.34,5.4,.105,.085,.051],
	[1.12,.63,10.0,.24,.21,.082]
]
const MOVES := {
	# wind-up | active | recovery | damage | force | reach | arc half-angle | impulse
	"tide":[12./30,4./30,6./30,21,0,2.6,73.,.79],
	"crescent":[6./30,4./30,9./30,24,1,2.56,77.,.89],
	"bellfall":[13./30,4./30,20./30,37,2,2.73,43.,1.49],
	"sunder":[14./30,5./30,14./30,43,2,2.93,78.,1.74],
	"sweep":[4./30,3./30,7./30,16,0,2.55,67.,.58],
	"return":[5./30,4./30,7./30,19,1,2.56,71.,.49],
	"crush":[9./30,4./30,13./30,30,2,2.64,58.,1.27],
	"jab":[.174,.097,.278,20,0,3.83,22.,.66],
	"riposte":[.198,.113,.27,23,1,3.78,30.,.78],
	"lance":[.33,.135,.435,34,2,4.23,24.,1.54],
	"heavy":[14./30,5./30,14./30,39,2,3.2,65.,1.23],
	"thrust":[.465,.12,.478,45,2,4.76,29.,1.86],
	"release":[2./30,2./30,10./30,14,0,25.,2.,0.],
	"wind":[12./30,4./30,14./30,46,2,8.7,67.,0.],
	"swipe":[.45,.14,.55,10,0,2.27,62.,.85],
	"chop":[.72,.13,.68,21,1,2.52,52.,1.55],
	"bolt":[.82,.12,.84,12,0,22.,2.,0.],
	"bash":[.39,.14,.51,12,1,2.51,59.,1.16],
	"cut":[.54,.14,.63,16,1,2.89,62.,1.33],
	"cleave":[.87,.18,.77,27,2,3.6,67.,1.89],
	"dash":[.72,.23,.64,19,1,4.4,34.,4.07],
	"whirl":[.68,.25,.6,19,1,3.97,159.,.54],
	"smite":[1.03,.185,.9,33,2,5.56,57.,2.26],
	"quake":[1.39,.23,1.15,30,2,7.3,180.,0.],
	"swing":[.81,.23,.65,23,1,5.07,96.,.58],
	"rush":[.88,.22,.71,27,2,5.,39.,5.27],
}
const STRIKES := {
	"tide":"截潮","crescent":"挑月","bellfall":"落钟","sunder":"断山",
	"sweep":"横扫","return":"回击","crush":"砸地","heavy":"裂石",
	"jab":"初刺","riposte":"挑刺","lance":"突进","thrust":"破阵",
	"release":"放箭","wind":"裂风"
}
const ACTION_LABEL := {
	"hurt":"受击","down":"倒地","rise":"起身","stagger":"被弹反","block":"格挡","guard":"举盾",
	"glide":"折空","roll":"翻滚","draw":"拉弓","dead":"阵亡","drink":"饮用","eat":"进食","wind":"裂风",
	"sun":"风佑","cast":"施法","leap":"跃起","parry":"完美弹反","break":"破防","swap":"切换"
}
const TIMERS := {
	"water":[.5,28./30],"apple":[11./30,.8],"cure":[.5,28./30],"tonic":[.5,28./30],"ember":[.5,28./30]
}
const Hall=preload("res://core/pavilion.gd")
const Market=preload("res://fair/catalog.gd")
const FAIR:=Market.ORDER
const Visitors=preload("res://core/visitors.gd")
const KEEP := ["rampart","fanlight","standard","lancet","gatehouse","belfry","bastion","turret","needle",Hall.KEY]
const PROPORTIONS := {"arch":.53,"gatehouse":.56,"lancet":.69,"turret":.624,"needle":.61,"bastion":.607,"belfry":.51}
static func scale_of(key:String)->float:return PROPORTIONS.get(key,1.)
const TOOLS := [
	["地表",["grass","stone","wood","mud","ice","poison","lava","spike","bridge"]],
	["构筑",["pillar","wall","arch","lantern","fir","maple","rock","shrub","crate","flag","camp","chest"]],
	["机关",["axe","hammer"]],
	["生灵",["scout","archer","guard","elite","boss","spawn"]],
	["城堡",KEEP],
	["访客",Visitors.ORDER],
	["街市",FAIR]
]
const PROPS := {
	"atrium":Hall.NAME,
	"fair_mail":"纸鸟驿","fair_oath":"誓灯案","fair_mint":"双盏药柜","fair_forge":"霜烬炉摊",
	"fair_bell":"夜班钟架","fair_guard":"卸甲隼架","fair_star":"星盘谱台","fair_goods":"驿路货栈",
	"rampart":"垛墙","fanlight":"尖窗墙","standard":"旗帜墙","gatehouse":"王城门楼","lancet":"尖拱门",
	"turret":"蓝顶塔","needle":"尖顶塔","bastion":"堡垒塔","belfry":"大钟楼","pillar":"断柱","arch":"遗迹拱门","wall":"岩墙","lantern":"风灯柱","maple":"金叶树",
	"fir":"杉树","rock":"岩石","shrub":"灌木","crate":"补给木箱","flag":"风幡","camp":"风灯存点",
	"chest":"宝箱","axe":"摆斧","hammer":"摆锤","spawn":"出生点","bridge":"单边桥","erase":"移除"}
const LOOT := ["supplies","reed","cleats","cinder","jade","mirror","ward","heart","feather"]
const PRIZES := {
	"welcome":{"reed":1,"cleats":1,"apple":2,"cure":2,"ember":2,"arrow":10},
	"mire":{"sigil":1,"jade":1,"feather":1,"water":1,"tonic":1},
	"frost":{"sigil":1,"cinder":1,"heart":1,"tonic":1,"arrow":12},
	"knight":{"mirror":1,"ward":1,"heart":1,"apple":2,"arrow":12},
	"relic":{"heart":1,"mirror":1,"feather":2,"tonic":2,"arrow":16},
	"cache":{"feather":2,"tonic":2,"apple":1,"arrow":8},
	"supplies":{"apple":2,"water":2,"cure":2,"tonic":1,"ember":2,"arrow":12}
}
const TEAM_COLOR := ["62ecd0","ffac62","94bfff","ff92a7"]
static func label(k:String)->String:
	if FLOORS.has(k): return FLOORS[k][0]
	if FOES.has(k): return FOES[k][0]
	if ITEMS.has(k): return ITEMS[k][0]
	return PROPS.get(k,"补给")
static func flat(p:Vector3)->Vector2: return Vector2(p.x,p.z)
static func v3(p:Vector2,h:float=0.)->Vector3: return Vector3(p.x,h,p.y)
static func front(yaw:float)->Vector2: return Vector2(sin(yaw),-cos(yaw))
static func bearing(v:Vector2)->float: return atan2(v.x,-v.y)
static func smooth(t:float)->float:
	t=clampf(t,0.,1.)
	return t*t*(3.-2.*t)
static func safe(k:String)->bool: return k in ["grass","stone","wood"]
static func serial(p:Vector3)->Array: return [p.x,p.y,p.z]
static func unserial(a:Array)->Vector3: return Vector3(a[0],a[1],a[2])
static func interval(seconds:float)->String:
	return "%02d:%02d:%02d" % [int(seconds/3600),int(seconds/60)%60,int(seconds)%60]

