class_name FieldJournal
extends RefCounted
## All optional field records live under flags, including for saves predating
## the north gate. Looking at an unopened book does not initialise the farm.
const MILESTONES := [
	["first_crop","开第一畦","在荷塘菜园收获一畦",1,{"fertilizer":1}],
	["borders","隔畦花香","收一次有邻作加成的作物",1,{"seed_sunflower":2}],
	["rotate","轮作换茬","收获两次轮作的作物",2,{"seed_corn":2}],
	["waterway","一渠春水","在三个不同的日子打通六节水渠并灌溉",3,{"bamboo_tube":3}],
	["baits","自制鱼饵","用自制饵钓起三尾鱼虾",3,{"rice":3}],
	["release","水里见","放流三次新钓到的鱼虾",3,{"bait_green":4}],
	["spots","沿水而行","在四个不同钓点收竿有获",4,{"bait_prawn":4}],
	["hatch","新伙伴","照料一只雏鸡长大",1,{"feed_mix":3}],
	["net","满网归来","收获两网养大的鱼虾",2,{"mint":2,"lime":2}],
	["earth","回到田里","用鸡舍清出来的垫草沤好一袋肥",1,{"seed_pumpkin":2}],
	["planned_beds","田畦有序","用排种图种下六畦菜，可分次完成",6,{"seed_tomato":2}],
	["bee_seed","留一缕花香","采收三畦用蓝花授过粉的菜",3,{"seed_eggplant":2}],
	["bee_sprint","穿花过垄","18 秒内让蜜蜂访问全部六畦",1,{"fertilizer":2}],
	["transplanted","换个邻居","把苗盘里的作物移回菜园",1,{"bamboo_tube":2}],
	["derby_medals","三竿有获","在三竿赛累计拿两次奖牌",2,{"bait_prawn":4}],
	["derby_gold","水上金牌","三竿赛拿到一次 250 分",1,{"feed_mix":3}],
	["first_whistle","闻声而归","不重听也没点错，带鸡群回家",1,{"rice":3}],
	["swims","鱼贯而行","带队沿网巡游三次",3,{"corn":3}],
	["offspring","生生不息","养大留在网里的下一代并起网",1,{"feed_mix":3}],
	["fairs","赶集的日子","在收菜亭完成一次三鲜摊出摊",1,{"seed_corn":2,"seed_edamame":2}]
]

static func data() -> Dictionary:
	return GameState.flags.get("field_book",{})

static func record(key: String, amount:=1) -> void:
	var book:=data()
	book[key]=int(book.get(key,0))+amount
	GameState.flags.field_book=book

static func progress(key: String) -> int:
	return int(data().get(key,0))

static func can_work(minutes: int) -> bool:
	return minutes==0 or (minutes>0 and GameState.minute+minutes<=GameState.DAY_END-30.)

static func cost(minutes: int) -> void:
	if minutes>0:GameState.skip_to(GameState.minute+minutes)
	else:GameState.state_changed.emit()

static func contents(items: Dictionary) -> String:
	var labels:=PackedStringArray()
	for item: String in items:
		labels.append("%s ×%d"%[GameState.item_name(item),items[item]])
	return "、".join(labels)

## Preflight both sides against one post-exchange bag. A full last slot may
## be freed by the input. Reserved festival goods must stay in the bag.
static func block(inputs: Dictionary, outputs: Dictionary, minutes:=0) -> String:
	var g:=GameState
	if not can_work(minutes):return "天色晚了，明天再来。"
	var change: Dictionary={}
	for key: String in inputs:
		if int(inputs[key])<1 or not g.items_db.has(key) or g.is_key_item(key):return "这种材料不能使用。"
		if g.unreserved_count(key)<int(inputs[key]):
			return "%s不够，还缺 %d 份可用的材料。"%[g.item_name(key),int(inputs[key])-g.unreserved_count(key)]
		change[key]=-int(inputs[key])
	for key: String in outputs:
		if not g.items_db.has(key) or int(outputs[key])<1 or g.is_key_item(key):return "这种物品不能入包。"
		change[key]=int(change.get(key,0))+int(outputs[key])
	if not g.can_add_bundle(change):return "背包装不下，东西先留在原处。"
	return ""

static func exchange(inputs: Dictionary,outputs: Dictionary,minutes:=0) -> String:
	var why:=block(inputs,outputs,minutes)
	if not why.is_empty():return why
	var g:=GameState
	for key: String in inputs:
		g.inventory[key]=g.count(key)-int(inputs[key])
		if int(g.inventory[key])==0:g.inventory.erase(key)
	for key: String in outputs:g.inventory[key]=g.count(key)+int(outputs[key])
	g.inventory_changed.emit()
	cost(minutes)
	return ""

## Only real collected products go into this row. Stocking, transferring
## and withdrawing immature fish leave both catch and sale totals alone.
static func produce(bundle: Dictionary) -> void:
	var all: Dictionary=GameState.daily.get("raised",{})
	for item: String in bundle:all[item]=int(all.get(item,0))+int(bundle[item])
	GameState.daily.raised=all

static func claim(key: String) -> String:
	for row: Array in MILESTONES:
		if row[0]!=key:continue
		if progress("paid_"+key)>0:return "这份谢礼已经领过了。"
		if progress(key)<int(row[3]):return "再试几次，就能领到这份谢礼。"
		var why:=block({},row[4])
		if why!="":return why
		record("paid_"+key)
		exchange({},row[4])
		Audio.sting("item")
		return "收到 "+contents(row[4])+"。"
	return ""

static func mark_spot(id: String) -> void:
	if progress("spot_"+id)>0:return
	record("spot_"+id)
	record("spots")
