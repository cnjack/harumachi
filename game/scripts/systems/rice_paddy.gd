class_name RicePaddy
extends RefCounted
## A single community paddy. Water nights, a fish refuge and duck work are
## independent, with everything held until the combined basket fits.
const CENTRE:=Vector2(9.,-57.3)
const BOARD:=Vector2(11.9,-60.23)
const FISH:=["fish_crucian","fish_carp","fish_loach"]
const STAGES:=["返青","抽穗","灌浆","稻熟"]
const DEPTH:=["待引水","浅水","深水"]
const WANTED:=[1,2,1]
const START:=8
const HOME:=3
const MOVES:=[Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]

static func near(at: Vector3) -> bool:
	return Rect2(6.43,-62.64,8.45,9.1).has_point(Vector2(at.x,at.z))

static func state() -> Dictionary:
	return GameState.flags.get("rice_paddy",{})

static func write(row: Dictionary) -> void:
	GameState.flags.rice_paddy=row

static func planted() -> bool:
	return not state().is_empty()

static func stage() -> int:
	return int(state().get("days",-1))

static func ripe() -> bool:
	return stage()>=3

static func depth() -> int:
	if not planted() or ripe():return 0
	return int(GameState.daily.get("flood_depth",1 if GameState.weather=="rain" else 0))

static func plant() -> String:
	var g:=GameState
	if planted():return "这块田已经插过秧了。"
	if g.daily.get("paddy_picked",false):return "今天刚收完稻子，明早再来插秧。"
	var why:=FieldJournal.block({"rice":1},{},9)
	if why!="":return why
	write({"days":0,"duck":0,"perfect":0,"good":0,"fish":"","nights":0})
	FieldJournal.exchange({"rice":1},{},9)
	Audio.fx("soil")
	return "换来一盘秧苗，插好了。"+("雨水已经漫过田埂。" if depth()==1 else "先放浅水，等秧苗扎根。")

static func water(n: int) -> String:
	if stage()<0 or ripe():return "田里现在不用灌水。"
	if n not in [1,2] or n==depth():return "田里已经是这个水位。"
	if not FieldJournal.can_work(4):return "天色晚了，明早再来。"
	GameState.daily.flood_depth=n
	FieldJournal.cost(4)
	Audio.fx("water_pour")
	return "引了%s。%s"%[DEPTH[n],"水深正好，今夜多记一次好水。" if n==WANTED[stage()] else "稻子仍然能长，睡前可以再调一次。"]

static func stock(fish: String) -> String:
	if fish not in FISH:return "这里只能养鲫鱼、鲤鱼和泥鳅。"
	if not planted() or stage()>1 or depth()==0:return "返青或抽穗时引好水，才能往田沟里放鱼。"
	if state().fish!="":return "田沟里已经有一尾了。"
	var why:=FieldJournal.block({fish:1},{},4)
	if why!="":return why
	var row:=state()
	row.fish=fish
	write(row)
	FieldJournal.exchange({fish:1},{},4)
	return "%s游进了田沟。随稻子一起长两晚就能收两尾。" % GameState.item_name(fish)

static func patrolled() -> bool:
	return GameState.daily.get("duck_complete",false)

static func can_walk() -> bool:
	return depth()>0 and not patrolled() and FieldJournal.can_work(5)

static func dusk() -> void:
	if not planted() or ripe() or depth()==0:return
	var row:=state()
	if depth()==WANTED[stage()]:row.good=int(row.good)+1
	if patrolled():
		row.duck=int(row.duck)+1
		if GameState.daily.get("duck_par",false):row.perfect=int(row.perfect)+1
	if row.fish!="":row.nights=int(row.nights)+1
	row.days=int(row.days)+1
	write(row)

static func bundle() -> Dictionary:
	if not ripe():return {}
	var row:=state()
	var amount:=4+int(int(row.good)>=2)+int(int(row.good)==3)+int(int(row.duck)>=1)
	var basket:={"rice":amount}
	if int(row.duck)>=2:basket.duck_egg=1+int(int(row.perfect)>=2)
	if row.fish!="":basket[row.fish]=1+int(int(row.nights)>=2)+int(int(row.nights)>=3 and int(row.good)==3)
	return basket

static func harvest() -> String:
	if not ripe():return "再等稻穗黄透，连稻带鱼一起收。"
	var basket:=bundle()
	var why:=FieldJournal.block({},basket,10)
	if why!="":return why
	var g:=GameState
	g.flags.erase("rice_paddy")
	g.daily.paddy_picked=true
	FieldJournal.record("paddy")
	var animals:=basket.duplicate()
	animals.erase("rice")
	if not animals.is_empty():FieldJournal.produce(animals)
	FieldFair.mark(0,"rice",1+int(int(basket.rice)>=5)+int(int(basket.rice)>=6))
	for kind: String in animals:FieldFair.mark(2,kind,1+int(int(animals[kind])>=2)+int(int(basket.rice)>=6))
	var crops: Dictionary=g.daily.get("harvest_items",{})
	crops.rice=int(crops.get("rice",0))+int(basket.rice)
	g.daily.harvest_items=crops
	FieldJournal.exchange({},basket,10)
	g.add_xp(5)
	Audio.sting("item")
	return "割稻、舂米、起鱼，一共收了"+FieldJournal.contents(basket)+"。明早能再插秧。"

## 4 by 3. Search over (tile, eaten mask), allowing backtracking. The
## suggested move and the optional shortest-path prize use the same solver.
static func next_tile(tile: int,dir: int) -> int:
	if tile<0 or tile>=12 or dir<0 or dir>=4:return -1
	var to: Vector2i=Vector2i(tile%4,tile/4)+MOVES[dir]
	return to.x+4*to.y if to.x>=0 and to.x<4 and to.y>=0 and to.y<3 else -1

static func solution(data: Dictionary) -> Array:
	var initial: int=int(data.at)+int(data.eaten)*12
	var queue: Array[int]=[initial]
	var paths: Dictionary={initial:[]}
	var ix:=0
	while ix<queue.size():
		var key:=queue[ix]
		ix+=1
		if key==HOME+7*12:return paths[key]
		for direction in 4:
			var pos:=next_tile(key%12,direction)
			if pos<0 or pos in data.rocks:continue
			var flags:=int(key/12)
			var bug:=int(data.bugs.find(pos))
			if bug>=0:flags|=1<<bug
			var combined:=pos+flags*12
			if paths.has(combined):continue
			paths[combined]=paths[key]+[direction]
			queue.append(combined)
	return []

static func generate(day: int) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=121346*day+79
	var pool:=[0,1,2,4,5,6,7,9,10,11]
	for trial in 32:
		for i in range(pool.size()-1,0,-1):
			var j:=rng.randi_range(0,i)
			var value: int=pool[i]
			pool[i]=pool[j]
			pool[j]=value
		var data:={"rocks":pool.slice(0,2),"bugs":pool.slice(2,5),"at":START,"eaten":0,"moves":0}
		var steps:=solution(data).size()
		if steps<7:continue
		data.par=steps
		return data
	# Deterministic fallback, including for a platform with a different PRNG.
	var base:={"rocks":[1,10],"bugs":[0,11,5],"at":START,"eaten":0,"moves":0}
	base.par=solution(base).size()
	return base

static func trail() -> Dictionary:
	if not GameState.daily.has("duck_trail"):return generate(GameState.day)
	var data: Dictionary=GameState.daily.duck_trail.duplicate(true)
	for key in ["rocks","bugs"]:data[key]=data[key].map(func(v):return int(v))
	return data

static func restart() -> String:
	if not can_walk():return "今天已经收工啦。"
	GameState.daily.erase("duck_trail")
	GameState.state_changed.emit()
	return "小鸭回到了左下角，不花时间。"

static func step(dir: int) -> String:
	if not can_walk():return "先灌水，每天可以巡田一次，留出 5 分钟。"
	var data:=trail()
	var to:=next_tile(int(data.at),dir)
	if to<0 or to in data.rocks:return "前面是田埂，绕到水里走。"
	var bug:=int(data.bugs.find(to))
	if bug>=0:data.eaten=int(data.eaten)|(1<<bug)
	data.at=to
	data.moves=int(data.moves)+1
	GameState.daily.duck_trail=data
	if to!=HOME or int(data.eaten)!=7:
		GameState.state_changed.emit()
		return "虫子捉完了，去右上角的小窝。" if int(data.eaten)==7 else "还有虫子藏在田里，沿水路再找找。"
	GameState.daily.duck_complete=true
	var best:=int(data.moves)<=int(data.par)
	GameState.daily.duck_par=best
	FieldJournal.record("duck_walk")
	FieldJournal.cost(5)
	Audio.sting("sparkle")
	return "小鸭回窝了。"+("刚好走了最短路线！" if best else "捉虫成功，今晚帮稻子长好。")
