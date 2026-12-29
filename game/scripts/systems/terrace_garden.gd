class_name TerraceGarden
extends RefCounted
## The six planting beds use the same crop, level, inventory and weather rules
## as the main farm. Spacing and rotations are benefits, never penalties.
const BEDS:=["bed0","bed1","bed2","bed3","bed4","bed5"]
const STARTER:=["bed0","bed1"]
const UNLOCK:="先收一茬菜，或帮春婆婆摘完番茄，再去菜园南边的村队签「一篮新菜」。"
const START:={"seed_komatsuna":2,"seed_carrot":2,"seed_radish":1,"seed_sunflower":1}
const FAMILY:={"komatsuna":"叶菜","carrot":"根菜","radish":"根菜","potato":"根菜","onion":"根菜",
	"tomato":"果菜","cucumber":"果菜","eggplant":"果菜","pumpkin":"果菜","watermelon":"果菜",
	"edamame":"豆类","wheat":"谷物","corn":"谷物","sunflower":"花卉","strawberry":"果菜"}
const DIRECTIONS:=[Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]
const PORTS:=[1,2,4,8]

static func position(i: int) -> Vector3:
	return Vector3(8.6+(i%3)*3.18,.003,-47.75+(i/3)*3.72)

static func near(at: Vector3) -> bool:
	return Rect2(5.2,-51.2,13.6,10.7).has_point(Vector2(at.x,at.z))

static func get_info(pid: String) -> Dictionary:
	return GameState.flags.get("terraces",{}).get(pid,{})

static func store(pid: String, row: Dictionary) -> void:
	var all: Dictionary=GameState.flags.get("terraces",{})
	all[pid]=row
	GameState.flags.terraces=all

static func seed_box() -> String:
	if FieldJournal.progress("starter"):return "种子盒已经领过了。"
	var why:=FieldJournal.block({},START)
	if why!="":return why
	FieldJournal.record("starter")
	FieldJournal.exchange({},START)
	return "领到青菜、胡萝卜、萝卜、向日葵种子，共六包。试试把叶菜种在根菜旁边。"

static func save_seed(crop: String) -> String:
	if not FAMILY.has(crop) or crop=="strawberry":return "这种作物不能在菜园留种。"
	if GameState.daily.get("saved_seed",false):return "今天已经晒过一批种子了。"
	if int(GameState.zukan.crops.get(crop,0))<1:return "亲手收过一次以后再来留种。"
	var seeds:={("seed_"+crop):2}
	var why:=FieldJournal.block({crop:1},seeds,8)
	if why!="":return why
	GameState.daily.saved_seed=true
	FieldJournal.exchange({crop:1},seeds,8)
	return "挑出一份%s，晒好了两包种子。"%GameState.item_name(crop)

static func paired(a: String,b: String) -> bool:
	if not FAMILY.has(a) or not FAMILY.has(b):return false
	var pair: Array=[FAMILY[a],FAMILY[b]]
	return ("花卉" in pair and "果菜" in pair) or ("叶菜" in pair and "根菜" in pair) or ("豆类" in pair and "谷物" in pair)

static func partner_label(crop: String) -> String:
	match FAMILY.get(crop,""):
		"叶菜":return "根菜"
		"根菜":return "叶菜"
		"花卉":return "果菜"
		"果菜":return "花卉"
		"谷物":return "豆类"
		"豆类":return "谷物"
	return ""

static func neighbor(i: int, direction: int) -> int:
	var n: Vector2i=Vector2i(i%3,i/3)+DIRECTIONS[direction]
	return n.y*3+n.x if n.x>=0 and n.x<3 and n.y>=0 and n.y<2 else -1

static func can_rotate(pid: String, crop: String) -> bool:
	var previous:=str(get_info(pid).get("previous",""))
	return FAMILY.has(previous) and FAMILY.has(crop) and FAMILY[previous]!=FAMILY[crop]

static func plant(pid: String, crop: String) -> void:
	if pid not in BEDS:return
	var row:=get_info(pid)
	row.erase("pollen")
	row.rotated=can_rotate(pid,crop)
	row.border=false
	store(pid,row)

static func bonus(pid: String) -> int:
	if pid not in BEDS:return 0
	var row:=get_info(pid)
	return int(row.get("rotated",false))+int(row.get("border",false))+int(row.get("pollen")=="gold")

static func save_packet(crop: String) -> void:
	var tin: Dictionary=GameState.flags.get("seed_tin",{})
	tin[crop]=int(tin.get(crop,0))+1
	GameState.flags.seed_tin=tin

static func collected(pid: String, crop: String) -> void:
	if pid not in BEDS:return
	var row:=get_info(pid)
	FieldJournal.record("first_crop")
	if row.get("border",false):FieldJournal.record("borders")
	if row.get("rotated",false):FieldJournal.record("rotate")
	if row.get("pollen")=="blue":
		save_packet(crop)
		FieldJournal.record("bee_seed")
	row.erase("pollen")
	row.previous=crop
	row.border=false
	row.rotated=false
	store(pid,row)

## Evaluate before any plants advance. The first ripe bed to be picked must
## not erase its neighbour's bonus. A regrowing plant needs new joint care.
static func dusk() -> void:
	var g:=GameState
	for i in BEDS.size():
		var pid: String=BEDS[i]
		var plant_row: Dictionary=g.plots[pid]
		if not plant_row.water or plant_row.crop=="" or g.plot_state(pid)=="ripe":continue
		for d in 4:
			var j:=neighbor(i,d)
			if j<0:continue
			var other: Dictionary=g.plots[BEDS[j]]
			if other.water and g.plot_state(BEDS[j])!="ripe" and paired(plant_row.crop,other.crop):
				var info:=get_info(pid)
				info.border=true
				store(pid,info)
				break

static func dawn() -> void:
	for pid: String in BEDS:
		var p: Dictionary=GameState.plots[pid]
		var row:=get_info(pid)
		if (int(row.get("stored",0))>=GameState.day or int(GameState.flags.get("irrigate_on",0))==GameState.day) and p.crop!="" and GameState.plot_state(pid)!="ripe":
			p.water=true
		if int(row.get("stored",0))>0:
			row.erase("stored")
			store(pid,row)

static func work(pid: String, action: String, arg: String="") -> String:
	var g:=GameState
	if pid not in BEDS:return ""
	var p: Dictionary=g.plots[pid]
	var state:=g.plot_state(pid)
	if state=="locked":return UNLOCK
	if not FieldJournal.can_work(3):return "明天再来照料吧。"
	var msg:=""
	match action:
		"sow":
			if not arg.begins_with("seed_") or g.unreserved_count(arg)<1:return "没有可用的种子。"
			var why:=g.sow(pid,arg)
			if why!="":return why
			msg="种好%s了。%s"%[g.item_name(p.crop),"雨水已经浇透。" if p.water else "记得浇水。"]
		"water":
			if p.crop=="" or state=="ripe":return "这畦现在不用浇。"
			if p.water:return "今天已经浇透。"
			p.water=true
			g.add_xp(g.XP_WATER)
			g.plots_changed.emit()
			# The pour is audible at the moving spout when the first drops leave.
			msg="从荷塘提了水，浇透了第 %d 畦。"%(BEDS.find(pid)+1)
		"fert":
			if g.unreserved_count("fertilizer")<1:return "用杂草在堆肥箱沤肥，也可以清理鸡舍。"
			var why:=g.fertilize(pid)
			if why!="":return why
			msg="堆肥施好了。下次生长加快，收获再加一份。"
		"tube":
			if p.crop=="" or state=="ripe" or not p.water:return "先浇透一畦还在长的菜。"
			var row:=get_info(pid)
			if int(row.get("stored",0))>g.day:return "这畦的竹筒里还有水。"
			if g.unreserved_count("bamboo_tube")<1:return "去寨北青竹林取一只香竹筒。"
			row.stored=g.day+1
			store(pid,row)
			g.remove_item("bamboo_tube")
			msg="明天这一畦会自动浇水。"
		"pick":
			if state!="ripe":return "还没有成熟。"
			var gain:=bonus(pid)
			var kept: bool=get_info(pid).get("pollen")=="blue"
			var got:=g.harvest(pid)
			if got.is_empty():return "背包装不下，先留在畦里。"
			msg="收获%s ×%d%s"%[g.item_name(got.item),got.n,"（照料多收 %d 份）。"%gain if gain else "。"]
			if kept:msg+="种匣里留下了一包种子。"
		_:return ""
	FieldJournal.cost(3)
	return msg

static func turn(pipe: int) -> int:
	return ((pipe<<1)&15)|(pipe>>3)

## Generate a connected tree, then rotate the pieces. A legal solution
## therefore exists for every date. Cistern enters from the west of bed 1.
static func puzzle(day: int) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=day*3091+153
	var tiles:=[8,0,0,0,0,0]
	var seen:=[0]
	while seen.size()<6:
		var edges: Array=[]
		for i: int in seen:
			for d in 4:
				var j:=neighbor(i,d)
				if j>=0 and j not in seen:edges.append([i,j,d])
		var e: Array=edges[rng.randi_range(0,edges.size()-1)]
		tiles[e[0]]|=PORTS[e[2]]
		tiles[e[1]]|=PORTS[(e[2]+2)%4]
		seen.append(e[1])
	for k in 6:
		for repeat in rng.randi_range(0,3):tiles[k]=turn(tiles[k])
	while connected(tiles).size()==6:tiles[1]=turn(tiles[1])
	return tiles

static func connected(tiles: Array) -> Array:
	if tiles.size()!=6 or (int(tiles[0])&8)==0:return []
	var wet:=[0]
	var cursor:=0
	while cursor<wet.size():
		var i: int=wet[cursor]
		for d in 4:
			var j:=neighbor(i,d)
			if j<0 or j in wet:continue
			if int(tiles[i])&PORTS[d] and int(tiles[j])&PORTS[(d+2)%4]:wet.append(j)
		cursor+=1
	return wet

static func channels() -> Array:
	var grid: Array=GameState.daily.get("pipes",[])
	return grid.map(func(mask):return int(mask)) if grid.size()==6 else puzzle(GameState.day)

static func rotate(i: int) -> void:
	if i<0 or i>=6 or GameState.daily.get("opened_pond",false):return
	var grid:=channels()
	grid[i]=turn(grid[i])
	GameState.daily.pipes=grid
	GameState.plots_changed.emit()

static func irrigate() -> String:
	var g:=GameState
	if g.daily.get("opened_pond",false):return "今天已放过水，可以逐畦补浇。"
	if not FieldJournal.can_work(5):return "天色晚了，明早再开闸吧。"
	var wet:=connected(channels())
	if wet.is_empty():return "水从左上方的西侧进，先接通第一节。"
	var count:=0
	for i: int in wet:
		var pid: String=BEDS[i]
		var p: Dictionary=g.plots[pid]
		if p.open and p.crop!="" and not p.water and g.plot_state(pid)!="ripe":
			p.water=true
			count+=1
	if count==0:return "流到的地方现在不缺水。再接几节，或者先去播种。"
	g.daily.opened_pond=true
	if wet.size()==6:
		FieldJournal.record("waterway")
		if FieldOrders.installed("reservoir"):g.flags.irrigate_on=g.day+1
	g.add_xp(g.XP_WATER*count)
	g.plots_changed.emit()
	FieldJournal.cost(5)
	Audio.fx("water_pour")
	if wet.size()==6 and FieldOrders.installed("reservoir"):return "浇好 %d 畦，水桶也蓄满了。明早全园自动浇水。"%count
	return "渠水到了 %d 畦，浇好 %d 畦。%s"%[wet.size(),count,"全园接通了！" if wet.size()==6 else "剩下的畦可以手浇。"]
