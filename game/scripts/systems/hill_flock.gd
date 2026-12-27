class_name HillFlock
extends RefCounted
## The keeper sets aside the whole basket overnight. Missed visits neither
## age the chick nor spoil eggs. Old saves only have 'fed' and 'feeds'.
const BOARD:=Vector2(28.67,100.16)
const VEGETABLES:=["komatsuna","carrot","radish","cucumber","edamame","pumpkin","corn","tomato","potato","watermelon"]
const GRAINS:=["rice","wheat","corn"]
const CHICKS:=["小米","芝麻","梨花"]
const SIGNS:=[
	["母鸡在脚边转圈，把头往掌心里钻。","摸摸头","它眯着眼，把脖子缩进了翅膀。"],
	["鸡群围着落叶，一边踢土一边往这边看。","翻翻土","它们找到了草籽，咯咯地叫起来。"],
	["鸡群全挤到了棚子底下，抬头看着竹帘。","拉竹帘","风吹过鸡舍，几只鸡舒舒服服地摊开翅膀。"]
]
const MAX_TRUST:=6

static func near(pos: Vector3) -> bool:
	var p:=Vector2(pos.x,pos.z)
	return p.distance_to(BOARD)<=4. or p.distance_to(VillageFood.COOP)<=4.

static func read() -> Dictionary:
	return VillageFood.coop()

static func today(key: String) -> bool:
	return int(read().get(key,-1))==GameState.day

static func age() -> int:
	return int(read().get("age",-1))

static func trust() -> int:
	return int(read().get("trust",0))

static func name_of_chick() -> String:
	return CHICKS[clampi(int(read().get("chick",0)),0,CHICKS.size()-1)]

static func cue() -> int:
	return posmod(GameState.day*7+int(read().get("chick",0)),SIGNS.size())

static func store(flock: Dictionary) -> void:
	GameState.flags.hill_hens=flock

static func mix(grain: String,leaf: String) -> String:
	if grain not in GRAINS or leaf not in VEGETABLES or grain==leaf:return "挑一份谷物和另一种蔬菜。"
	var why:=FieldJournal.exchange({grain:1,leaf:1},{"feed_mix":3},6)
	if why!="":return why
	return "拌好了青料 ×3。鸡群和网箱里的鱼虾都爱吃。"

static func basket() -> Dictionary:
	var row:=read()
	if not row.has("fed"):return {}
	var bundle:={"egg":1+int(row.get("extra_eggs",0))}
	if int(row.get("feeds",0))%2==0:bundle.hill_chicken=1
	return bundle

static func collect() -> String:
	if not VillageFood.ready():return "隔天来取，鸡舍会留好整篮。"
	var products:=basket()
	if not GameState.can_add_bundle(products):return "背包放不下，整篮先留在鸡舍。"
	var row:=read()
	row.erase("fed")
	row.erase("extra_eggs")
	store(row)
	FieldJournal.record("baskets")
	FieldJournal.produce(products)
	var rank:=1+int(int(products.egg)>=2)+int(age()==2 or trust()>=MAX_TRUST)
	for kind: String in products:FieldFair.mark(2,kind,rank)
	FieldJournal.exchange({},products)
	Audio.sting("item")
	return "收了"+FieldJournal.contents(products)+"。"+("今天还可以喂一次。" if products.has("hill_chicken") else "再喂一次，山场还会分鸡肉。")

static func feed(item: String) -> String:
	if item not in ["rice","wheat","corn","feed_mix"]:return "这份材料不适合喂鸡。"
	if VillageFood.ready():return "鸡蛋还在篮里，取走整篮再喂。"
	if today("fed"):return "已经吃饱啦。明天来取，不来取也会留着。"
	if GameState.unreserved_count(item)<1:
		if item=="rice":return "要一袋没预留的米。去寨北稻场舂米，或在小卖部买。"
		return "还缺一份可用的"+GameState.item_name(item)+"。"
	var row:=read()
	row.fed=GameState.day
	row.feeds=int(row.get("feeds",0))+1
	row.extra_eggs=int(item=="feed_mix")+int(age()==2)+int(trust()>=MAX_TRUST and today("water"))
	row.last_feed=item
	store(row)
	GameState.remove_item(item,1)
	return "喂了%s。明天可取%s。"%[GameState.item_name(item),FieldJournal.contents(basket())]

static func water() -> String:
	if today("water"):return "水槽还是满的。"
	if not FieldJournal.can_work(3):return "天色晚了，明天再来。"
	var row:=read()
	row.water=GameState.day
	if trust()>=MAX_TRUST and today("fed"):row.extra_eggs=int(row.get("extra_eggs",0))+1
	store(row)
	FieldJournal.cost(3)
	return "换上了清水。鸡群吃饱、有水，雏鸡才会长大。"

static func respond(choice: int) -> String:
	if today("pet"):return "鸡群今天已经陪你玩过啦。"
	if choice!=cue():return "它们还是望着你。再仔细看看鸡群的动作。"
	if not FieldJournal.can_work(4):return "天色晚了，明天再来。"
	var row:=read()
	row.pet=GameState.day
	var more:=trust()<MAX_TRUST
	row.trust=mini(MAX_TRUST,trust()+1)
	if more and int(row.trust)==MAX_TRUST and today("water") and today("fed"):row.extra_eggs=int(row.get("extra_eggs",0))+1
	store(row)
	FieldJournal.cost(4)
	return str(SIGNS[choice][2])+("  亲近 +1" if more else "")

static func nest(chick: int) -> String:
	if age()>=0:return "鸡窝里已经有新伙伴了。"
	if chick<0 or chick>=CHICKS.size():return ""
	if int(read().get("feeds",0))<1:return "先让大鸡吃饱，再来安置小鸡。"
	var items:={"egg":1,"banana_leaf":1}
	var why:=FieldJournal.block(items,{},8)
	if why!="":return why
	var row:=read()
	row.age=0
	row.chick=chick
	store(row)
	FieldJournal.exchange(items,{},8)
	return "给%s铺好了小窝。喂饱、换水后过一夜就能破壳。"%name_of_chick()

static func clean() -> String:
	var row:=read()
	if row.has("compost_at"):return "上一袋肥还在沤，明天再来看。"
	if not today("fed"):return "喂饱鸡群以后再来换垫草。"
	if today("clean"):return "垫草刚换好。"
	if not FieldJournal.can_work(6):return "天色晚了，明天再来。"
	row.clean=GameState.day
	row.compost_at=GameState.day+1
	store(row)
	FieldJournal.cost(6)
	return "把旧垫草和鸡粪拢成一堆，明早来装袋。"

static func collect_compost() -> String:
	var row:=read()
	if int(row.get("compost_at",99999999))>GameState.day:return "堆肥还没沤好。"
	var bag:={"fertilizer":1}
	var why:=FieldJournal.block({},bag)
	if why!="":return why
	row.erase("compost_at")
	store(row)
	FieldJournal.record("earth")
	FieldJournal.produce(bag)
	FieldJournal.exchange({},bag)
	return "装好堆肥 ×1。施在未成熟的菜上，长得更快，收成也多。"

static func dawn() -> void:
	if not FieldOrders.installed("drinker"):return
	var row:=read()
	row.water=GameState.day
	store(row)

static func dusk() -> void:
	if age() not in [0,1] or not today("water") or not today("fed"):return
	var row:=read()
	row.age=age()+1
	if int(row.age)==2:FieldJournal.record("hatch")
	store(row)
