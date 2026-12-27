class_name FieldOrders
extends RefCounted
## Optional rotating produce baskets. They are never accepted as quests
## and never reserve ingredients. A group of three mornings shares one board.
const STALL:=Vector2(14.16,-39.58)
const BASKETS:=[
	[["嫩叶汤菜",{"komatsuna":1,"radish":1},"村里的汤锅还差一把嫩叶和一根萝卜。"],
	 ["两色菜篮",{"carrot":1,"komatsuna":1},"胡萝卜切细丝，拌进焯过的青菜里。"],
	 ["晒菜架",{"radish":1,"carrot":1},"天一晴，就把两样根菜切条挂起来。"]],
	[["南岸鱼饭",{"fish_crucian":1,"rice":1},"荷塘南岸的鲫鱼，配寨北稻场的米。"],
	 ["东岸虾串",{"pond_shrimp":2,"lemongrass":1},"去东岸钓河虾，回家门口剪一把香茅。"],
	 ["西岸鲜鱼",{"fish_tilapia":1,"mint":1},"西岸全天有罗非鱼，再添上房前的新薄荷。"]],
	[["清晨蛋篮",{"egg":1,"rice":1},"给鸡群喂一袋米，隔天去鸡舍拿蛋。"],
	 ["山腰午饭",{"hill_chicken":1,"mint":1},"每喂两次鸡，山场会在次日分一份鸡肉。"],
	 ["荷塘双鲜",{"pond_shrimp":1,"fish_crucian":1},"一网河虾配一网鲫鱼，记得分别收好。"]],
	[["炒饭摊",{"garden_rice":1},"用菜园青菜和鸡蛋回家炒饭，留一碗给街坊。"],
	 ["芭蕉小包",{"leaf_prawn":1},"把东岸的河虾带回家，找「榕湾风味」的包烧虾。"],
	 ["烤鱼摊",{"tilapia_fire":1},"用薄荷和香茅烤西岸的罗非鱼，家里或山脚都可以。"]]
]
# [key, title, progress, quota, baskets, materials, effect]
const PLANS:=[
	["reservoir","竹制高位水桶","waterway",2,1,{"bamboo_tube":3,"banana_leaf":1},"一次放水接通六格，额外储水一天。隔天自动浇遍全园。"],
	["float","轻竹浮漂","spots",3,1,{"bamboo_tube":2,"fishing_bait":2},"咬钩多等 1 秒。瞄准抛竿的初始绿圈更宽。"],
	["drinker","鸡舍引水槽","baskets",3,2,{"bamboo_tube":2,"banana_leaf":2},"每天开门时水槽自动装满。照常投喂就能照料雏鸡。"],
	["filter","浮叶拦网","net",2,2,{"bamboo_tube":2,"banana_leaf":2},"西网和东网共用一面拦网。清一网时，同时清好另一网。"]
]
const LABELS:={"waterway":"全通放水","spots":"钓点有获","baskets":"取蛋","net":"起网"}

static func near(at: Vector3) -> bool:
	return Vector2(at.x,at.z).distance_to(STALL)<3.1

static func batch() -> int:
	return (GameState.day-1)/3

static func offer(i: int) -> Array:
	var cycle:=batch()
	# Stagger the lists so the same ingredients aren't always requested together.
	var variant: int=(cycle+[0,cycle,cycle/3,cycle/2][i])%3
	return BASKETS[i][variant]

static func handed(i: int) -> bool:
	var recent: Dictionary=GameState.flags.get("field_receipts",{})
	return int(recent.get(str(i),-1))==batch()

static func price(i: int) -> int:
	var items: Dictionary=offer(i)[1]
	var pay:=12
	for id: String in items:pay+=GameState.sale_value(id,items[id],1.32)
	return pay

static func deliver(i: int,expected: int) -> String:
	var g:=GameState
	if i<0 or i>=BASKETS.size() or expected!=batch():return "菜篮的清单换过了，重新看看吧。"
	if g.daily.has("delivered_basket"):return "今天送过菜篮了。明天再来。"
	if handed(i):return "这一篮已经有人送到了。"
	var request:=offer(i)
	var materials: Dictionary=request[1]
	var why:=FieldJournal.block(materials,{},6)
	if why!="":return why
	var value:=price(i)
	var recent: Dictionary=g.flags.get("field_receipts",{})
	recent[str(i)]=batch()
	g.flags.field_receipts=recent
	g.daily.delivered_basket={"title":request[0],"pay":value}
	var sold: Dictionary=g.daily.get("sold_n",{})
	for key: String in materials:sold[key]=int(sold.get(key,0))+int(materials[key])
	g.daily.sold_n=sold
	FieldJournal.record("deliveries")
	FieldJournal.exchange(materials,{},6)
	g.earn(value,"田园菜篮")
	g.add_xp(3)
	Audio.sting("item")
	return "送到「%s」，收到 %d 生活币和 3 点种植经验。"%[request[0],value]

static func installed(id: String) -> bool:
	return FieldJournal.progress("built_"+id)>0

static func build(i: int) -> String:
	if i<0 or i>=PLANS.size():return ""
	var plan: Array=PLANS[i]
	if installed(plan[0]):return "这件已经装好了。"
	if FieldJournal.progress("deliveries")<int(plan[4]) or FieldJournal.progress(plan[2])<int(plan[3]):return "先完成图纸上的两项要求。"
	var why:=FieldJournal.block(plan[5],{},15)
	if why!="":return why
	FieldJournal.record("built_"+str(plan[0]))
	FieldJournal.exchange(plan[5],{},15)
	Audio.sting("item")
	return "装好了"+str(plan[1])+"。"+str(plan[6])
