class_name FishDerby
extends RefCounted
## One optional three-cast card per site per day. The local water chart
## is a prediction. Only a paid GameState ticket can write the scorecard.
const SIZE:=Vector2(668,226)
const FLIGHT:=.65
const LIMIT:=3
const PRIZE:=150
const SILVER:=205
const GOLD:=250
var day:=0
var spot:=""
var turn:=0
var schools: Array[String]=[]
var weight: Array[float]=[]
var clock:=0.
var cursor:=SIZE*.5
var keys: Dictionary={}
var phase:=0.

static func entries(id: String) -> Array:
	return GameState.daily.get("derbies",{}).get(id,[])

static func total(id: String) -> int:
	var sum:=0
	for shot: Dictionary in entries(id):sum+=int(shot.get("points",0))
	return sum

static func best(id: String) -> int:
	return int(GameState.flags.get("best_derby",{}).get(id,{}).get("score",0))

static func honours() -> int:
	var count:=0
	for id: String in WaterStamps.TOUR:
		if best(id)>=PRIZE:count+=1
	return count

static func grade(n: int) -> String:
	if n>=GOLD:return "金牌"
	if n>=SILVER:return "银牌"
	if n>=PRIZE:return "铜牌"
	return "完赛"

func _init(id: String,bait: String,method: int) -> void:
	day=GameState.day
	spot=id
	turn=entries(id).size()
	phase=(day*11+turn*5+WaterStamps.TOUR.find(id)*13)*.53
	var pool:=FieldTackle.pool(id,bait,method)
	var sum:=0.
	for row: Dictionary in pool:sum+=float(row.weight)
	for row: Dictionary in pool:
		schools.append(row.id)
		weight.append(float(row.weight)/sum)

func radius(i: int) -> float:
	# A favoured bait makes a wider school. A good float is still useful.
	return 22.+15.*weight[i]+(7. if FieldOrders.installed("float") else 0.)

func centre(i: int,ahead:=0.) -> Vector2:
	var lane:=SIZE.x/maxi(1,schools.size())
	var t:=(clock+ahead)*(1.+.14*turn)
	var angle:=phase+i*3.31
	return Vector2(lane*(i+.5)+minf(lane*.28,155.)*sin(t*(.89+.07*i)+angle),SIZE.y*.5+51.*sin(t*1.34+angle*.67))

func move_to(pos: Vector2) -> void:
	cursor=pos.clamp(Vector2(9,9),SIZE-Vector2(9,9))

func step(delta: float) -> void:
	clock+=delta
	var dir:=Vector2.ZERO
	for value: Vector2i in keys.values():dir+=Vector2(value)
	if not dir.is_zero_approx():move_to(cursor+dir.normalized()*delta*288.)

func aim_key(key: Key,down: bool) -> bool:
	var dir: int=[KEY_W,KEY_D,KEY_S,KEY_A,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT].find(key)
	if dir<0:return false
	if down:keys[key]=TerraceGarden.DIRECTIONS[dir%4]
	else:keys.erase(key)
	return true

func prediction() -> Dictionary:
	var target:=""
	var accuracy:=0.
	for i in schools.size():
		var d:=cursor.distance_to(centre(i,FLIGHT))/radius(i)
		var score:=1.-minf(d,1.)*.2-maxf(0.,d-1.)*.8
		if score>accuracy:
			accuracy=score
			if d<=1.:target=schools[i]
	return {"target":target,"accuracy":accuracy,"turn":turn,"day":day,"spot":spot}

func valid(id: String,pool: Array) -> bool:
	if day!=GameState.day or id!=spot or turn!=entries(id).size() or turn>=LIMIT or pool.size()!=schools.size():return false
	for i in pool.size():
		if pool[i].id!=schools[i]:return false
	return not pool.is_empty()

## Insert a zero before consuming bait. A cancel, break, missed bite, or
## abandoned cast still uses this turn. A preview never gets here.
static func mark(shot: Dictionary) -> void:
	var record: Dictionary=GameState.daily.get("derbies",{})
	var tries:=entries(shot.spot)
	tries.append({"points":0,"aim":roundi(shot.accuracy*100.),"target":shot.target})
	record[shot.spot]=tries
	GameState.daily.derbies=record

static func finish(cast: Dictionary,cm:=0.,quality:=0.) -> Dictionary:
	if not cast.has("derby"):return {}
	var spot_id:=str(cast.spot)
	var shot: Dictionary=cast.derby
	var tries:=entries(spot_id)
	if GameState.day!=int(shot.day) or tries.size()!=int(shot.turn)+1:return {}
	var last: Dictionary=tries.back()
	if last.has("closed"):return {}
	last.closed=true
	if cm>0.:
		var span: Array=GameState.fish_db[cast.fish].cm
		var size_ratio:=clampf(inverse_lerp(float(span[0]),float(span[1]),cm),0.,1.)
		last.fish=cast.fish
		last.cm=cm
		last.control=roundi(clampf(quality,0,1)*100.)
		last.points=roundi(40.*shot.accuracy+40.*clampf(quality,0,1)+20.*size_ratio)
	var n:=total(spot_id)
	var recap:={"points":last.points,"total":n,"turn":tries.size(),"prize":false,"best":false}
	if tries.size()<LIMIT:return recap
	FieldJournal.record("derby_rounds")
	var history: Dictionary=GameState.flags.get("best_derby",{})
	if not history.has(spot_id) or n>best(spot_id):
		history[spot_id]={"score":n,"day":GameState.day,"card":tries.duplicate(true)}
		GameState.flags.best_derby=history
		recap.best=true
	if n>=PRIZE:
		if not GameState.daily.get("derby_prize",false):
			FieldJournal.record("derby_coupons")
			GameState.daily.derby_prize=true
			recap.prize=true
		FieldJournal.record("derby_medals")
	if n>=GOLD:FieldJournal.record("derby_gold")
	return recap

static func announcement(recap: Dictionary) -> String:
	if recap.is_empty():return ""
	var text:="三竿赛  %d/3　这竿 +%d　共 %d 分"%[recap.turn,recap.points,recap.total]
	if int(recap.turn)==LIMIT:
		text+=" · "+grade(recap.total)
		if recap.prize:text+=" · 饵券 +1"
		elif recap.best:text+=" · 新纪录"
	return text
