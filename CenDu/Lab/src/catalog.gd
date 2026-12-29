extends RefCounted
const GROUPS=[
 ["Idle","Walk","Run","Jump","Crouch_Down","Crouch_Idle","Crouch_Walk","Crouch_Up"],
 ["Sword_Combo","Sword_01","Sword_02","Sword_03","Recover_01","Recover_02"],
 ["Hit_Light","Hit_Medium","Hit_Heavy"]]
const SHELVES=["身法","剑术","受击"]
const TITLE={
 "Idle":"候风待机","Walk":"步行","Run":"奔跑","Jump":"跳跃",
 "Crouch_Down":"下蹲","Crouch_Idle":"蹲姿待机","Crouch_Walk":"蹲行","Crouch_Up":"起身",
 "Sword_Combo":"三式连斩","Sword_01":"截潮   ·   斜劈","Sword_02":"挑月   ·   上挑","Sword_03":"落钟   ·   重斩",
 "Recover_01":"一式收剑","Recover_02":"二式收剑",
 "Hit_Light":"轻击   ·   偏肩","Hit_Medium":"中击   ·   退步","Hit_Heavy":"重击   ·   跪地"}
const SPEED=[.25,.5,1.,1.5]
const SWATCHES=[
 ["海青","114958","外袍"],["朱红","BB2725","披巾"],["栗棕","643524","皮带"],["风化银","899BA8","肩甲"],["旧金","D3A05D","镶边"],["孔雀石绿","159E98","耳坠"]]
const EVENTS={
 "Sword_Combo":[[10,"引剑"],[16,"截潮"],[26,"换刃"],[32,"挑月"],[53,"举剑"],[58,"落钟"],[79,"收势"]],
 "Sword_01":[[10,"引剑"],[16,"截潮"],[23,"接二式"]],
 "Sword_02":[[5,"换刃"],[10,"挑月"],[20,"接三式"]],
 "Sword_03":[[12,"举剑"],[17,"落钟"],[38,"收势"]],
 "Hit_Light":[[5,"偏肩"],[10,"卸力"],[17,"回正"]],
 "Hit_Medium":[[7,"后仰"],[15,"退步"],[30,"回正"]],
 "Hit_Heavy":[[9,"后仰"],[19,"失衡"],[32,"触地"],[53,"起身"]],
 "Jump":[[8,"屈膝"],[11,"蹬地"],[20,"上升"],[30,"下落"],[35,"缓冲"],[46,"站稳"]]}
static func group_for(key:String)->int:
 for i in GROUPS.size():
  if GROUPS[i].has(key):return i
 return 0
static func phase(key:String,t:float):
 if key in EVENTS:
  for s in EVENTS[key]:
   if t<s[0]:return s[1]
 return TITLE.get(key,"")

