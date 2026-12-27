class_name PondGuide
extends RefCounted
## The lead fish is rendered by PondNursery itself. Both pointer rays and
## keyboard moves are expressed in metres relative to the inside of the net.
const LIMIT:=Vector2(.94,.72)
const STOP:=.196
const HOLD:=.22
const COST:=4
const CORNERS:=[Vector2(-.69,-.48),Vector2(-.62,.47),Vector2(.63,.50),Vector2(.65,-.48)]
var day:=0
var index:=0
var net: Dictionary
var trail: Array[Vector2]=[]
var stops:=0
var clock:=0.
var started:=false
var stay:=0.
var pos:=Vector2.ZERO
var aim:=Vector2.ZERO
var velocity:=Vector2.ZERO
var keys: Dictionary={}
var spent:=false
var rate:=1.

static func blocked(i: int,at: Vector3) -> String:
	if not PondNets.near(at):return "先到荷塘北岸的网箱。"
	var current:=PondNets.get_net(i)
	if current.is_empty() or PondNets.ready(current):return "选一网还没长成的鱼虾。"
	if not PondNets.fed(current):return "喂饱以后，才能带它们沿网巡游。"
	if PondNets.guided(current):return "这网今天已经游过了。"
	if not FieldJournal.can_work(COST):return "天晚了，明天再来吧。"
	return ""

static func best(fish: String) -> int:
	return int(GameState.flags.get("swim_times",{}).get(fish,0))

func _init(i: int) -> void:
	index=i
	day=GameState.day
	net=PondNets.get_net(i)
	if net.is_empty():return
	var kind:=PondNets.SPECIES.keys().find(net.fish)
	var start:=posmod(day+kind+i,4)
	var direction:=1 if (day+i)%2==0 else -1
	var order: Array=[[0,1,2,3],[0,2,3,1],[0,3,1,2]][posmod(day+kind+PondNets.generation(net),3)]
	for n: int in order:trail.append(CORNERS[posmod(start+n*direction,4)])
	rate=float([.97,1.15,1.08,1.24,1.16,.89][kind])

func complete() -> bool:
	return stops==trail.size() and stops>0

func lead(dest: Vector2) -> void:
	if spent or complete() or not dest.is_finite():return
	aim=dest.clamp(-LIMIT,LIMIT)
	started=true

func steer(code: Key,pressed: bool) -> bool:
	var d: int=[KEY_W,KEY_D,KEY_S,KEY_A,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT].find(code)
	if d==-1:return false
	if pressed:keys[code]=TerraceGarden.DIRECTIONS[d%4]
	else:keys.erase(code)
	return true

func step(seconds: float) -> void:
	if spent or complete() or trail.is_empty():return
	var dt:=clampf(seconds,0.,.1)
	var dir:=Vector2.ZERO
	for value: Vector2i in keys.values():dir+=Vector2(value)
	if not dir.is_zero_approx():lead(aim+dir.normalized()*dt*1.92)
	if not started:return
	clock+=dt
	# Ease into turns. Demand both a correct destination and an actual
	# arrival, so that a sweeping pointer can't score ahead of the fish.
	var offset:=aim-pos
	var desired:=offset.limit_length(.19)*6.2*rate
	velocity=velocity.move_toward(desired,4.5*dt*rate)
	pos=(pos+velocity*dt).clamp(-LIMIT,LIMIT)
	var next:=trail[stops]
	if aim.distance_to(next)<=STOP and pos.distance_to(next)<=STOP:
		stay+=dt
		if stay>=HOLD:
			stops+=1
			stay=0.
	else:stay=0.

func finish(at: Vector3) -> String:
	if spent or not complete():return "先带队游完四处。"
	var why:=blocked(index,at)
	if why!="":return why
	if day!=GameState.day or not is_same(net,PondNets.get_net(index)):return "这一网变了，请重新来看看。"
	spent=true
	var t:=maxi(1,roundi(clock*100.))
	var old:=best(net.fish)
	var personal:=old==0 or old>t
	if personal:
		var times: Dictionary=GameState.flags.get("swim_times",{})
		times[net.fish]=t
		GameState.flags.swim_times=times
	net.guided=day
	net.visits=int(net.get("visits",0))+1
	PondNets.put(index,net)
	FieldJournal.record("swims")
	FieldJournal.cost(COST)
	var note:="起网时能多收一份。" if PondNets.circling(net) else "再游一天，起网时就多收一份。"
	return "%s巡游 %.2f 秒。%s%s"%[PondNets.NAMES[index],t*.01,"新纪录！" if personal else "",note]
