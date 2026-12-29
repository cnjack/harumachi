class_name GardenPlan
extends RefCounted
## The draft uses the same positions as the plots. Only an explicit sow
## consumes seed. Seeds set aside at harvest are kept outside the backpack.
const BEDS:=TerraceGarden.BEDS
const PAIRS:=[["叶菜","根菜"],["豆类","谷物"],["花卉","果菜"]]

static func allowed(crop: String) -> bool:
	return crop!="strawberry" and TerraceGarden.FAMILY.has(crop) and GameState.item("seed_"+crop).get("seed","")==crop

static func saved(crop: String) -> int:
	return maxi(0,int(GameState.flags.get("seed_tin",{}).get(crop,0)))

static func stock(crop: String) -> int:
	return GameState.unreserved_count("seed_"+crop)+saved(crop) if allowed(crop) else 0

static func counts(plan: Dictionary) -> Dictionary:
	var out: Dictionary={}
	for crop: String in plan.values():out[crop]=int(out.get(crop,0))+1
	return out

static func available() -> Array[String]:
	var crops: Array[String]=[]
	for crop: String in TerraceGarden.FAMILY:
		if stock(crop)>0:crops.append(crop)
	return crops

static func check(plan: Dictionary) -> String:
	if plan.is_empty():return "先点选空畦，给它挑一包种子。"
	for id in plan:
		if id in BEDS and GameState.plot_state(id)=="locked":return TerraceGarden.UNLOCK
		if id not in BEDS or GameState.plot_state(id)!="tilled":return "这畦已经种了菜，先把安排清掉。"
		if not plan[id] is String or not allowed(plan[id]):return "选能种在露天地里的种子。"
	var need:=counts(plan)
	for crop: String in need:
		var lack:=int(need[crop])-stock(crop)
		if lack>0:return "%s还差 %d 包种子。"%[GameState.item_name(crop),lack]
	if not FieldJournal.can_work(plan.size()*3):return "来不及种完了，明天再来吧。"
	return ""

static func seed(at: Vector3,plan: Dictionary) -> String:
	if not TerraceGarden.near(at):return "先到荷塘菜园。"
	var why:=check(plan)
	if why!="":return why
	var g:=GameState
	var tin: Dictionary=g.flags.get("seed_tin",{})
	var costs:=counts(plan)
	# Install the entire batch before the first signal can refresh observers.
	for crop: String in costs:
		var key:="seed_"+crop
		var use:=mini(saved(crop),int(costs[crop]))
		if use>0:
			tin[crop]=saved(crop)-use
			if int(tin[crop])==0:tin.erase(crop)
		var n:=int(costs[crop])-use
		if n>0:
			g.inventory[key]=g.count(key)-n
			if g.count(key)==0:g.inventory.erase(key)
	var amount:=plan.size()
	for id: String in plan:g.start_crop(id,plan[id])
	FieldJournal.record("planned_beds",amount)
	g.inventory_changed.emit()
	g.finish_sowing(amount)
	FieldJournal.cost(amount*3)
	return "播好 %d 畦，花了 %d 分钟。%s"%[amount,amount*3,"雨水已经浇透了。" if g.weather=="rain" else "别忘了给新苗浇水。"]

static func keep(plan: Dictionary) -> String:
	var pattern: Dictionary={}
	for id: String in BEDS:
		var crop: String=GameState.plots[id].crop
		if crop=="" and plan.get(id) is String:crop=plan[id]
		if allowed(crop):pattern[id]=crop
	if pattern.is_empty():return "排好以后再存一张种植图。"
	GameState.flags.bed_pattern=pattern
	return "记住了 %d 畦，下茬可以照着种。"%pattern.size()

static func recall() -> Dictionary:
	var result: Dictionary={}
	var saved_plan: Dictionary=GameState.flags.get("bed_pattern",{})
	for id: String in saved_plan:
		if id in BEDS and GameState.plot_state(id)=="tilled" and allowed(str(saved_plan[id])):
			result[id]=saved_plan[id]
	return result

## Existing growing neighbours may pair too. Don't count mature neighbours,
## duplicate bonuses or unwatered plants as guaranteed extra produce.
static func preview(plan: Dictionary) -> Dictionary:
	var paired: Dictionary={}
	var rotations: Dictionary={}
	var variety: Dictionary={}
	for id: String in BEDS:
		if id in plan:
			variety[id]=plan[id]
			if TerraceGarden.can_rotate(id,plan[id]):rotations[id]=true
		elif GameState.plot_state(id)!="ripe":variety[id]=GameState.plots[id].crop
	for i in BEDS.size():
		var a: String=BEDS[i]
		if not variety.has(a):continue
		for d: int in [1,2]:
			var j:=TerraceGarden.neighbor(i,d)
			if j<0:continue
			var b: String=BEDS[j]
			if (plan.has(a) or plan.has(b)) and variety.has(b) and TerraceGarden.paired(variety[a],variety[b]):
				for pid: String in [a,b]:
					if not TerraceGarden.get_info(pid).get("border",false):paired[pid]=true
	return {"pair":paired,"rotate":rotations}

## Offer a starting arrangement, never rearrange a player's explicit choices.
## Choose complete pairs first and compare at most 6! possible placements.
static func suggest(fixed: Dictionary) -> Dictionary:
	var bag:=available()
	var pending:=counts(fixed)
	var free: Array[String]=[]
	var supply: Dictionary={}
	for id: String in BEDS:
		if not fixed.has(id) and GameState.plot_state(id)=="tilled":free.append(id)
	if free.is_empty():return fixed.duplicate()
	for crop in bag:
		var n:=stock(crop)-int(pending.get(crop,0))
		var family: String=TerraceGarden.FAMILY[crop]
		if not supply.has(family):supply[family]=[]
		for copy in mini(free.size(),n):supply[family].append(crop)
	var seeds: Array=[]
	for round_no in 3:
		for pair: Array in PAIRS:
			if seeds.size()+2>free.size():break
			if not supply.get(pair[0],[]).is_empty() and not supply.get(pair[1],[]).is_empty():
				for family: String in pair:seeds.append(supply[family].pop_front())
	for group: Array in supply.values():
		for crop: String in group:
			if seeds.size()<free.size():seeds.append(crop)
	while seeds.size()<free.size():seeds.append("")
	var best:={"score":-1,"plan":fixed.duplicate()}
	_try(fixed.duplicate(),free,seeds,0,best)
	return best.plan

static func _try(plan: Dictionary,free: Array[String],seeds: Array,k: int,best: Dictionary) -> void:
	if k>=free.size():
		var gain:=preview(plan)
		var score: int=gain.pair.size()+gain.rotate.size()
		if score>int(best.score):
			best.plan=plan.duplicate()
			best.score=score
		return
	var seen: Dictionary={}
	for i in range(k,seeds.size()):
		var seed: String=seeds[i]
		if seen.has(seed):continue
		seen[seed]=true
		seeds[i]=seeds[k]
		seeds[k]=seed
		if seed!="":plan[free[k]]=seed
		_try(plan,free,seeds,k+1,best)
		plan.erase(free[k])
		seeds[k]=seeds[i]
		seeds[i]=seed
