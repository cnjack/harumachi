class_name VillageTeam
extends RefCounted
## A signed work card is part of the save. Each chapter grants one route,
## then the family may buy plots and birds in any order it can afford.
const DESK:=Vector2(12.4,-31.7)
const PUMP:=Vector2(15.94,-151.26)
const PEN:=Vector2(16.,-177.64)
const ROWS:=4
const COLUMNS:=6
const PRICE:=[0,135,225,360]
const MATERIALS:={"can_copper":{"bamboo_tube":2},"can_gold":{"bamboo_tube":3,"raw_latex":2},
	"hoe1":{"bamboo_tube":1,"banana_leaf":2},"hoe2":{"bamboo_tube":2,"raw_latex":1}}
const CHAPTERS:=[
	["一篮新菜","菜园后四畦、竹林和蕉林","岩伯把一把旧钥匙压在菜篮下。「头一茬菜能长出来，就能带你去认北边的竹林了。」","收一次菜，或帮春婆婆摘完院里的番茄。",{},80],
	["接回竹渠","山腰鸡舍和橡胶林","阿婆说，山路塌了半边，修路的人还在等竹筒饭。带点新米和香竹来，跟大伙一起上山。","交新米 1 份、香竹筒 1 个。米在菜园东边，竹筒在西北竹林。",{"rice":1,"bamboo_tube":1},100],
	["给领舞人捎个信","茶坪、山寺和山顶","阿妍托我问山腰的鸡舍还好不好。带枚鸡蛋给修路的人，或把割到的乳胶送来补雨靴吧。","交鸡蛋或生乳胶 1 份。山腰鸡舍和橡胶林都在上山路旁。",{},120],
	["荒田有了水","北坡新田","岩伯摊开旧田册。竹渠通了，北坡可以重新分田。帮忙扎好进水口，头一行六块田归你管。","交香竹筒、芭蕉叶各 1 份。领田后可在村队增购三行。",{"bamboo_tube":1,"banana_leaf":1},0],
	["鸡鸭过岭","溪谷牧场","春水漫过旧鸭棚的石阶。北坡有了第一茬收成，咱们就能沿着水路把鸡鸭接回来。","亲手收一次北坡作物，带 1 份新米回村队。",{"rice":1},180]
]
const POINTS:={"team_desk":[DESK,"村队办事处","到柜台领工单、购买种子和鸡鸭、升级农具。"],
	"team_pump":[PUMP,"北坡新田","沿竹林东路往北，到手压泵补水，去田里按 E 干活。"],
	"team_pen":[PEN,"溪谷牧场","到食槽添料、换水、照料幼禽、收蛋。"]}
const LIMITS:=[[-80.,1], [85.1,2],[142.,3],[-131.8,4],[-164.,5]]
const MAX_BIRDS:=6

static func card() -> Dictionary:
	return GameState.flags.get("village_team",{})

static func stage() -> int:
	return clampi(int(card().get("stage",3)),0,CHAPTERS.size())

static func row_ids(row: int) -> Array[String]:
	var ids: Array[String]=[]
	for i in COLUMNS:ids.append("team%d"%(row*COLUMNS+i))
	return ids

static func at(i: int) -> Vector3:
	return Vector3(4.21+1.846*(i%COLUMNS),.004,-146.8-1.884*floori(float(i)/COLUMNS))

static func near(pos: Vector3,where: Vector2) -> bool:
	return Vector2(pos.x,pos.z).distance_to(where)<=2.73

static func locked(p: Vector3) -> String:
	if p.x< -52.45 or p.x>46.25:return ""
	for gate: Array in LIMITS:
		if gate[1]<=stage():continue
		if (p.z-gate[0])*signf(gate[0])>0.:
			return "先到荷塘菜园南边的村队办「%s」　G → 村队"%CHAPTERS[stage()][0]
	return ""

static func approach(p: Vector3) -> String:
	# The pond board is within sight of the bamboo gate. G and its prompt
	# must both keep targeting the nets while the player tends them.
	if p.x< -52.45 or p.x>46.25 or PondNets.near(p):return ""
	for gate: Array in LIMITS:
		if absf(p.z-gate[0])<3.55 and gate[1]>stage():
			return "前方暂未开放　·　查看村队工单「%s」"%CHAPTERS[stage()][0]
	return ""

static func crossing(start: Vector3,end: Vector3) -> bool:
	if start.x< -52.45 or start.x>46.25:return false
	for gate: Array in LIMITS:
		var z: float=gate[0]
		if (end.z-z)*signf(z)>0. and (start.z-z)*signf(z)<=0. and stage()<gate[1]:return true
	return false

static func story_cost() -> Dictionary:
	if stage()==2:
		return {"egg":1} if GameState.unreserved_count("egg")>0 else {"raw_latex":1}
	return CHAPTERS[stage()][4] if stage()<CHAPTERS.size() else {}

static func story_block() -> String:
	var g:=GameState
	var i:=stage()
	if i>=CHAPTERS.size():return "田册已经办齐了。"
	if i==0 and int(g.flags.get("harvests",0))<1 and g.qstate("Q03")!="done":return CHAPTERS[i][3]
	if i==2 and g.unreserved_count("egg")+g.unreserved_count("raw_latex")==0:return CHAPTERS[i][3]
	if i==4 and int(card().get("north_crop",0))<1:return CHAPTERS[i][3]
	return FieldJournal.block(story_cost(),{},10)

static func sign_card(pos: Vector3,chapter: int) -> String:
	if not near(pos,DESK):return "先到村队柜台签字。"
	if chapter!=stage():return "这张工单已经交过了。"
	var why:=story_block()
	if why!="":return why
	var job: Array=CHAPTERS[chapter]
	var g:=GameState
	why=FieldJournal.exchange(story_cost(),{},10)
	if why!="":return why
	card().stage=chapter+1
	if chapter==0:g.open_plots(TerraceGarden.BEDS.slice(2),true)
	if chapter==3:
		g.open_plots(row_ids(0))
		for key in ["hoe","farm_can"]:
			if not g.has(key):g.add_item(key,1,true)
		g.refill_can()
	else:g.earn(job[5],"村队工钱")
	g.state_changed.emit()
	Audio.sting("item")
	return "已开放%s · %s"%[job[1],"六块地和农具已领" if chapter==3 else "领到 %d 生活币"%job[5]]

static func hoe_level() -> int:
	return clampi(int(card().get("hoe",0)),0,2)

static func order(pos: Vector3,what: String,quantity:=1) -> String:
	var g:=GameState
	if not near(pos,DESK):return "请到村队柜台办理。"
	if quantity!=1 and (quantity!=5 or not what.begins_with("seed_")):return "这份订单的数量不合适。"
	if what in ["can_gold","can_copper"] or what.begins_with("seed_"):
		var why:=g.buy_item(what,quantity)
		return why if why!="" else "领到了%s ×%d"%[g.item_name(what),quantity]
	var fee:=0
	var materials: Dictionary=MATERIALS.get(what,{})
	var goods: Dictionary={}
	var note:=""
	var row:=-1
	match what:
		"hoe1","hoe2":
			var n:=int(what.right(1))
			if n!=hoe_level()+1:return "请按顺序升级锄头。"
			fee=220 if n==1 else 690
			note="北坡一锄可以翻 %d 格。"%(n*2+1)
		"feed":
			goods={"feed_mix":5}
			fee=40
			note="领了五包青料。"
		"hen","duck":
			if stage()<5:return "先办完「鸡鸭过岭」。"
			if birds().size()>=MAX_BIRDS:return "牧场已经住满六只了。"
			fee=135 if what=="hen" else 175
			note="幼禽已送到溪谷牧场，记得备水和青料。"
		"land":
			if stage()<4:return "先到村队领第一行地。"
			row=rows_owned()
			if row>=ROWS:return "四行田已经领齐。"
			fee=PRICE[row]
			note="北坡第 %d 行已交给你，共六格。"%(row+1)
		_:return "没有这张订单。"
	if g.coins<fee:return "生活币还差 %d。"%(fee-g.coins)
	var blocked:=FieldJournal.exchange(materials,goods,5)
	if blocked!="":return blocked
	g.spend(fee,"村队")
	if row>=0:g.open_plots(row_ids(row))
	elif what.begins_with("hoe"):card().hoe=hoe_level()+1
	elif what in ["hen","duck"]:
		var flock:=birds()
		flock.append({"kind":what,"age":0,"trust":0,"eggs":0,"fed":-1,"petted":-1})
		card().birds=flock
	g.state_changed.emit()
	return note

static func rows_owned() -> int:
	var count:=0
	for i in ROWS:
		if GameState.plots["team%d"%(i*COLUMNS)].open:count+=1
	return count

static func birds() -> Array:
	return card().get("birds",[])

static func adults_at(bird: Dictionary) -> int:
	return 3 if bird.kind=="duck" else 2

static func basket() -> Dictionary:
	var goods: Dictionary={}
	for bird: Dictionary in birds():
		if bird.eggs<=0:continue
		var key: String="egg" if bird.kind=="hen" else "duck_egg"
		goods[key]=int(goods.get(key,0))+int(bird.eggs)
	return goods

static func tend(pos: Vector3,what: String,index: int=-1) -> String:
	if stage()<5 or not near(pos,PEN):return "到溪谷牧场的食槽旁照料鸡鸭。"
	var g:=GameState
	if birds().is_empty():return "先去村队挑一只小鸡或小鸭。"
	if not FieldJournal.can_work(5):return "先歇一晚吧。"
	if what=="water":
		if int(card().get("water",-1))==g.day:return "今天换过水了。"
		card().water=g.day
	elif what=="eggs":
		var goods:=basket()
		if goods.is_empty():return "蛋篮还是空的。"
		var why:=FieldJournal.exchange({},goods)
		if why!="":return why
		for bird: Dictionary in birds():bird.eggs=0
		FieldJournal.produce(goods)
		Audio.fx("basket")
		g.state_changed.emit()
		FieldJournal.cost(5)
		return "收进背包了 · "+FieldJournal.contents(goods)
	elif what in ["feed","pet"]:
		if index<0 or index>=birds().size():return "选一只鸡鸭。"
		var bird: Dictionary=birds()[index]
		if what=="feed":
			if bird.fed==g.day:return "今天喂过了。"
			var why:=FieldJournal.exchange({"feed_mix":1},{})
			if why!="":return why
			bird.fed=g.day
		else:
			if bird.petted==g.day:return "今天已经亲近过了。"
			bird.petted=g.day
			bird.trust=mini(6,int(bird.trust)+1)
		Audio.fx("hen_2" if bird.kind=="hen" else "basket")
	else:return "没有这项工作。"
	FieldJournal.cost(5)
	g.state_changed.emit()
	return "换上了清水。" if what=="water" else ("喂了一包青料。" if what=="feed" else "它又亲近了你一点。")

static func dusk() -> void:
	var g:=GameState
	if int(card().get("water",-1))!=g.day or int(card().get("counted",-1))==g.day:return
	card().counted=g.day
	for bird: Dictionary in birds():
		if bird.fed!=g.day:continue
		bird.age=int(bird.age)+1
		if bird.age>=adults_at(bird):
			var bonus:=1 if bird.trust>=4 and bird.petted==g.day else 0
			bird.eggs=mini(9,int(bird.eggs)+1+bonus)
