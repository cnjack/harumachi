class_name FlockCall
extends RefCounted
## Remember which hen called first. The route sets the difficulty and the
## reward. Preview, replay, mistakes and walking away are all free.
enum Phase { READY, LISTEN, ANSWER, AGAIN, HOME }
const PATHS:=["菜垄边","溪石滩","竹林下"]
const FINDS:=["seed_radish","seed_komatsuna","seed_carrot","seed_corn","seed_sunflower","seed_edamame"]
const CUE:=.98
const COST:=6
var day:=0
var route:=0
var count:=3
var sequence: Array[int]=[]
var phase:=Phase.READY
var clock:=0.
var answered:=0
var lit:=-1
var blink:=0.
var replays:=0
var attempts:=0
var spent:=false

static func skill(i: int) -> int:
	return FieldJournal.progress("pasture_%d"%i)

static func rank(i: int) -> int:
	return mini(skill(i),3)

static func name_of(i: int) -> String:
	if i==3:return HillFlock.name_of_chick()
	return ["糯米","桂圆","红豆"][i]

static func members() -> int:
	return 3+int(HillFlock.age()==2)

static func beats(i: int) -> int:
	return 3+i+int(members()==4)

static func find(i: int) -> Dictionary:
	var more:=int(HillFlock.age()==2)+int(rank(i)>=3)
	match i:
		0:return {FINDS[posmod(GameState.day-1,FINDS.size())]:1+more}
		1:return {"fishing_bait":3+more}
		2:return {"fertilizer":1+more}
	return {}

static func blocked(i: int,at: Vector3) -> String:
	if i<0 or i>=PATHS.size() or not HillFlock.near(at):return "请到山腰鸡舍来。"
	if GameState.daily.has("pasture"):return "今天已经带鸡群出过门了。"
	if not HillFlock.today("water"):return "先换一槽清水，让鸡群喝足再出门。"
	return FieldJournal.block({},find(i),COST)

func _init(i: int) -> void:
	day=GameState.day
	route=clampi(i,0,2)
	count=members()
	var rng:=RandomNumberGenerator.new()
	rng.seed=1027+day*1349+route*359+skill(route)*51
	var remaining:=range(count)
	while sequence.size()<beats(route):
		if remaining.is_empty():remaining=range(count)
		var k:=rng.randi_range(0,remaining.size()-1)
		if not sequence.is_empty() and remaining.size()>1 and remaining[k]==sequence.back():
			k=(k+1)%remaining.size()
		sequence.append(remaining.pop_at(k))

func listen() -> void:
	if phase==Phase.HOME or spent:return
	if phase!=Phase.READY:replays+=1
	clock=0.
	phase=Phase.LISTEN
	lit=-1
	blink=0.
	answered=0

func step(delta: float) -> void:
	if phase==Phase.LISTEN:
		clock+=minf(.1,delta)
		var t:=clock-.38
		if t<0.:return
		var n:=floori(t/CUE)
		if n>=sequence.size():
			phase=Phase.ANSWER
			lit=-1
		else:
			lit=sequence[n] if fmod(t,CUE)<.71 else -1
		return
	blink=maxf(0.,blink-delta)
	if blink==0.:lit=-1

func answer(i: int) -> void:
	if phase!=Phase.ANSWER or i<0 or i>=count:return
	lit=i
	blink=.36
	if sequence[answered]!=i:
		attempts+=1
		phase=Phase.AGAIN
		return
	answered+=1
	if answered==sequence.size():phase=Phase.HOME

func finish(at: Vector3) -> String:
	if spent or phase!=Phase.HOME:return "听完叫声，再按顺序叫它们回来。"
	if day!=GameState.day or count!=members():return "鸡群有变化，明天再一起出门吧。"
	var why:=blocked(route,at)
	if why!="":return why
	var gift:=find(route)
	spent=true
	GameState.daily.pasture=route
	FieldJournal.record("flock_calls")
	if replays==0 and attempts==0:FieldJournal.record("first_whistle")
	FieldJournal.record("pasture_%d"%route)
	FieldJournal.exchange({},gift,COST)
	Audio.sting("item")
	var mastered:="  这条路走熟了，下次能多带一份。" if skill(route)==3 else ""
	return "鸡群都回来了！在%s找到%s。%s"%[PATHS[route],FieldJournal.contents(gift),mastered]
