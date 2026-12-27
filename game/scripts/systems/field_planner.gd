class_name FieldPlanner
extends RefCounted
## Read-only projections of plots and food in the bag. Choosing a dish saves
## only a bookmark. Materials needed by an errand are never counted twice.
const SOURCES:={
	"bamboo_tube":["harvest_bamboo","青竹林 · 取香竹筒"],
	"rice":["harvest_rice","寨北舂米或割稻"],
	"mint":["home","家门前 · 摘薄荷"],
	"lemongrass":["home","家门前 · 剪香茅草"],
	"banana_leaf":["harvest_leaf","芭蕉林 · 剪叶"],
	"lime":["harvest_lime","青柠园 · 摘果"],
	"egg":["harvest_coop","鸡舍 · 喂饱过夜"],
	"hill_chicken":["harvest_coop","鸡舍 · 每喂两次"],
	"duck_egg":["paddy_board","稻花田 · 巡田两晚"],
	"fish_crucian":["pond_south","南岸 · 全天"],
	"pond_shrimp":["pond_east","东岸 · 全天"],
	"fish_tilapia":["pond_west","西岸 · 全天"],
	"fish_loach":["pond_west","西岸 · 6–10 或 16–24 时"],
	"fish_lotus":["pond_west","西岸 · 7–9 或 17–19 时"]
}
const LAND:={"terrace":["荷塘菜园","plot_bed4"],"yard":["家门口的菜地","home"],"farm":["河边菜园","plots"],"greenhouse":["农园温室","plots"],"courtyard":["榕树庭院","courtyard"]}

static func overview() -> Dictionary:
	var menus: Dictionary={}
	for region: String in LAND:
		menus[region]={"open":0,"free":0,"ripe":0,"dry":0,"filled":0,"weeds":0}
	for pid: String in GameState.plots:
		var plot: Dictionary=GameState.plots[pid]
		if not plot.open:continue
		var record: Dictionary=menus[GameState.plot_region(pid)]
		record.open+=1
		match GameState.plot_state(pid):
			"ripe":record.ripe+=1
			"tilled":record.free+=1
			"wild":record.weeds+=1
			_:
				if plot.water:record.filled+=1
				else:record.dry+=1
	return menus

static func land_text(land: Dictionary) -> String:
	var text:=PackedStringArray()
	for id: String in ["ripe","dry","filled","free","weeds"]:
		if int(land[id])<=0:continue
		var status: String={"ripe":"可收","dry":"缺水","filled":"湿润","free":"空畦","weeds":"待锄"}[id]
		text.append(status+str(int(land[id])))
	return "　".join(text)

static func hens() -> String:
	var g:=GameState
	var work:=PackedStringArray()
	if VillageFood.ready():work.append("有蛋")
	elif not HillFlock.today("fed"):work.append("喂食")
	if not HillFlock.today("water"):work.append("换水")
	if int(HillFlock.read().get("compost_at",g.day+1))<=g.day:work.append("收肥")
	if HillFlock.age() in [0,1]:work.append("孵化中" if HillFlock.age()==0 else "雏鸡")
	return "、".join(work) if not work.is_empty() else "今天饱了"

static func nets() -> String:
	var names:=PackedStringArray()
	for i in 2:
		var net:=PondNets.get_net(i)
		var state:="空"
		if PondNets.ready(net):state="起网"
		elif not net.is_empty():
			state="喂食" if not PondNets.fed(net) else ("清网" if not PondNets.washed(net) else "已喂")
		names.append(PondNets.NAMES[i]+state)
	return "　".join(names)

static func paddy() -> String:
	if not RicePaddy.planted():return "明天插秧" if GameState.daily.get("paddy_picked",false) else "米换秧苗"
	if RicePaddy.ripe():return "割稻起鱼"
	var depth:=RicePaddy.depth()
	if depth==0:return "引水 · 宜"+str(RicePaddy.DEPTH[RicePaddy.WANTED[RicePaddy.stage()]])
	return str(RicePaddy.STAGES[RicePaddy.stage()])+(" · 小鸭回窝" if RicePaddy.patrolled() else " · 可以巡田")

static func dishes() -> Array[String]:
	var result: Array[String]=[]
	for id: String in GameState.recipes_db:
		if GameState.recipe(id).has("source"):result.append(id)
	return result

static func marked() -> String:
	var tag:=str(GameState.flags.get("wish_dish",""))
	return tag if tag in dishes() else ""

static func pin(id: String) -> void:
	if id=="" or id==marked():
		GameState.flags.erase("wish_dish")
	elif id in dishes():GameState.flags.wish_dish=id

static func origin(id: String) -> Array:
	if SOURCES.has(id):return SOURCES[id]
	if GameState.crops_db.has(id):
		# Prefer a crop the player can already pick.
		for pid: String in GameState.plots:
			if GameState.plots[pid].crop==id and GameState.plot_state(pid)=="ripe":
				var dest: Array=LAND[GameState.plot_region(pid)]
				return [dest[1],dest[0]+" · 可收"]
		return ["plot_bed4","菜园 · 种 %d 天"%int(GameState.crop_def(id).days)]
	return ["home","回家做菜"]

static func meal(id: String) -> Dictionary:
	if id not in dishes():return {}
	var plan:={"needs":{},"steps":[],"minutes":0,"missing":{}}
	var available: Dictionary={}
	_expand(id,plan,available,[])
	for item: String in plan.needs:
		var gap:=int(plan.needs[item])-GameState.unreserved_count(item)
		if gap>0:plan.missing[item]=gap
	return plan

static func _expand(id: String,plan: Dictionary,available: Dictionary,stack: Array) -> void:
	if id in stack:return
	var recipe:=GameState.recipe(id)
	for material: String in recipe.inputs:
		var n:=int(recipe.inputs[material])
		var held:=int(available.get(material,GameState.unreserved_count(material)))
		var used:=mini(n,held)
		available[material]=held-used
		var count:=n
		if GameState.recipe(material).has("source"):
			for k in n-used:_expand(material,plan,available,stack+[id])
			count=used
		if count>0:plan.needs[material]=int(plan.needs.get(material,0))+count
	plan.steps.append(id)
	plan.minutes+=int(recipe.minutes)
