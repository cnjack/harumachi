class_name PollenTrip
extends RefCounted
## A dry run until the player accepts the marked plots. Syrup-coloured pollen
## and blue pollen are mutually exclusive for the current crop, not the land.
const SIZE:=Vector2(504,310)
const START:=Vector2(252,155)
const GOLD:=Vector2(45,155)
const BLUE:=Vector2(459,155)
const RADIUS:=34.
const HOLD:=.24
const SPEED:=246.
const PAR:=18.
var candidates: Dictionary={}
var stamps: Dictionary={}
var bee:=START
var aim:=START
var load_kind:=""
var elapsed:=0.
var moving:=false
var hover:=""
var stay:=0.
var day:=0
var message:="先去左边的金花或右边的蓝花采粉"
var settled:=false

static func centre(i: int) -> Vector2:
	return Vector2(123+129*(i%3),80+150*(i/3))

static func eligible(id: String) -> bool:
	if id not in TerraceGarden.BEDS:return false
	var row: Dictionary=GameState.plots[id]
	return row.water and row.crop!="" and GameState.plot_state(id)!="ripe" and not TerraceGarden.get_info(id).has("pollen")

func _init() -> void:
	day=GameState.day
	for id: String in TerraceGarden.BEDS:
		if eligible(id):candidates[id]=str(GameState.plots[id].crop)

func complete() -> bool:
	return stamps.size()==candidates.size() and not stamps.is_empty()

func target(pos: Vector2) -> void:
	aim=pos.clamp(Vector2(22,22),SIZE-Vector2(22,22))
	if not bee.is_equal_approx(aim):moving=true

func _zone() -> String:
	if bee.distance_to(GOLD)<=RADIUS:return "gold"
	if bee.distance_to(BLUE)<=RADIUS:return "blue"
	for i in 6:
		if bee.distance_to(centre(i))<=RADIUS:return TerraceGarden.BEDS[i]
	return ""

func step(seconds: float,dir:=Vector2.ZERO) -> void:
	if settled or complete() or candidates.is_empty():return
	var dt:=clampf(seconds,0.,.1)
	if not dir.is_zero_approx():target(bee+dir.normalized()*SPEED*dt)
	if not moving:return
	elapsed+=dt
	bee=bee.move_toward(aim,SPEED*dt)
	var now:=_zone()
	if hover!=now:
		stay=0.
		hover=now
	if now=="" or stay>=HOLD:return
	# Only land intentionally. Crossing a different bed on the way to a
	# clicked destination never spends the carried pollen.
	if not bee.is_equal_approx(aim) or not dir.is_zero_approx():return
	stay+=dt
	if stay<HOLD:return
	if now in ["gold","blue"]:
		load_kind=now
		message="金花粉 · 到一畦停下，收成多一份" if now=="gold" else "蓝花粉 · 到一畦停下，采收时留一包种"
	elif stamps.has(now):message="这畦已经访过了，换一畦吧"
	elif not candidates.has(now):message="找一畦浇过水、还在生长的作物"
	elif load_kind=="":message="先飞到金花或蓝花上采粉"
	else:
		stamps[now]=load_kind
		load_kind=""
		message="全部访完！确认后这茬就能获益" if complete() else "第 %d 畦好了。再去采一趟粉吧"%[TerraceGarden.BEDS.find(now)+1]

func finish(pos: Vector3) -> String:
	if settled:return "这一趟已经记过了。"
	if not TerraceGarden.near(pos):return "回到荷塘菜园才能引蜂。"
	if stamps.is_empty():return "还没有落过花的菜畦。"
	if day!=GameState.day:return "已经换日，请重新看看菜畦。"
	for id: String in stamps:
		if not eligible(id) or GameState.plots[id].crop!=candidates.get(id) or stamps[id] not in ["gold","blue"]:
			return "这一茬有变化，请重新选畦。"
	var minutes:=stamps.size()*2
	if not FieldJournal.can_work(minutes):return "天色晚了，明早再来吧。"
	settled=true
	for id: String in stamps:
		var memo:=TerraceGarden.get_info(id)
		memo.pollen=stamps[id]
		TerraceGarden.store(id,memo)
	FieldJournal.record("pollinated",stamps.size())
	var badge:=""
	if stamps.size()==6:
		var ticks:=maxi(1,roundi(elapsed*100.))
		if ticks<int(GameState.flags.get("bee_best",999999999)):
			GameState.flags.bee_best=ticks
			badge="  六畦新纪录 %.2f 秒。"%(ticks*.01)
		if elapsed<=PAR:FieldJournal.record("bee_sprint")
	FieldJournal.cost(minutes)
	GameState.plots_changed.emit()
	return "访了 %d 畦，%d 畦增产，%d 畦留种。%s"%[stamps.size(),stamps.values().count("gold"),stamps.values().count("blue"),badge]
