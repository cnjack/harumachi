class_name FieldTackle
extends RefCounted
## The forecast and the actual weighted draw share the same eligible pool.
## This never introduces a species into a time slot or a spot where it cannot live.
const BAITS:=["fishing_bait","bait_green","bait_prawn"]
const METHODS:=["平钓","浮钓","沉底"]
const COST:=[12,10,15]
const PLANT:=["fish_tilapia","fish_crucian","fish_lotus","fish_carp","fish_ayu"]
const SURFACE:=["fish_ayu","fish_trout","fish_lotus","pond_shrimp","fish_tilapia"]
const VEGETABLES:=["komatsuna","edamame","corn","radish","carrot","pumpkin"]
const TIPS:=[
	"平钓适合看清鱼情，普通鱼饵不挑鱼。",
	"浮钓更容易遇到水面的鱼虾，等待短，个头略小。",
	"沉底容易碰上泥鳅、鳗鱼和湖鲈等。鱼更大，收线也更费劲。"
]

static func bait() -> String:
	var chosen:=str(GameState.flags.get("preferred_bait",BAITS[0]))
	if chosen in BAITS and GameState.unreserved_count(chosen)>0:return chosen
	for id: String in BAITS:
		if GameState.unreserved_count(id)>0:return id
	return BAITS[0]

static func method() -> int:
	return clampi(int(GameState.flags.get("preferred_method",0)),0,2)

static func make(item: String) -> String:
	if item!="pond_shrimp" and item not in VEGETABLES:return "这种材料不能做饵。"
	var result:={"bait_prawn":4} if item=="pond_shrimp" else {"bait_green":5}
	var why:=FieldJournal.exchange({"rice":1,item:1},result,6)
	return "调好了"+FieldJournal.contents(result)+"。在钓点按数字键换饵。" if why=="" else why

static func pool(id: String,lure: String,technique: int,at_hour:=-1.,sky:="") -> Array:
	var rows:=GameState.spot_fish_pool(id,at_hour,sky)
	for row: Dictionary in rows:
		var plant: bool=row.id in PLANT
		var surface: bool=row.id in SURFACE
		if (lure==BAITS[1] and plant) or (lure==BAITS[2] and not plant):row.weight*=2.65
		if (technique==1 and surface) or (technique==2 and not surface):row.weight*=2.1
	return rows

static func forecast(id: String,lure: String,technique: int,at_hour:=-1.,sky:="") -> String:
	var h:=GameState.hour() if at_hour<0 else at_hour
	if h*60+COST[technique]>GameState.DAY_END-30:return "天很晚了，明早再来。"
	var rows:=pool(id,lure,technique,h,sky)
	if rows.is_empty():return "这会儿水面很静。"
	var total:=0.
	for entry: Dictionary in rows:total+=float(entry.weight)
	var names:=PackedStringArray()
	var sum:=0.
	var last:=0
	for entry: Dictionary in rows:
		sum+=float(entry.weight)
		var end:=roundi(sum/total*100.)
		names.append("%s %d%%"%[GameState.item_name(entry.id),end-last])
		last=end
	return "　".join(names)

static func benefit(lure: String,technique: int,precision: float) -> float:
	var extra:=.045 if lure==BAITS[1] else 0.
	if technique==2:extra-=.026
	return extra+precision*.048

static func quality_roll(value: float,lure: String,technique: int,precision: float) -> float:
	var lift: float=(.15 if lure==BAITS[2] else 0.)+[0.,-.12,.16][technique]+precision*.09
	return clampf(value*(1.+lift) if lift<0 else lerpf(value,1.,lift),0.,1.)

static func spot_ids() -> Array:
	return VillageFood.all_spots().keys()+LakesideLayout.SPOTS.keys()

static func empty_net() -> int:
	for i in 2:
		if PondNets.get_net(i).is_empty():return i
	return -1

static func can_queue(spot: String,fish: String) -> bool:
	return spot in VillageFood.all_spots() and PondNets.SPECIES.has(fish) and empty_net()>=0

static func time_window(id: String) -> String:
	var periods:=PackedStringArray()
	for slot: Array in GameState.fish_db[id].hours:
		periods.append("%02d–%02d"%[slot[0],slot[1]])
	return " / ".join(periods)
