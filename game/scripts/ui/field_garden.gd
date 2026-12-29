class_name FieldGarden
extends RefCounted
## Alternate spreads for choosing a layout and visiting flowers. A player
## can plan away from the garden, but the last step needs the live plot IDs.
static func tools(book: FieldBook,near: bool) -> void:
	var top:=book.row(book.left,7)
	var label:=UITheme.label("荷塘菜园  1–6",24,FieldBook.INK)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(label)
	book.button(top,"Layout","排种图",open_plan.bind(book),false,"farm")
	book.button(top,"SwapCrop","换茬",FieldStore.begin.bind(book,"trays"))
	var open:=book.button(top,"Bees","引蜂",open_trip.bind(book),false,"crop_sunflower")
	open.tooltip_text="给还在长的菜浇足水，再带小蜜蜂到花间选增产或留种。" if near else "先看引蜂的做法，到了荷塘菜园就能试。"

static func open_plan(book: FieldBook) -> void:
	book.detail="layout"
	book.plan={}
	for i in 6:
		if GameState.plot_state(TerraceGarden.BEDS[i])=="tilled":
			book.bed=i
			break
	book.message("先排种子，确认以后才播种。按 1 至 6 选畦。")

static func _select(book: FieldBook,i: int) -> void:
	book.bed=i
	book.message("")

static func _place(book: FieldBook,crop: String) -> void:
	var id: String=TerraceGarden.BEDS[book.bed]
	if GameState.plot_state(id)!="tilled":return
	if crop=="":
		book.plan.erase(id)
	else:
		var from:=_swap_from(book,crop)
		if from!="":
			if book.plan.has(id):book.plan[from]=book.plan[id]
			else:book.plan.erase(from)
			book.plan[id]=crop
			book.message("第 %d 畦和第 %d 畦换好了，只改动了草稿。"%[book.bed+1,TerraceGarden.BEDS.find(from)+1])
			return
		if not _can_assign(book,crop):return
		book.plan[id]=crop
		for n in range(1,6):
			var ix:=posmod(book.bed+n,6)
			var key: String=TerraceGarden.BEDS[ix]
			if not book.plan.has(key) and GameState.plot_state(key)=="tilled":
				book.bed=ix
				break
	book.message("")

static func _can_assign(book: FieldBook,crop: String) -> bool:
	return book.plan.get(TerraceGarden.BEDS[book.bed])==crop or GardenPlan.stock(crop)>int(GardenPlan.counts(book.plan).get(crop,0))

static func _swap_from(book: FieldBook,crop: String) -> String:
	if _can_assign(book,crop):return ""
	for id: String in TerraceGarden.BEDS:
		if book.plan.get(id)==crop:return id
	return ""

static func _auto(book: FieldBook) -> void:
	book.plan=GardenPlan.suggest(book.plan)
	book.message("已试排。点一畦，能和另一畦互换种子，确认前不消耗种子。" if not book.plan.is_empty() else "先领种子或到小卖部买几包种子。")

static func _keep(book: FieldBook) -> void:
	book.message(GardenPlan.keep(book.plan))

static func _recall(book: FieldBook) -> void:
	book.plan=GardenPlan.recall()
	book.message("只在空畦恢复上次的安排，已经种好的菜不会动。")

static func _sow(book: FieldBook) -> void:
	if not TerraceGarden.near(book.location()):return
	var why:=GardenPlan.check(book.plan)
	if why!="":
		book.message(why)
		return
	var draft:=book.plan
	book.plan={}
	book.detail=""
	book.plot_job(draft.keys(),"sow",GardenPlan.seed.bind(book.location(),draft))

static func draw_plan(book: FieldBook,near: bool) -> void:
	var g:=GameState
	var draft:=book.plan
	var gain:=GardenPlan.preview(draft)
	var cost:=GardenPlan.counts(draft)
	var a:=book.left
	var b:=book.right
	book.heading(a,"排种图　·　先选畦，再选种","farm")
	var grid:=book.grid(a,3,8)
	for i in 6:
		var pid: String=TerraceGarden.BEDS[i]
		var crop: String=draft.get(pid,g.plots[pid].crop)
		var planted: bool=g.plots[pid].crop!=""
		var tag: String="已种" if planted else ("待播种" if crop!="" else "空畦")
		if gain.pair.has(pid):tag="搭种"
		if gain.rotate.has(pid):tag=("搭种＋轮作" if gain.pair.has(pid) else "轮作")
		var missing: bool=draft.has(pid) and int(cost.get(crop,0))>GardenPlan.stock(crop)
		if missing:tag="缺种子"
		if not g.plots[pid].open:tag="未领地"
		var title: String="%d  %s\n%s"%[i+1,g.item_name(crop) if crop!="" else "—",tag]
		var card:=book.button(grid,"PlanBed%d"%i,title,_select.bind(book,i),book.bed==i,"" if crop=="" else g.item(crop).icon)
		card.disabled=not g.plots[pid].open
		card.custom_minimum_size=Vector2(160,75)
		card.add_theme_font_size_override("font_size",18)
		card.add_theme_constant_override("icon_max_width",27)
		if missing:card.add_theme_color_override("font_color",Color("9d361b"))
		book.keys.append(card)
	var row:=book.row(a,7)
	book.button(row,"FillPlan","试排空畦",_auto.bind(book),false)
	book.button(row,"RememberPlan","记住种法",_keep.bind(book))
	book.button(row,"RecallPlan","照上次",_recall.bind(book),false,"",g.flags.has("bed_pattern"))
	book.line(a,"轮作 %d 畦，搭种最多 %d 畦。搭种要一起浇透、过夜才算。"%[gain.rotate.size(),gain.pair.size()],19)
	var bottom:=book.row(a,7)
	book.button(bottom,"ResetPlan","清空草稿",open_plan.bind(book))
	book.button(bottom,"LeavePlan","回菜园",book.select_page.bind("beds"))
	var selected: String=TerraceGarden.BEDS[book.bed]
	if not g.plots[selected].open:
		book.line(b,TerraceGarden.UNLOCK)
		return
	var can: bool=g.plot_state(selected)=="tilled"
	var right:=book.row(b)
	right.add_child(UITheme.label("第 %d 畦　·　%s"%[book.bed+1,"可用种子" if can else "已经种好"],24,FieldBook.INK))
	if draft.has(selected):book.button(right,"ClearOne","撤下这包",_place.bind(book,""))
	var list:=book.scroll(b,178)
	var bag:=GardenPlan.available()
	if not can:
		book.line(list,"这畦的菜还在地里。可以先挪到苗盘，也可以收好成熟的菜再改种。")
		book.button(list,"PlanTrays","移栽和换茬",FieldStore.begin.bind(book,"trays"))
	elif bag.is_empty():
		book.line(list,"种匣和背包里都没有露天种子。第一次来，先回菜园领种子盒。")
	else:
		for crop in bag:
			var free:=GardenPlan.stock(crop)-int(cost.get(crop,0))
			var dest:=str(TerraceGarden.FAMILY[crop])
			var saved:=GardenPlan.saved(crop)
			var note:=("　·　匣中 %d"%saved) if saved>0 else ("　·　轮作 +1" if TerraceGarden.can_rotate(selected,crop) else "")
			var text:="%s　%s　剩 %d 包%s"%[g.item_name(crop),dest,maxi(free,0),note]
			var from:=_swap_from(book,crop)
			if from!="":text="%s　%s　与第 %d 畦互换"%[g.item_name(crop),dest,TerraceGarden.BEDS.find(from)+1]
			var tile:=book.button(list,"Set_"+crop,text,_place.bind(book,crop),draft.get(selected)==crop,g.item(crop).icon)
			tile.add_theme_font_size_override("font_size",19)
	var why:=GardenPlan.check(draft)
	book.line(b,why if why!="" else "先用种匣，再取背包中未预留的种子。",19,FieldBook.GOLD)
	if near:
		book.button(b,"SowPlan","按图播种  ·  %d 畦  /  %d 分钟"%[draft.size(),draft.size()*3],_sow.bind(book),true,"seed_carrot",why=="")
	else:
		book.link(b,"到荷塘菜园播种","plot_bed4")

static func open_trip(book: FieldBook) -> void:
	book.detail="pollen"
	book.trip=PollenTrip.new()
	book.message("飞到花心再松开方向键，停一小会儿就能采粉。点选目标也可以。")

static func _commit(book: FieldBook) -> void:
	var result:=book.trip.finish(book.location())
	if book.trip.settled:book.detail=""
	book.message(result)

static func draw_trip(book: FieldBook,near: bool) -> void:
	var g:=GameState
	var run:=book.trip
	var l:=book.left
	var r:=book.right
	var best:=int(g.flags.get("bee_best",0))
	book.heading(l,"花间引蜂　·　%d 畦能访花"%run.candidates.size(),"crop_sunflower")
	book.heading(r,"金花增产，蓝花留种","seed_sunflower")
	book.line(r,"先点一朵花，再点亮圈里的菜。每次带一份花粉，每畦每茬只能选一次。也能用方向键或 WASD 飞行。",20)
	book.line(r,"金花　收菜时多一份。\n蓝花　采收时存一包同种种子，排种图会优先用它。",20,FieldBook.INK)
	if not near or run.candidates.is_empty():
		book.line(l,"浇过水、还没成熟的菜能引来蜜蜂。没水就先接通竹渠。收获以后，再生的作物也能重新访花。")
		book.line(l,"每畦花 2 分钟。收成前随时能继续，放弃这趟不会扣时间。")
		if not near:book.link(r,"标记荷塘菜园","plot_bed4")
		else:book.button(r,"ToWater","去接竹渠",book.select_page.bind("pipes"),true,"water_leaf")
		book.button(r,"BackBeds","回菜园",book.select_page.bind("beds"))
		return
	var hint:=book.line(r,"",20,FieldBook.GOLD)
	hint.custom_minimum_size.y=55.
	var done:=book.button(r,"CommitPollen","确认授粉",_commit.bind(book),true)
	var actions:=book.row(r)
	book.button(actions,"ResetPollen","重新飞",open_trip.bind(book))
	book.button(actions,"BackBeds","取消这趟",book.select_page.bind("beds"))
	var surface:=BeeGarden.new()
	surface.setup(run,hint,done)
	l.add_child(surface)
	book.line(l,"六畦纪录  %s　·　挑战 18 秒，超时仍可确认"%["%.2f 秒"%(best*.01) if best>0 else "—"],18)
