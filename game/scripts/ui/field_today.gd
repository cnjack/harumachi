class_name FieldToday
extends RefCounted
## The journal's ribbon always leads here, even inside the house.
static func draw(book: FieldBook) -> void:
	match book.detail:
		"crops":_plants(book)
		"menu":_menu(book)
		_:_today(book)

static func _today(book: FieldBook) -> void:
	var g:=GameState
	var l:=book.left
	var r:=book.right
	book.heading(l,"今天去哪里","compass")
	var care:=book.scroll(l,283)
	var plots:=FieldPlanner.overview()
	for region: String in FieldPlanner.LAND:
		if int(plots[region].open)==0:continue
		var land: Array=FieldPlanner.LAND[region]
		_button(book,care,land[1],land[0],FieldPlanner.land_text(plots[region]),"farm",int(plots[region].ripe)>0)
	_button(book,care,"paddy_board","稻花田",FieldPlanner.paddy(),"paddy_duck",RicePaddy.ripe())
	_button(book,care,"harvest_coop","鸡舍",FieldPlanner.hens(),"hen",VillageFood.ready())
	_button(book,care,"net_board","网箱",FieldPlanner.nets(),"basket_net",PondNets.ready(PondNets.get_net(0)) or PondNets.ready(PondNets.get_net(1)))
	_button(book,care,"field_crate","收菜亭","今天送过了" if g.daily.has("delivered_basket") else "还可以送一篮","field_order")
	book.line(l,"点一处就标到地图上，绿色表示可直接收获。",19)
	book.heading(r,"接下来三天","water_leaf")
	var days:=PackedStringArray()
	for j in 3:
		var sky:=g.weather if j==0 else g.weather_for(g.day+j)
		days.append("%s　%s"%[["今天","明天","后天"][j],g.WEATHERS[sky]])
	book.line(r,"　·　".join(days),21,FieldBook.INK)
	var tomorrow:=g.weather_for(g.day+1)
	book.line(r,"明天雨水会浇透露天菜地，温室还得自己浇。" if tomorrow=="rain" else "露天菜地今天浇透，明早就会长。温室里的草莓要亲手浇水。",19)
	var mark:=FieldPlanner.marked()
	book.button(r,"TodayMenu","备菜　·　"+(g.recipe_name(mark) if mark!="" else "十五道家乡菜"),_open_menu.bind(book),true,mark if mark!="" else "leaf_feast")
	if mark!="":
		var plan:=FieldPlanner.meal(mark)
		var status: String="可以去厨房了" if plan.missing.is_empty() else "还缺 "+FieldJournal.contents(plan.missing)
		book.line(r,status,19,FieldBook.GOLD)
	book.button(r,"TodayCrops","看种植历　·　搭种与收获时间",book._page_detail.bind("crops"),false,"seed_carrot")
	book.button(r,"TodaySeals","巡水印　·　"+WaterStamps.objective()+("　已盖" if WaterStamps.done() else ""),_water.bind(book),false,"fish")

static func _button(book: FieldBook,parent: Control,id: String,name: String,status: String,icon: String,lit:=false) -> void:
	var btn:=book.button(parent,"Day_"+id+"_"+name,name+"　·　"+status,book.go.bind(id),lit,icon)
	btn.add_theme_font_size_override("font_size",18)

static func _water(book: FieldBook) -> void:
	book.page="angling"
	book.selected_spot=WaterStamps.site()
	FieldFishing._open_album(book)

static func _open_menu(book: FieldBook) -> void:
	var saved:=FieldPlanner.marked()
	if saved!="":book.selected_dish=saved
	book._page_detail("menu")

static func _choose(book: FieldBook,id: String) -> void:
	book.selected_dish=id
	book.message("")

static func _pin(book: FieldBook,id: String) -> void:
	FieldPlanner.pin(id)
	book.message("已记在今日页。标记只用于提醒，不会预扣材料。" if FieldPlanner.marked()==id else "已从今日页摘下。")

static func _menu(book: FieldBook) -> void:
	var g:=GameState
	var l:=book.left
	var r:=book.right
	var id:=book.selected_dish
	var recipe:=g.recipe(id)
	var plan:=FieldPlanner.meal(id)
	var active:=FieldPlanner.marked()==id
	book.heading(l,"想吃什么","leaf_feast")
	var choices:=book.grid(l,3,6)
	for rid: String in FieldPlanner.dishes():
		var btn:=book.button(choices,"Dish_"+rid,g.recipe_name(rid),_choose.bind(book,rid),rid==id,rid)
		btn.custom_minimum_size.x=166
		btn.add_theme_font_size_override("font_size",16)
		btn.tooltip_text=str(g.recipe(rid).source)
	book.button(l,"BackToday","回到今日",book._page_detail.bind(""))
	book.heading(r,recipe.name+"  ·  %d 分钟"%plan.minutes,id)
	var steps:=PackedStringArray()
	for dish: String in plan.steps:steps.append(g.recipe_name(dish))
	book.line(r,"按顺序做　"+" → ".join(steps) if steps.size()>1 else "每份材料只算背包里可用的数量。",18)
	var ingredients:=book.scroll(r,183)
	for item: String in plan.needs:
		var ready: bool=not plan.missing.has(item)
		var source:=FieldPlanner.origin(item)
		var label:="%s  %d/%d　·　%s"%[g.item_name(item),mini(g.unreserved_count(item),int(plan.needs[item])),int(plan.needs[item]),"已备齐" if ready else source[1]]
		var route:=book.button(ingredients,"Gather_"+item,label,book.go.bind(str(source[0])),false,g.item(item).icon,not ready)
		route.add_theme_font_size_override("font_size",19)
		route.tooltip_text="材料已在包里" if ready else "标记获取地点"
	var controls:=book.row(r,7)
	book.button(controls,"WishDish","摘下便笺" if active else "记在今日",_pin.bind(book,id),not active,"book")
	book.link(controls,"回家开灶","home")
	if id in VillageFood.FIRE:book.link(controls,"上山烤","trail_fire")
	book.line(r,"食材齐了，厨房里选「%s」。"%("田园小菜" if recipe.get("field",false) else "榕湾风味") if plan.missing.is_empty() else "点缺少的食材，可以把获取地点标到地图上。",18,FieldBook.GOLD)

static func _crop(book: FieldBook,id: String) -> void:
	book.chosen_crop=id
	book.message("")

static func _plants(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	var g:=GameState
	var which:=book.chosen_crop
	book.heading(l,"种植历　·　背包与种匣","seed_carrot")
	var table:=book.grid(l,3,6)
	for id: String in g.crops_db:
		var title:=g.item_name(id)+" ×%d"%(g.unreserved_count("seed_"+id)+GardenPlan.saved(id))
		var node:=book.button(table,"Plant_"+id,title,_crop.bind(book,id),id==which,g.item(id).icon)
		node.custom_minimum_size.x=166
		node.add_theme_font_size_override("font_size",18)
	book.button(l,"SeedBack","回到今日",book._page_detail.bind(""))
	var crop:=g.crop_def(which)
	var days:=int(crop.days)
	var inside: bool=crop.get("greenhouse",false)
	book.heading(r,"%s　·　%s"%[g.item_name(which),"温室" if inside else TerraceGarden.FAMILY[which]],g.item(which).icon)
	book.line(r,"日常收成 ×%d　·　%d 天　·　种子单价 %d"%[int(crop.yield),days,int(crop.seed_price)],21,FieldBook.INK)
	book.line(r,"如果今天播种，每天浇透，预计第 %d 天能收。%s"%[g.day+days,"采后 %d 天可以再收。"%int(crop.regrow) if int(crop.regrow)>0 else "收完可以再换一茬。"],20)
	var list:=PackedStringArray()
	for pid: String in g.plots:
		var plot: Dictionary=g.plots[pid]
		if plot.crop!=which:continue
		var place: String=FieldPlanner.LAND[g.plot_region(pid)][0]
		var stage:=g.plot_state(pid)
		var left:=maxi(0,days-int(plot.days))
		list.append(place+" "+("能收" if stage=="ripe" else "还差 %d 天"%left))
	if inside:
		book.line(r,"草莓苗种在温室。下雨也要浇水，不能在荷塘菜园晒种。",19)
	else:
		var partners:=PackedStringArray()
		for key: String in g.crops_db:
			if key!="strawberry" and TerraceGarden.paired(which,key):partners.append(g.item_name(key))
		book.line(r,"荷塘菜园里适合搭种　"+"、".join(partners),19,FieldBook.GOLD)
	if list.is_empty():book.line(r,"目前没有种。",19)
	else:
		var home:=book.scroll(r,59)
		book.line(home,"　·　".join(list),18)
	var routes:=book.row(r)
	book.link(routes,"标记河边农园" if inside else "标记荷塘菜园","plots" if inside else "plot_bed4")
	book.link(routes,"找岩伯的种子铺" if inside else "找小卖部","toolshed" if inside else "store")
