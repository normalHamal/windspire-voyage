## The Unsent Letters. Authored people, region traditions, reply conditions and two resolutions.
extends RefCounted
const B=preload("res://core/book.gd")
const F=preload("res://core/fighter.gd")
const ORDER=["haven","court","fen","kiln","bell","keep","spire"]
const AGES=["浮陆元年","失重的海","七座山顶拔地而起。司钟官称，七口铜钟将群山悬在云上。此后每年涨潮，七地各寄一封回信，交由王城核对存活者的名字。"]
const PROLOGUE="云海历四一二年。长风驿收到一只湿透的邮袋，袋里装着四百年前的七封信。收信人写着你的名字。寄信的归汀城，早已从所有地图上消失。"
const PURPOSE="岑渡，替七地收回七枚印信。去天轮圣所找守谱人黎昼，让沉在云下的城听见答复。"
const AREAS={
	"haven":{"title":"长风驿","place":"初风台","epithet":"折纸为帆","tint":"69e0c6","folk":["ling","mu"],
		"past":"群山升空时，送盐的船改装成了驿舟。长风驿的百户人家至今共用一面屋顶，唯独给失踪的船留着一根空桅。",
		"custom":"家里有人远行，留下的人就把第一封回信折成白鸟。鸟头向海，便是在替尚未归来的人认路。",
		"clue":"第一封信里夹着盐晶。水迹还没干，像是昨天才落的雨。","quest":"湿透的邮袋","task":"打开初风台的行装箱，找乔翎收信。",
		"gift":"借风","effect":"空中再跳一次，消耗 12 点灵力。落地后可再次使用。","icon":"feather"},
	"court":{"title":"誓灯自由市","place":"回声庭","epithet":"背灯作证","tint":"fbc467","folk":["lu","yan"],
		"past":"昔日的露天法庭如今挤满布商和抄书人。判词由围观者复述三次，才算在城里生效。有人靠售卖沉默发了家。",
		"custom":"签契约的两人背靠同一盏灯，先念出对方最怕失去的东西。说错一个字，合约就推到明天。",
		"clue":"旧契约上的墨被刮掉过。透着灯看，还能辨出第八枚城印。","quest":"借来的证词","task":"击败回声庭的三名守卫，找芦霁作证。",
		"gift":"回响","effect":"完美弹反时放出冲击波，对周围 4.5 米内的敌人造成 18 点伤害。","icon":"mirror"},
	"fen":{"title":"苇舟泽国","place":"沉翠沼","epithet":"客饮第二盏","tint":"c9df76","folk":["su","po"],
		"past":"泽国没有地契。芦根连成的岛每晚都在漂，靠一条古渡的缆绳分东西。制药人从紫色瘴水里蒸出最清的露。",
		"custom":"客船靠岸，主人先把第一盏茶倒进水里，让水下的人也有一份。第二盏才递给来客。",
		"clue":"渡绳在逆流时绷紧，绳尾拴着一只刻有归汀船号的铜环。","quest":"绳尾的归客","task":"取出沉翠风印，把铜环上的船号念给苏苒。",
		"gift":"澄息","effect":"有毒素或中毒时喝水能同时解毒，额外恢复 24 点生命。灵力已满也能喝。","icon":"cure"},
	"kiln":{"title":"霜烬山邦","place":"霜烬台","epithet":"雪里藏火","tint":"ff9971","folk":["chi","bai"],
		"past":"火山与冰川共享一条矿脉。开炉前，唱雪人得把脚下细微的破裂声译成音阶。能听懂它的人有权叫停整座矿场。",
		"custom":"新婚的两家互换一块冰、一块煤。来年春融，若煤仍留在对方炉边，就把余火送给无家可归的人。",
		"clue":"炉膛里藏着反铸的钟文。每消去一个名字，浮陆便上升一寸。","quest":"逆刻钟铭","task":"取出霜烬风印，把模具交给赤砧辨认。",
		"gift":"踏烬","effect":"地面翻滚时点亮靴底，接下来的 2.5 秒免疫熔岩灼伤。","icon":"cinder"},
	"bell":{"title":"悬钟王领","place":"悬钟堡","epithet":"留出第十三响","tint":"ffa74b","folk":["ke","jin"],
		"past":"王领的升降笼从前直下云海。旧王下令封井后，运信的齿轮被接到刑具上。下层的检修工仍会给困在井底的人送饭。",
		"custom":"午夜报时只敲十二响。钟匠随后停手十息，给卡在齿轮间的亡者留一次回答的机会。",
		"clue":"分流轮上有一圈新磨痕。井底有人用铁棒一下一下，敲出了驿路的暗号。","quest":"空拍十息","task":"在钟王上庭击败司钟长，转动分流轮，再找西厅的柯时。",
		"gift":"折空","effect":"腾空后按翻滚，沿移动方向空中突进一次。消耗 16 点灵力，落地后恢复。","icon":"ward"},
	"keep":{"title":"苍隼卫境","place":"风铸回廊","epithet":"卸甲行名","tint":"9bbdf1","folk":["lou","nia"],
		"past":"铠甲有名字，披甲的人却只有编号。近卫队世代看守通天长桥，保管被王庭宣布不存在的八百一十三副旧甲。",
		"custom":"退役者把头盔盛满山泉，倒映自己的脸。在同袍面前说出真名后，才算重新成为一个自由人。",
		"clue":"旧册的最后一页缝在披风内衬。第八百一十三个名字是岑渡。","quest":"盔中倒影","task":"击败霜誓骑士，向楼珀报出真名。",
		"gift":"卸势","effect":"被击倒 0.18 秒后按跳跃，快速受身起立，并获得短暂无敌。","icon":"buckler"},
	"spire":{"title":"天轮旧都","place":"天轮圣所","epithet":"无声合唱","tint":"e0b3ff","folk":["yuan","li"],
		"past":"旧王把声音封进天轮，化作执斧的缚风王。只要没人念出归汀的名字，七地就永悬天上。四百年过去，守谱人仍坐在空席旁。",
		"custom":"每次合唱，众人都会空出一段旋律，谁也不许填补。如今只剩一个人记得那一段该唱哪座城。",
		"clue":"岑渡是最后一艘驿舟的名字。每一任领航人接过邮袋，也一并继承了它的名字。","quest":"第八个声部","task":"战胜缚风王，带天轮金羽去见冥鸢。",
		"gift":"归航","effect":"每次在风灯休整后，可抵消一次致命伤并回到安全处，恢复 40% 生命。","icon":"sun"}
}
const CAST={
	"ling":{"name":"乔翎","job":"飞信领航人","bio":"急性子，嘴上好胜，暗地里替新手改了所有坠落记录。","x":-1.98,"z":24.57,"h":1.704,"angle":2.636,
		"hello":"喂，岑渡！右边那只红箱子，先打开它。里面有双能在沼泽里跑的靴子，还有我替你捂了一路的信。",
		"story":"我试过把纸鸟折得特别尖，盼它飞快些。穆叔说，头太尖的鸟穿得过风，却会扎破收信人的手。",
		"offer":"这封信说，海面还有风。来，我教你踩住第二股气流。别怕摔，我数到三就松手……三！",
		"after":"上天那一下归我，往哪儿落由你定。北走是回声庭。想探悬钟堡，就从行装箱旁往东过桥。"},
	"mu":{"name":"穆南风","job":"补帆匠","bio":"少言，念旧。修一艘船只收一枚旧纽扣。","x":5.21,"z":19.74,"h":1.781,"angle":3.628,
		"hello":"别踩线。来，把掌心摊开。这根羽毛是从你父亲的旧帆里拆下来的。",
		"story":"我缝过十三面叫岑渡的船帆。一面比一面小。到你这一任，只剩一条红围巾。别嫌它短。",
		"offer":"遇上致命的钉刺，它能托住你一回。至于我的工钱，下回带枚纽扣来。","after":"针脚朝里。风大的时候，记得捂住领口。","item":"feather"},
	"lu":{"name":"芦霁","job":"誓灯执剑人","bio":"严守程序，连道歉都要留一份签名的副本。","x":4.526,"z":-4.721,"h":1.793,"angle":3.886,
		"hello":"来人报上姓名。很好，岑渡。三名王卫占住了法庭，等他们离开，你就是我的第三位证人。",
		"story":"此地的灯都没有背面。签完名转过身，藏在身后的东西便会落到别人眼里。我藏过一纸赦令。",
		"offer":"证词成立。用盾面把来剑送回，再借周围石墙的回声震开追兵。来，听这一响。",
		"after":"那份赦令写着，归汀全城无罪。我再也不把它揣在袖子里了。"},
	"yan":{"name":"言砚","job":"契书摊主","bio":"怕麻烦又爱插嘴，擅长从改过的字里猜出旧案。","x":-6.183,"z":2.572,"h":1.805,"angle":1.122,
		"hello":"要一份清白证明吗？两文钱就好。噢，是你。那张你们家四百年前就付过了。",
		"story":"老法官常说，世上没有抹得干净的墨。我在八道折痕里拼出第八枚印，归汀的印。",
		"offer":"这卷芦草是拿来吸墨的。垫进鞋里过泥地也好用，你拿去试试。","after":"有空回来，我给你抄一份真实的族谱。工本费另计。","item":"reed"},
	"su":{"name":"苏苒","job":"掌露医师","bio":"细心、寡言，问诊前会先尝一滴病人喝的水。","x":-27.982,"z":-.821,"h":1.663,"angle":1.173,
		"hello":"先别喝。你壶口有紫斑。去西边取风印时，记下铜环上的数字，我在等一只船。",
		"story":"我们把第一盏茶倒给水下的人。儿时我以为母亲在哄我，后来水面浮上来一片剥好的橘子皮。",
		"offer":"零七一。是外婆那艘药船。把盐留在舌根，慢慢咽。以后哪怕中了毒，清水也能救你。",
		"after":"我会多留一副茶碗。药船上的孩子们，如今应该也都当了外婆。"},
	"po":{"name":"泊爷","job":"末班渡工","bio":"说话爱绕弯，夜班从不落下岸边最后一个人。","x":-38.872,"z":-3.62,"h":1.757,"angle":2.63,
		"hello":"上船？脚底下这一大片就是。我们这儿的岛会漂，不过它大概没告诉你。",
		"story":"一头系苇舟，一头系归汀。要是下面真空了，我把缆绳一割，谁在夜里把结打了回来？",
		"offer":"带上这瓶露水。见着紫泡沫先别逞强，喝一口再走。","after":"下回过河，记得带两只碗。我想再请老朋友喝一盏。","item":"cure"},
	"chi":{"name":"赤砧","job":"封炉匠长","bio":"嗓门大，手很稳。全山只有他会给铁器唱摇篮曲。","x":38.7,"z":-2.912,"h":1.888,"angle":3.759,
		"hello":"别摸！那炉模还烫着。你去东尽头的箱子摸块风印来，我要看看谁动过钟铭。",
		"story":"给铁胚唱歌，它降温就慢一点。给我唱歌？省省吧，我耳朵里还响着十七把锤子呢。",
		"offer":"看，字是反的。上面说抹掉一人，群山升高一寸。把这块火种嵌进靴底，翻身就起效。",
		"after":"要我再造一口这种钟，我宁可把整座山上的锤子熔成汤勺。"},
	"bai":{"name":"白栖","job":"唱雪人","bio":"听觉敏锐，常为一声很轻的异响打断庆典。","x":28.889,"z":-5.69,"h":1.708,"angle":2.692,
		"hello":"嘘。脚下的冰刚刚唱错了一个音。沿着北边走，靠近火池之前先用香露。",
		"story":"当年我叫停过一次开炉，匠长把我骂哭了。第二天，炉子底下裂出一道能吞下十个人的缝。",
		"offer":"这瓶香露能让你穿过熔岩。余下的几滴替我带给赤砧，他又把手烫伤了。","after":"冰里也有钟声。你听，有人轻轻敲了三下。","item":"ember"},
	"ke":{"name":"柯时","job":"末席钟匠","bio":"机灵、爱炫技。遇到难过的事情，就开始大声数齿轮。","x":25.957,"z":22.273,"h":1.736,"angle":2.54,
		"hello":"一，二，停！西厅的冰下面有压板。穿过三摆悬廊，贴着滚石坡边走。替我转动上庭西北角的分流轮。",
		"story":"第十三响永远没人敲。我哥哥掉进井里那天，底下却多响了一声。从那以后，我把每个夜班都换给了自己。",
		"offer":"刚才井底敲的是“已收到”。太好了……九十七，九十八。呐，学我把那十息折起来，人在半空也能横移。",
		"after":"上庭西南那根红杆能松开笼锁。想去霜烬台，就坐上升降笼。记得替我问好。"},
	"jin":{"name":"付烬","job":"守井逃兵","bio":"粗声粗气，极爱护新人。替死去的工友给家里寄钱。","x":54.692,"z":-13.423,"h":1.823,"angle":1.439,
		"hello":"别喊我长官。往上走的人一个比一个高兴，往下走的人却要先数好自己的手指。",
		"story":"封井令盖了十二个印。我拿斧头砍断传动索，没救下钟匠，只换回井底的三下回敲。",
		"offer":"拿这瓶踏云药。要是跌进暗渠，看见两根金链就攀上去。南边还有检修坡能通炉室。","after":"瞧，升降笼下去了。它总算又载起了活人。","item":"tonic"},
	"lou":{"name":"楼珀","job":"卸甲统领","bio":"习惯发号施令，却总把最危险的差事写在自己名下。","x":4.41,"z":-32.916,"h":1.861,"angle":4.117,
		"hello":"站直。你过桥时，背后始终露着一道缝。击败冰场上的霜誓骑士，再来向我报到。",
		"story":"我卸甲那年，头盔里的水冻住了。我对着冰喊了三遍自己的名字，才想起还有一个姓。",
		"offer":"岑渡，到。名册的最后一行正等着你。倒地时先收肩，再借膝盖的劲站起来。别把性命交给盔甲。",
		"after":"八百一十三副甲，我擦了三十年。今天起，每一副都配得上自己的名牌。"},
	"nia":{"name":"妮娅","job":"隼信骑手","bio":"记性极好，方向感极差。给每只隼起了两个名字。","x":-4.119,"z":-42.611,"h":1.674,"angle":2.349,
		"hello":"你见着一只叼红线的隼吗？它叫向南。啊，往北飞了？那就是向南。",
		"story":"王庭的甲片都刻编号。我把抄来的名字缝进披风里，羽毛落到谁头上，今天就替谁念一遍。",
		"offer":"挑个果子吧。这个最红，留给你。剩下那些……向南！别把篮子也叼走！","after":"要进圣所了？看住自己的名字。谁来讨都不许给。","item":"apple"},
	"yuan":{"name":"冥鸢","job":"观星司祭","bio":"冷静，爱较真。为了核实一颗星的消失，守了九年长夜。","x":-7.427,"z":-76.056,"h":1.788,"angle":2.391,
		"hello":"我没有看错。昨晚云下多了一排星。它们会移动，会靠岸，还会在风大的时候熄灭。",
		"story":"旧王把自己的声音交给天轮，剩下一副持斧的躯壳。若能让它停下，我们就能听见云下的船笛。",
		"offer":"这根金羽是归汀最后一艘驿舟的船首饰。每到一盏风灯，它都能记住一条回家的路。",
		"after":"七封回信齐了，就去找黎昼。他说自己看不见天光，却认得每一种黎明。"},
	"li":{"name":"黎昼","job":"末代守谱人","bio":"温和、迟疑。总把最想问的话藏在一段很长的沉默后面。","x":6.826,"z":-61.512,"h":1.803,"angle":4.524,
		"hello":"我守着第八个声部，等了六十一年。假如你能替七地各收回一枚印信，我就把空白的这一页交给你。",
		"story":"归汀造了七口钟，把山上的人送出洪潮。旧王却抹去造钟者的名字，好让群岛永远留在高处。",
		"offer":"这是最后一次排练时剩下的泉水。我们唱到归汀二字，才发现整座宫殿都在下沉。","after":"让七地一起下沉，或让每个人都记住云下的名字。无论选哪一条，我都会替你起第一个音。","item":"water"}
}
const EPILOGUES={
	"moor":{"title":"群山归港","desc":"拆下七口钟，让浮陆在百日内缓慢降向海面。","text":"第一百天清晨，初风台碰到了水。穆南风拆下最后一面风帆，缝成八张桌布。归汀的孩子用炭笔在桌布上画出七座山，地图终于有了海岸线。","answer":"涨潮了，岑渡。把船拴好，一起来吃早饭。"},
	"voices":{"title":"万家和声","desc":"七地轮唱归汀的名字，把托起浮陆的力量分给每一盏灯。","text":"当夜，七地八百一十三扇窗依次亮起。每人只需记住一个名字，便能换来一日浮力。升降笼穿过云底，带回一袋温热的面包和下一年的信。","answer":"今晚轮到我守灯。你先睡吧，下一班船要到黎明才来。"}
}

# Small, personal consequences of the courier's choice, kept separate from one-time rewards.
const HOMECOMING={
	"ling":["我把自己那页坠落记录撕了。第一次靠岸脚打滑，可不能让穆叔看见。","听！屋顶那阵雨全是纸鸟。阿禾嫌我折的喙太尖，每只都给按平了。"],
	"mu":["把围巾留给你。八块桌布，就缺一圈红边？我自有别的布。","岸上来了一袋旧纽扣。每颗都写着船名。看来明年的活儿全接满了。"],
	"lu":["第八席见证人可以出庭了。我带了两份道歉书。第三份留在这儿，给那盏灯。","今晚由我读名册。读错的罚站。我已经站了半宿，倒也不冤。"],
	"yan":["要一张新地契吗？退潮露出来的地，涨潮就退钱。我把这行字写大了些。","我把灯油钱写进城里的账。最会卖沉默的那三家，这回谁都没出声。"],
	"su":["外婆的药箱靠岸了。最下面有一包橘皮。嗯，给你一半。","药船又送了一篮橘子。小心，每一张果皮里面，都写了一个要记住的名字。"],
	"po":["头一回两岸都站着人，等我从这头划到那头。你说，我先接谁呢？","这回绳子的两头都有人守着。有人拉两下就开船，拉三下呢？三下是说晚安。"],
	"chi":["炉膛进了海风。铁胚睡不着，我就改唱船歌。怎么，你还真想听？","我是个打铁的，哪会唱合声？我就敲一下。你看，整条街都跟得上。"],
	"bai":["潮声比炉底那道裂纹低半个音。先别生火。我要把它们分清楚。","昨夜第七条街唱快了一拍。我没叫停。第八条街等了他们一下。"],
	"ke":["一、二、三……哥，你慢点儿！谁说我在数齿轮？我在数他还剩几颗牙。","第十三响刚敲完，下一班就送来了两个馒头。一个烫手，一个……也烫手。"],
	"jin":["抚恤钱让他们退回来了。信上骂我，说哪有人给活人发这个。骂得好。","夜班的名单别交给柯时。他又把自己的名字写了七遍。拿来，我替他值两晚。"],
	"lou":["准你离队。还有……若在岸上碰见我，就叫楼珀。别立正。","今夜没有岗哨。点名的人站在灯前，答到的人站在云下。换班时，双方互道一声辛苦。"],
	"nia":["向南真的飞到了南边！等一等，它叼回来的是北码头的鱼干。","我给隼腿上各系一张名签。这条腿去，这条腿回。它比我认路，不会念错的。"],
	"yuan":["九年的观测表全得重画。星星留在原处。动的是我们。","昨夜我数到八百一十二盏灯，正要报警。后来才想起，我手里也提了一盏。"],
	"li":[EPILOGUES.moor.answer,EPILOGUES.voices.answer]
}

# The left sleeve of the journal holds each letter and its undated marginalia.
const LETTERS={
	"haven":["给领航人","寄自归汀北码头 · 封港前一日","小渡，早上送出去的纸鸟又回来了。它带着一粒盐，\n正好够祖父给一颗蛋调味。我打赌天上的盐比这里贵。\n你把船借给山上的人吧，帆不够大，拆了我的红被单也行。","等风转过来，你就把鸟头冲着海。我知道哪扇窗是咱家的。","阿禾，北码头晒盐户的女儿","纸角叠着一只鸟。它的喙被人小心地按平了。"],
	"court":["请代为出庭","寄自归汀公堂 · 洪潮第三夜","公堂的灯快灭了。王庭要我在判词上签字，说归汀人私自毁坏了钟舌。\n我造过那七根钟舌。铜是好铜，木是好木，\n唯独王冠底下那道新刻的槽，我从来没有见过。","这封信连同我的印章交给你。若有一天他们肯让灯转过来，劳烦你念给旁听的人。","邱澜，第八席见证人","印泥里有三枚指纹。第三个人是站在灯背后的孩子。"],
	"fen":["别割断渡绳","寄自七一号药船 · 大雾","老船长要我每过一里就打一个结。我数到第六十一个结时，忽然看见底下还有灯。船上的人说那是我们的倒影，可我伸手去摸，水里有人把我的手握住了。","绳不够长，我把衣裳全撕了。\n你要是从上头看见一截青布，拴牢，别割。","阿蒲，药船见习渡工","铜环的内壁有一处深痕，像是有人用牙咬住它，才空出双手去拉绳。"],
	"kiln":["请停一炉","寄自归汀下厂 · 交班前","这几天钟模里多出许多倒写的字。\n夜班把模子翻过来，认出第一个是他母亲的名字。\n他跑回家，院门从里面上了锁，邻居却问，那座空院子哪来的人？","我把模子藏进风印里了。岑渡，要是下次想不起我，替我敲敲走廊上第三块冷砖。","明叔，当夜掌火的老匠","纸背有片焦黑的手印。沾一点水，指缝里渗出没化完的雪。"],
	"bell":["第十三响","寄自归汀升降井 · 夜班","每到午夜，头顶传来十二响。我叫孩子们别说话，拿铁棒在闸门上敲第十三下。昨天有人回敲了！那个人不会打驿路的暗号，但他一口气回了九十六响。","要是他还在听，帮我说声谢谢。还有，饭篮子里头的汤撒了。\n下回能不能放两个馒头？","井下炊事班，六人同署","页脚新添了一行歪歪扭扭的小字。哥，馒头到了。"],
	"keep":["不合身的盔甲","寄自归汀旧营 · 撤离日","今天发甲时，弟弟钻进了我的盔甲里。你也知道他有多瘦。\n长官让我们报编号，他从我的胸甲里把自己的名字喊得响亮极了。全队都笑了。","岑渡，等你到山上查名册，别把最后那行划掉。\n那一行留给来接我们的船。","李杏，旧营第八百一十二号","信纸撕自一面旧旗。沿着针孔拆开，两个孩子的身高还记在上头。"],
	"spire":["空着的那一拍","寄自归汀听潮台 · 无日期","我试过用七种声音托起一座小山，唱到天亮，嗓子里都是血。\n后来一个卖花的人路过，替我接了半句。\n原来只要有人愿意接下去，就没有谁非得一直唱。","船长，我把第八段留给你。想落地，就把钟放下来。想留下，就去敲第一家的门。","汀声，天轮初代守谱人","落款旁还有一笔极淡的墨。岑渡号，准予返航。"]
}
const READY={
	"ling":"让你久等了，岑渡。信上的油墨都洇开了，只有你的名字一个字也没花。拆开看吧。",
	"lu":"三名王卫已经撤出法庭。岑渡，请上前一步。我要当着你的面，宣读一份迟了四百年的赦令。",
	"su":"你手里的风印上，果然扣着一枚铜环。朝亮处举。告诉我，锈迹底下的船号是多少？",
	"chi":"做得好！把风印放在这面镜子跟前。看看那些凹进去的字，谁敢说这只是一块炉模？",
	"ke":"断开了！那些吃人的东西全都停下了。别急，把耳朵贴在墙上……等到第十三响。",
	"lou":"霜誓骑士已经放下了武器。摘下头盔吧，驿使。告诉我，你自己的名字。",
	"yuan":"缚风王倒下了。你听，宫殿外又传来船笛。现在，请代我接过一件失而复得的东西。"
}
var met:Dictionary={}
var seals:Dictionary={}
var presents:Dictionary={}
var regions:Dictionary={}
var route:=""
var tracked:=""
var ending:=""
var speaking:=""
var visit:=""
var seat:=0
var pending:=false
var subject:=""
var last_receipt:=""
var final_cut:=.0
var portraits:Dictionary={}
static func realm(id:String)->String:
	if id in ["drain","pendulum","forge","climb","choir","lift"]:return "bell"
	if id=="bridge":return "keep"
	return id if AREAS.has(id) else "haven"
static func homeland(person:String)->String:
	for r in ORDER:
		if person in AREAS[r].folk:return r
	return "haven"
static func guest(part:Dictionary,at:Vector3)->Dictionary:
	var role:String=part.k
	var cast:Dictionary=CAST[role]
	return {"id":part.id,"role":role,"name":"访客 · "+cast.name,"pos":at,"height":cast.h,"angle":PI-float(part.rot)*PI*.5}
func _visitors(land):
	for part in land.plans.parts:
		if part.type!="guest" or not CAST.has(part.k) or land.landmarks.has(part.id):continue
		var at:Vector3=land.position(part.x,part.z)
		if at.y<=land.VOID or land.blocked(B.flat(at),at.y,.27) or land.material(B.flat(at)) in ["lava","spike","poison","void"]:continue
		var person:=guest(part,at)
		land.townsfolk.append(person)
		land.landmarks[part.id]=person
func populate(land,d:Dictionary):
	if land.custom:
		_visitors(land)
		return
	met=d.get("met",{}).duplicate()
	seals=d.get("seals",{}).duplicate()
	presents=d.get("presents",{}).duplicate()
	regions=d.get("regions",{"haven":true}).duplicate()
	ending=d.get("ending","")
	tracked=d.get("tracked","")
	if AREAS.has(d.get("route","")):route=d.route
	for id in CAST:
		var data:Dictionary=CAST[id]
		var pos:Vector3=land.position(data.x,data.z)
		if pos.y<=land.VOID or land.blocked(B.flat(pos),pos.y,.27):
			pos=land.safe_spawn(pos)
		var body={"id":id,"name":data.name,"height":data.h,"pos":pos,"angle":data.angle}
		land.townsfolk.append(body)
		land.landmarks[id]=body
	_visitors(land)
func snapshot()->Dictionary:
	return {"met":met.duplicate(),"presents":presents.duplicate(),"seals":seals.duplicate(),"regions":regions.duplicate(),"ending":ending,"tracked":tracked,"route":route}
func done(s,r:String)->bool:
	match r:
		"haven":return s.opened.has("start")
		"court":return s.fallen.has("s0") and s.fallen.has("s1") and s.fallen.has("s2")
		"fen":return s.opened.has("west")
		"kiln":return s.opened.has("east")
		"bell":return s.gears.solved.has("diverter")
		"keep":return s.fallen.has("knight")
		"spire":return s.victory
	return false
func can_learn(s,id:String)->bool:
	if not CAST.has(id):return false
	var r:=homeland(id)
	return id==AREAS[r].folk[0] and not seals.has(r) and done(s,r)
func can_give(id:String)->bool:
	return CAST.has(id) and CAST[id].has("item") and not presents.has(id)
func can_choose()->bool:return seals.size()==ORDER.size() and ending==""
func learn(s,id:String)->bool:
	if visit!="" or not can_learn(s,id):return false
	var r:=homeland(id)
	seals[r]=true
	s.refresh_targets()
	last_receipt="习得「"+AREAS[r].gift+"」    "+AREAS[r].effect
	for p in s.players:
		p.tip("习得「"+AREAS[r].gift+"」  ·  印信 %d / 7" % seals.size(),4.)
	s.signal_at("lamp",s.players[seat].pos,id)
	s.save_point()
	return true
func give(s,id:String)->bool:
	if visit!="" or not can_give(id):return false
	presents[id]=true
	s._share(CAST[id].item,1)
	last_receipt="全队获得  ·  "+B.label(CAST[id].item)+" × 1"
	s.signal_at("chest",s.players[seat].pos,id)
	s.save_point()
	return true
func decide(s,key:String)->bool:
	if visit!="" or not can_choose() or speaking!="li" or not EPILOGUES.has(key):return false
	ending=key
	if tracked=="li":tracked=""
	s.refresh_targets()
	s.signal_at("victory",s.players[seat].pos,"concord")
	s.save_point()
	return true
func begin(s,p:F,body:Dictionary):
	if pending or speaking!="":return
	pending=true
	visit=body.id if body.has("role") else ""
	speaking=body.get("role",body.id)
	seat=p.index
	p.body_yaw=B.bearing(B.flat(body.pos-p.pos))
	p.lock=""
	p.velocity=Vector2.ZERO
	subject="hello"
	last_receipt=""
	if visit!="":
		s.signal_at("tick",body.pos,p.id)
		return
	met[body.id]=true
	if ending!="" or has_reward(body.id):subject="after"
	elif can_learn(s,body.id):subject="ready"
	if tracked==body.id and route=="":tracked=""
	s.refresh_targets()
	s.save_point()
	s.signal_at("tick",body.pos,p.id)
func finish(s):
	if visit=="" and speaking!="" and seat<s.players.size():
		var actor:F=s.players[seat]
		actor.invincible=maxf(actor.invincible,.571)
	speaking=""
	visit=""
	pending=false
func options(s)->Array:
	var result:=[]
	if speaking=="":return result
	if visit!="":return B.Visitors.ANSWERS.duplicate(true)
	var d:Dictionary=CAST[speaking]
	var r:=homeland(speaking)
	if can_learn(s,speaking):result.append(["learn","接回信，学会「"+AREAS[r].gift+"」","check"])
	elif can_give(speaking):result.append(["present","收下「"+B.label(d.item)+"」","chest"])
	if seals.has(r) and speaking==AREAS[r].folk[0]:result.append(["ceremony","回看授印","camera"])
	if speaking=="li" and can_choose():result.append(["choice","给归汀的回信","book"])
	if speaking=="li" and ending!="":result.append(["recall","重读终章","book"])
	if not d.has("item") and not seals.has(r) and not can_learn(s,speaking):result.append(["task","询问「"+AREAS[r].quest+"」","target"])
	result.append(["story","听听这里的旧事","book"])
	result.append(["bye","告辞","back"])
	return result
func has_reward(id:String)->bool:
	if not CAST.has(id):return false
	return presents.has(id) if CAST[id].has("item") else seals.has(homeland(id))
func line()->String:
	if speaking=="":return ""
	if visit!="":return B.Visitors.line(speaking,subject,AREAS[homeland(speaking)])
	if subject=="ready":return READY[speaking]
	if subject=="task":return AREAS[homeland(speaking)].task+"  "+AREAS[homeland(speaking)].effect
	if subject=="after" and ending!="":return HOMECOMING[speaking][0 if ending=="moor" else 1]
	return CAST[speaking].get(subject,CAST[speaking].hello)
func marked(id:String,region:="")->bool:
	return id==tracked and (region=="" or route==region or (route=="" and seals.has(region)))
func pin(s,id:String,region:="")->bool:
	if not s.land.landmarks.has(id) or (region!="" and not AREAS.has(region)):return false
	var cancel:=marked(id,region)
	tracked="" if cancel else id
	route="" if cancel or seals.has(region) else region
	s.refresh_targets()
	s.save_point()
	return true

func advance_route(s):
	# A region follows the work the local asked for. A named resident is a
	# single visit and is cleared as soon as the conversation opens.
	if route!="":
		if seals.has(route):
			route=""
			tracked="li" if can_choose() else ""
		else:tracked=waypoint(s,route)
	if tracked!="" and (not s.land.landmarks.has(tracked) or s.opened.has(tracked) or s.fallen.has(tracked) or s.gears.solved.has(tracked)):
		tracked=""
		route=""

func waypoint(s,r:String)->String:
	var folk:Array=AREAS[r].folk
	if r=="spire" and can_choose():return "li"
	if seals.has(r):
		if not presents.has(folk[1]):return folk[1]
		return folk[0]
	if done(s,r):return folk[0]
	# A route through a closed gate leads to its keys, then resumes the
	# selected destination. Explicit portrait pins still point to the person.
	if r in ["keep","spire"]:
		if s.land.unlocked<2:
			if not s.opened.has("west"):return waypoint(s,"fen")
			if not s.opened.has("east"):return waypoint(s,"kiln")
		if r=="spire" and not s.fallen.has("knight"):return "knight"
	match r:
		"haven":return "start"
		"court":
			for id in ["s0","s1","s2"]:
				if not s.fallen.has(id):return id
		"fen","kiln":
			var box:String="west" if r=="fen" else "east"
			var guard:String=s.land.landmarks[box].guard
			return guard if guard!="" and not s.fallen.has(guard) else box
		"bell":return "diverter" if s.fallen.has("marshal") else "marshal"
		"keep":return "knight"
		"spire":return "titan"
	return folk[0]
