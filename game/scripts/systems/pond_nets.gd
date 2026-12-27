class_name PondNets
extends RefCounted
## Two independent pens. Each feeding advances at most one night. A net
## remains in place until its entire harvest fits. The angling log counts
## only actual catches, never fish from the breeding pens.
const BANK:=Vector2(-13,-76.15)
const CENTRES:=[Vector2(-14.68,-71.19),Vector2(-11.32,-71.19)]
const NAMES:=["西网","东网"]
const SPECIES:={
	"fish_crucian":[2,["rice","komatsuna"]],"pond_shrimp":[2,["rice","carrot"]],
	"fish_tilapia":[2,["komatsuna","corn"]],"fish_loach":[2,["rice","wheat"]],
	"fish_lotus":[3,["corn","edamame"]],"fish_carp":[3,["corn","wheat"]]
}
const FEEDS:=["feed_mix","rice","komatsuna","carrot","corn","edamame","wheat"]

static func near(at: Vector3) -> bool:
	return Vector2(at.x,at.z).distance_to(BANK)<4.2

static func get_net(i: int) -> Dictionary:
	if i<0 or i>=NAMES.size():return {}
	return GameState.flags.get("pond_nets",{}).get(str(i),{})

static func put(i: int,row: Dictionary) -> void:
	var nets: Dictionary=GameState.flags.get("pond_nets",{})
	if row.is_empty():nets.erase(str(i))
	else:nets[str(i)]=row
	GameState.flags.pond_nets=nets

static func needed(id: String) -> int:
	return int(SPECIES[id][0])

static func liked(id: String,feed_id: String) -> bool:
	return feed_id=="feed_mix" or feed_id in SPECIES[id][1]

static func likes(id: String) -> String:
	return "%s、%s或青料"%[GameState.item_name(SPECIES[id][1][0]),GameState.item_name(SPECIES[id][1][1])]

static func ready(net: Dictionary) -> bool:
	return not net.is_empty() and int(net.days)>=needed(net.fish)

static func fed(net: Dictionary) -> bool:
	return int(net.get("fed",-1))==GameState.day

static func washed(net: Dictionary) -> bool:
	return int(net.get("wash",-1))==GameState.day

static func stock(i: int,id: String) -> String:
	if i<0 or i>=NAMES.size() or not SPECIES.has(id):return "这种鱼不适合在浅水网箱里养。"
	if not get_net(i).is_empty():return "这一网已经住满了。"
	var why:=FieldJournal.block({id:1},{},4)
	if why!="":return why
	put(i,{"fish":id,"days":0,"good":0})
	FieldJournal.exchange({id:1},{},4)
	return "%s已放进%s。喜欢%s，每天可以喂一次。"%[GameState.item_name(id),NAMES[i],likes(id)]

static func feed(i: int,id: String) -> String:
	var net:=get_net(i)
	if net.is_empty() or ready(net):return "这只网箱现在不需要投喂。"
	if fed(net):return "今天喂过了。明天再来。"
	if id not in FEEDS:return "这份材料不适合喂鱼。"
	var why:=FieldJournal.block({id:1},{},3)
	if why!="":return why
	net.food=id
	net.fed=GameState.day
	put(i,net)
	FieldJournal.exchange({id:1},{},3)
	if not liked(net.fish,id):return "喂饱了。再用它们爱吃的饲料配合清网，收成会更好。"
	return "正合胃口，今晚会记一次精养。" if washed(net) else "正合胃口。今天再清一次网，能记一次精养。"

static func clean(i: int) -> String:
	var net:=get_net(i)
	if net.is_empty() or ready(net):return "现在不用清网。"
	if washed(net):return "网眼已经清理干净了。"
	if not FieldJournal.can_work(4):return "天色晚了，明天再来。"
	net.wash=GameState.day
	put(i,net)
	if FieldOrders.installed("filter"):
		var other:=get_net(1-i)
		if not other.is_empty() and not ready(other):
			other.wash=GameState.day
			put(1-i,other)
	FieldJournal.cost(4)
	return "清走了网眼里的浮叶。配上喜欢的饲料，今晚能记一次精养。"

static func harvest(i: int,withdraw:=false) -> String:
	var net:=get_net(i)
	if net.is_empty():return "网箱里还没有鱼虾。"
	var done:=ready(net)
	if not done and not withdraw:return "还没长成，先让它们在水里游吧。"
	var amount:=1 if not done else 2+int(int(net.good)>=2)
	var bundle:={net.fish:amount}
	var why:=FieldJournal.block({},bundle,3)
	if why!="":return why
	put(i,{})
	if done:
		FieldJournal.record("net")
		FieldJournal.produce(bundle)
	FieldJournal.exchange({},bundle,3)
	Audio.sting("item")
	return "起网，收到"+FieldJournal.contents(bundle)+"。" if done else "收回原来放入的"+GameState.item_name(net.fish)+"。"

static func dusk() -> void:
	for i in NAMES.size():
		var net:=get_net(i)
		if net.is_empty() or ready(net) or not fed(net):continue
		if washed(net) and liked(net.fish,net.food):net.good=int(net.good)+1
		net.days=int(net.days)+1
		net.erase("food")
		net.erase("fed")
		put(i,net)
