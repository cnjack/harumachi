class_name VillageFood
extends RefCounted
## Each crop is a single harvest per game day. The chicken keeper holds an
## uncollected basket indefinitely. No midnight callback consumes or auto-sells it.
const PATCHES := {
	"harvest_grass":["lemongrass",Vector2(21.79,10.06),2,"剪香茅草"],
	"harvest_mint":["mint",Vector2(21.79,11.48),2,"摘薄荷"],
	"harvest_rice":["rice",Vector2(22.68,-43),3,"舂一箩新米"],
	"harvest_bamboo":["bamboo_tube",Vector2(-29,-88),2,"取备好的香竹筒"],
	"harvest_leaf":["banana_leaf",Vector2(12,-88),2,"剪芭蕉叶"],
	"harvest_lime":["lime",Vector2(.5,-111),2,"摘青柠"]
}
const COOP := Vector2(30,103)
const FIRE := ["","grass_fish","lime_prawn","leaf_prawn","grass_chicken","bamboo_rice","tilapia_fire","lotus_lime","roast_egg"]
const POND := Vector2(-13,-62)
const RADII := Vector2(16,12)
const WATER_Y := .072
const SPOTS := {
	"pond_south":{"species":["fish_crucian"],"name":"荷塘南岸","habitat":"pond","stand":Vector2(-13,-48.35),"float":Vector2(-13,-53.3)},
	"pond_east":{"species":["pond_shrimp"],"name":"荷塘东岸","habitat":"pond","stand":Vector2(4.75,-62),"float":Vector2(-.4,-62)}
}
const WEST:={"species":["fish_tilapia","fish_loach","fish_lotus"],"name":"荷塘西岸","habitat":"pond","stand":Vector2(-31.3,-62),"float":Vector2(-25.4,-62)}
const ROADS := [
	[-44.,-62.,-31.4,-62.],[-13.,-85.,-13.,-76.42],
	[19.7,-11.,19.7,-115.],[-44.,-11.,-44.,-115.],
	[-44.,-36.,19.7,-36.],[-44.,-85.,19.7,-85.],[-44.,-114.,19.7,-114.],
	[-13.,-36.,-13.,-48.5],[4.7,-62.,19.7,-62.],
	[-29.,-85.,-29.,-114.],[.5,-85.,.5,-114.],
	[19.7,-115.,19.7,-186.],[-44.,-115.,-44.,-182.],
	[-44.,-143.,19.7,-143.],[-44.,-172.,19.7,-172.],
	[-2.,-143.,-2.,-172.],[19.7,-151.,27.,-151.],[19.7,-178.,32.,-178.],
	[-44.,-102.,-29.,-102.],[19.7,-62.,34.,-62.],[34.,-62.,34.,-114.],[19.7,-114.,34.,-114.],
]
const TITLE := {"harvest_rice":"寨北稻场","harvest_bamboo":"青竹林","harvest_leaf":"芭蕉林","harvest_lime":"青柠园"}

static func all_spots() -> Dictionary:
	return SPOTS.merged({"pond_west":WEST})

static func outline() -> PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in 80:
		var a:=TAU*i/80.
		var r:=1.+.063*sin(4*a)*sin(3*a)+.027*sin(8*a)
		pts.append(POND+Vector2(cos(a),sin(a))*RADII*r)
	return pts

static func spent(id: String) -> bool:
	return int(GameState.daily.get(id,0))>0

static func coop() -> Dictionary:
	return GameState.flags.get("hill_hens",{})

static func ready() -> bool:
	var day:=int(coop().get("fed",-1))
	return day>0 and day<GameState.day

static func prompt(id: String) -> String:
	if id=="harvest_coop":
		if ready():return "取鸡蛋和山场分的鸡肉" if int(coop().feeds)%2==0 else "捡鸡蛋 · 还差一次照料可分鸡肉"
		if int(coop().get("fed",-1))==GameState.day:return "鸡群吃饱了 · 明天来捡蛋"
		return "山腰鸡舍 · 喂米 ×1，隔天收蛋"
	if not PATCHES.has(id):return ""
	var row: Array=PATCHES[id]
	return GameState.item_name(row[0])+" · 明早再来" if spent(id) else "%s ×%d"%[row[3],row[2]]

static func gather(id: String) -> String:
	if id=="harvest_coop":return _tend()
	if not PATCHES.has(id):return ""
	if spent(id):return "今天已经收过了，明早再来。"
	var row: Array=PATCHES[id]
	if not GameState.can_add(row[0],row[2]):return "背包满了，腾出一格再来。"
	GameState.daily[id]=1
	GameState.add_item(row[0],row[2],true)
	var guide: String={"harvest_rice":"留一袋喂鸡，另一袋做竹筒饭。","harvest_bamboo":"带上米，可以去烧烤摊试火候。",
		"harvest_mint":"配鸡蛋就能煎一盘。","harvest_grass":"去荷塘南岸钓条鲫鱼吧。",
		"harvest_leaf":"带回家，能包烧虾，也能铺手抓饭。","harvest_lime":"配荷塘东岸的河虾正好。"}[id]
	return "%s ×%d  ·  %s"%[GameState.item_name(row[0]),row[2],guide]

static func _tend() -> String:
	return HillFlock.collect() if ready() else HillFlock.feed("rice")
