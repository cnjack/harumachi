class_name FieldFair
extends RefCounted
## The stall asks for evidence of growing, angling and husbandry this week,
## plus one unreserved item per entry. The album stores achievements, not
## an extra inventory. The choice stays local until the player confirms.
const TYPES:=["种植","垂钓","养殖"]
const PLACES:=["plot_bed4","pond_south","harvest_coop"]
const THEMES:=[
	["荷塘早市",["komatsuna","radish","carrot"],["fish_crucian","pond_shrimp"],["egg","duck_egg"]],
	["山野时鲜",["corn","edamame","rice"],["fish_loach","fish_tilapia"],["hill_chicken","fish_crucian"]],
	["水岸小集",["tomato","eggplant","cucumber"],["fish_lotus","fish_carp"],["fish_tilapia","pond_shrimp"]]
]
const GIFTS:=[{"seed_corn":2,"seed_edamame":2},{"bait_green":3,"bait_prawn":3},{"feed_mix":3}]
const THANKS:=["留给菜园","带去钓鱼","照料鸡鱼"]
const MINUTES:=15

static func week() -> int:
	return (GameState.day-1)/7

static func theme() -> Array:
	return THEMES[week()%THEMES.size()]

static func noted() -> Dictionary:
	var log: Dictionary=GameState.flags.get("fresh_week",{})
	if int(log.get("week",-1))==week():return log
	return {}

static func samples(i: int) -> Dictionary:
	return noted().get(str(i),{})

static func done() -> bool:
	return noted().has("sold")

static func rating(i: int,id: String) -> int:
	return int(samples(i).get(id,0))

static func mark(i: int,id: String,quality: int) -> int:
	if done() or i<0 or i>=3 or quality<1:return -1
	var previous:=rating(i,id)
	var log:=noted()
	log.week=week()
	var section: Dictionary=log.get(str(i),{})
	section[id]=maxi(previous,mini(3,quality))
	log[str(i)]=section
	GameState.flags.fresh_week=log
	return previous

static func unhook(catch: Dictionary) -> void:
	if int(catch.get("week",-1))!=week() or done():return
	var before:=int(catch.get("old_rank",-1))
	if before<0:return
	var wild:=samples(1)
	if before==0:wild.erase(catch.fish)
	else:wild[catch.fish]=before

static func crop(id: String,fruit: String,fertilised: bool) -> void:
	var status:=TerraceGarden.get_info(id)
	var tended:=fertilised or status.has("pollen")
	var match_soil: bool=status.get("rotated",false) or status.get("border",false)
	mark(0,fruit,1+int(tended)+int(match_soil))

static func showgrade(score: int) -> String:
	if score>=90:return "金穗"
	if score>=70:return "银穗"
	if score>=50:return "铜穗"
	return "开张"

static func favourites(i: int) -> String:
	var names:=PackedStringArray()
	for id: String in theme()[i+1]:names.append(GameState.item_name(id))
	return "、".join(names)

static func points(i: int,id: String) -> int:
	var n:=rating(i,id)
	if n==0:return 0
	return 12+(n-1)*8+int(id in theme()[i+1])*5

static func review(choices: Array) -> Dictionary:
	var price:=0
	var score:=0
	var need: Dictionary={}
	var count:=0
	for i in 3:
		if i>=choices.size():break
		var id:=str(choices[i])
		var value:=points(i,id)
		if value==0:continue
		score+=value
		count+=1
		need[id]=int(need.get(id,0))+1
	if need.size()==3:score+=1
	for id: String in need:price+=GameState.sale_value(id,int(need[id]),1.)
	return {"items":need,"score":score,"count":count,"pay":price+score}

static func choose() -> Array:
	var best:=["","",""]
	var best_count:=-1
	var high:=-1
	var choices:=[[""],[""],[""]]
	var stock: Dictionary={}
	var scores:=[{"":0},{"":0},{"":0}]
	for i in 3:
		for id: String in samples(i):
			if id not in stock:stock[id]=GameState.unreserved_count(id)
			if int(stock[id])<=0:continue
			choices[i].append(id)
			scores[i][id]=points(i,id)
	# Only the wild and the raised entry can be the same item.
	for a: String in choices[0]:
		for b: String in choices[1]:
			for c: String in choices[2]:
				if b!="" and b==c and int(stock[b])<2:continue
				var n:=int(a!="")+int(b!="")+int(c!="")
				var score: int=scores[0][a]+scores[1][b]+scores[2][c]+int(n==3 and b!=c)
				if n>best_count or (n==best_count and score>high):
					high=score
					best_count=n
					best=[a,b,c]
	return best

static func blocked(at: Vector3,expected: int,choices: Array,gift: int) -> String:
	if expected!=week():return "新一周开市了，重新选三样吧。"
	if done():return "这周已经出过摊了。"
	if not FieldOrders.near(at):return "带上三样物产，到菜园南边的收菜亭。"
	if gift<0 or gift>=GIFTS.size():return "选一份回礼。"
	var plan:=review(choices)
	if choices.size()!=3 or int(plan.count)!=3:return "从三类里各挑一份本周亲手收过的物产。"
	return FieldJournal.block(plan.items,GIFTS[gift],MINUTES)

static func sell(at: Vector3,expected: int,choices: Array,gift: int) -> String:
	var why:=blocked(at,expected,choices,gift)
	if why!="":return why
	var plan:=review(choices)
	var g:=GameState
	var log:=noted()
	var record:={"day":g.day,"week":week(),"name":theme()[0],"score":plan.score,"pay":plan.pay,
		"choices":choices.duplicate(),"gift":gift}
	log.sold=record
	if int(g.flags.get("fair_record",{}).get("score",0))<int(plan.score):g.flags.fair_record=record.duplicate(true)
	var sold: Dictionary=g.daily.get("sold_n",{})
	for id: String in plan.items:sold[id]=int(sold.get(id,0))+int(plan.items[id])
	g.daily.sold_n=sold
	g.daily.fresh_stall=true
	FieldJournal.record("fairs")
	if int(plan.score)>=90:FieldJournal.record("gold_fair")
	FieldJournal.exchange(plan.items,GIFTS[gift],MINUTES)
	g.earn(plan.pay,"赶集三鲜摊")
	Audio.sting("item")
	return "三鲜摊 %d 分，得 %d 生活币和%s。"%[plan.score,plan.pay,FieldJournal.contents(GIFTS[gift])]
