class_name GardenStore
extends RefCounted
## Lift a plant without cloning its rewards. Two trays can hold active
## roots. The plant keeps earned care, the ground keeps its crop history
## and any water tube. Time off the ground never grows a crop for free.
const CARE:=["rotated","border","pollen"]
const PLANT:=["crop","days","fert","boost","regrown"]

static func tray(i: int) -> Dictionary:
	return GameState.flags.get("root_trays",{}).get(str(i),{})

static func can_move(pos: Vector3,id: String,i: int) -> String:
	if not TerraceGarden.near(pos) or id not in TerraceGarden.BEDS or i not in [0,1]:return "先到荷塘菜园选好菜畦。"
	var stage:=GameState.plot_state(id)
	if stage=="ripe":return "这畦成熟了，先收菜再移栽。"
	if stage in ["wild","locked"]:return "这块地还不能种。"
	if stage=="tilled" and tray(i).is_empty():return "这畦和苗盘都是空的。"
	if not FieldJournal.can_work(4):return "天晚了，明天再来。"
	return ""

static func move(pos: Vector3,id: String,i: int) -> String:
	var why:=can_move(pos,id,i)
	if why!="":return why
	var g:=GameState
	var incoming:=tray(i)
	var outgoing: Dictionary={}
	var p: Dictionary=g.plots[id]
	var soil:=TerraceGarden.get_info(id)
	if p.crop!="":
		outgoing={"wet_day":g.day if p.water else -1}
		for key: String in PLANT:outgoing[key]=p.get(key,false)
		for key: String in CARE:
			if soil.has(key):outgoing[key]=soil[key]
	for key: String in CARE:
		soil.erase(key)
		if incoming.has(key):soil[key]=incoming[key]
	p.crop=str(incoming.get("crop",""))
	p.days=int(incoming.get("days",0))
	p.water=g.weather=="rain" or int(incoming.get("wet_day",-1))==g.day
	for key: String in ["fert","boost","regrown"]:p[key]=bool(incoming.get(key,false))
	var rack: Dictionary=g.flags.get("root_trays",{})
	if outgoing.is_empty():rack.erase(str(i))
	else:rack[str(i)]=outgoing
	g.flags.root_trays=rack
	TerraceGarden.store(id,soil)
	if not incoming.is_empty():FieldJournal.record("transplanted")
	g.plots_changed.emit()
	FieldJournal.cost(4)
	Audio.fx("soil")
	if incoming.is_empty():return "%s暂放在苗盘里。菜畦可以改种了。"%g.item_name(outgoing.crop)
	return "移栽了%s。%s"%[g.item_name(p.crop),"根部还是湿润的。" if p.water else "记得给它浇水。"]

static func withdraw(crop: String) -> String:
	if not GardenPlan.allowed(crop) or GardenPlan.saved(crop)<1:return "种匣里还没有这种种子。"
	var gift:={"seed_"+crop:1}
	var why:=FieldJournal.block({},gift)
	if why!="":return why
	var tin: Dictionary=GameState.flags.seed_tin
	tin[crop]=int(tin[crop])-1
	if tin[crop]==0:tin.erase(crop)
	FieldJournal.exchange({},gift)
	return "取出一包%s种子。可以带去家门口或河边农园。"%GameState.item_name(crop)

static func ripe() -> Array:
	return TerraceGarden.BEDS.filter(func(id):return GameState.plot_state(id)=="ripe")

static func forecast(ids: Array) -> Dictionary:
	var g:=GameState
	var base: Dictionary={}
	var full: Dictionary={}
	var xp:=g.farm_xp
	var roots:=0
	var blue:=0
	for id: String in ids:
		if id not in TerraceGarden.BEDS or g.plot_state(id)!="ripe":continue
		var p: Dictionary=g.plots[id]
		var c:=g.crop_def(p.crop)
		base[p.crop]=int(base.get(p.crop,0))+int(c.yield)+int(p.fert)+TerraceGarden.bonus(id)
		full[p.crop]=int(full.get(p.crop,0))+int(c.yield)+int(p.fert)+TerraceGarden.bonus(id)+int(g.level_for(xp)>=8)
		xp+=int(c.get("xp",3))
		if int(c.regrow)>0:roots+=1
		if TerraceGarden.get_info(id).get("pollen")=="blue":blue+=1
	return {"items":base,"room":full,"regrow":roots,"tin":blue}

static func check(pos: Vector3,ids: Array) -> String:
	if not TerraceGarden.near(pos):return "回到荷塘菜园才能收菜。"
	if ids.is_empty():return "先点一块成熟的菜畦。"
	var seen: Dictionary={}
	for id in ids:
		if id not in TerraceGarden.BEDS or seen.has(id) or GameState.plot_state(id)!="ripe":return "这批菜有变化，请重新看看。"
		seen[id]=true
	if not FieldJournal.can_work(3*ids.size()):return "来不及一次收完，少选几畦试试。"
	if not GameState.can_add_bundle(forecast(ids).room):return "背包放不下整批，少选几畦试试。"
	return ""

static func collect(pos: Vector3,ids: Array,lift: bool) -> String:
	var why:=check(pos,ids)
	if why!="":return why
	var goods: Dictionary={}
	var roots:=0
	var blue:=0
	for id: String in ids:
		var crop:=str(GameState.plots[id].crop)
		if TerraceGarden.get_info(id).get("pollen")=="blue":blue+=1
		if lift and int(GameState.crop_def(crop).regrow)>0:roots+=1
		var result:=GameState.harvest(id,lift)
		goods[crop]=int(goods.get(crop,0))+int(result.n)
	if roots>0:FieldJournal.record("lifted",roots)
	FieldJournal.cost(ids.size()*3)
	Audio.fx("harvest")
	var message:="收好"+FieldJournal.contents(goods)+"。"
	if roots>0:message+="起根腾出 %d 畦。"%roots
	if blue+roots>0:message+="种匣存入 %d 包。"%(roots+blue)
	return message
