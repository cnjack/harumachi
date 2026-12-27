class_name FieldFishing
extends RefCounted

static func closest(book: FieldBook) -> String:
	var farm: bool=book.ui.world_main.world.region=="farm"
	var spots:=LakesideLayout.SPOTS if farm else VillageFood.all_spots()
	var p: Vector3=book.ui.world_main.player.global_position
	if farm:p-=FarmBuilder.ORIGIN
	var nearest: String=spots.keys()[0]
	for id: String in spots:
		var at:=Vector2(p.x,p.z)
		if at.distance_to(spots[id].stand)<at.distance_to(spots[nearest].stand):nearest=id
	return nearest

static func draw(book: FieldBook) -> void:
	if book.detail=="derby":
		_derby(book)
		return
	if book.detail=="seals":
		_album(book)
		return
	var g:=GameState
	var l:=book.left
	var r:=book.right
	var id:=book.selected_spot
	var spec:=LakesideLayout.spot(id)
	book.heading(l,"今天去哪里钓","fish")
	var places:=book.grid(l,2)
	for site: String in FieldTackle.spot_ids():
		var here:=LakesideLayout.spot(site)
		var b:=book.button(places,"Spot_"+site,here.name,_select.bind(book,site),site==id,"fish" if FieldJournal.progress("spot_"+site)>0 else "")
		b.custom_minimum_size.x=242
		b.tooltip_text=g.spot_fish_hint(site)
	book.button(places,"MakeBaits","制鱼饵",book._page_detail.bind("bait"),book.detail=="bait","bait_green")
	book.line(l,"E 借竿，1 至 3 换饵，C 换钓法，R 瞄准，F 放流。",19)
	book.button(l,"Scorecard","三竿赛  V　·　%s %d / 3 竿　·　%d 分"%[spec.name,FishDerby.entries(id).size(),FishDerby.total(id)],book._page_detail.bind("derby"),false,"fish_ayu")
	book.button(l,"WaterStamps","巡水印 %d / 7　·　%s%s"%[WaterStamps.count(),WaterStamps.objective(),"　已盖章" if WaterStamps.done() else ""],_open_album.bind(book),WaterStamps.done(),"water_leaf")
	if book.detail=="bait":
		_mix(book)
		return
	book.heading(r,spec.name+"　·　"+g.clock_text(),"fish")
	var gear:=book.row(r)
	for i in 3:
		var k: String=FieldTackle.BAITS[i]
		var b:=book.button(gear,"Rig_"+k,"%s ×%d"%[g.item_name(k),g.unreserved_count(k)],_bait.bind(book,k),book.chosen_bait==k)
		b.tooltip_text=g.item(k).desc
	var styles:=book.row(r)
	for i in 3:
		var b:=book.button(styles,"Style%d"%i,"%s %d 分"%[FieldTackle.METHODS[i],FieldTackle.COST[i]],_method.bind(book,i),book.chosen_method==i)
		b.tooltip_text=FieldTackle.TIPS[i]
	book.line(r,FieldTackle.forecast(id,book.chosen_bait,book.chosen_method),21,FieldBook.GOLD)
	var list:=book.scroll(r,120)
	for fish: String in spec.species:
		var best:=float(g.fishing.best_cm.get(fish,0.))
		var text:="%s　%s　%s"%[g.item_name(fish),FieldTackle.time_window(fish),"纪录 %.1f 厘米"%best if best>0. else "未钓到"]
		var info:=book.row(list,8)
		info.add_child(UITheme.icon(fish,32))
		book.line(info,text,19,FieldBook.INK)
	var options:=book.row(r)
	book.button(options,"Equip","设为常用",_equip.bind(book),false,"fish")
	book.link(options,"标记钓点",id)

static func _score(book: FieldBook,id: String) -> void:
	book.selected_spot=id
	book.message("")

static func _derby(book: FieldBook) -> void:
	var id:=book.selected_spot
	var l:=book.left
	var r:=book.right
	var cards:=FishDerby.entries(id)
	var record: Dictionary=GameState.flags.get("best_derby",{}).get(id,{})
	var n:=FishDerby.total(id)
	book.heading(l,"三竿赛　·　获牌钓点 %d / 7"%FishDerby.honours(),"fish")
	var grid:=book.grid(l,2,8)
	for site: String in WaterStamps.TOUR:
		var title: String=LakesideLayout.spot(site).name
		var high:=FishDerby.best(site)
		var score:=str(high)+" 分" if high>0 else "—"
		var b:=book.button(grid,"Rank_"+site,"%s　%s"%[title,score],_score.bind(book,site),site==id,"level_badge" if high>=FishDerby.PRIZE else "")
		b.custom_minimum_size.x=238
		b.add_theme_font_size_override("font_size",19)
		b.tooltip_text="个人最高分　·　今天抛了 %d / 3 竿"%FishDerby.entries(site).size()
	book.button(grid,"News","回到鱼讯",_select.bind(book,id))
	book.line(l,"到钓点按 E 借竿，再按 V。金圈是鱼群将游到的位置，点进圈里就能钓那种鱼。每处每天三竿，抛出后跑鱼或离开记 0 分。",19)
	book.heading(r,"%s　·　今天 %d 分"%[LakesideLayout.spot(id).name,n],"fish_ayu")
	var showing: bool=not cards.is_empty() or record.is_empty()
	if not showing:cards=record.get("card",[])
	var best:="还没比过" if record.is_empty() else "第 %d 天　%d 分　%s"%[record.day,record.score,FishDerby.grade(record.score)]
	book.line(r,("最高纪录　" if showing else "回看纪录　")+best,20,FieldBook.GOLD)
	for i in 3:
		var row:=book.row(r)
		var shot: Dictionary=cards[i] if i<cards.size() else {}
		var fish:=str(shot.get("fish",""))
		var summary:="等你抛竿" if shot.is_empty() else "跑鱼　·　0 分"
		if fish!="":
			summary="%s %.1f cm　落点 %d%%　跟线 %d%%　%d 分"%[GameState.item_name(fish),shot.cm,shot.aim,shot.control,shot.points]
		row.add_child(UITheme.icon(fish if fish!="" else "fish",32))
		book.line(row,"%d　%s"%[i+1,summary],18,FieldBook.INK)
	book.line(r,"每竿落点 40、跟线 40、相对个头 20。铜牌 150 分，银牌 205 分，金牌 250 分。当天首次获牌送一张饵券。",19)
	var bottom:=book.row(r)
	book.link(bottom,"前往"+str(LakesideLayout.spot(id).name),id)
	book.button(bottom,"ToCoupons","兑饵券  ×%d"%WaterStamps.coupons(),_open_album.bind(book))

static func _select(book: FieldBook,id: String) -> void:
	book.selected_spot=id
	book._page_detail("")

static func _method(book: FieldBook,method: int) -> void:
	book.chosen_method=method
	book.message(FieldTackle.TIPS[method])

static func _bait(book: FieldBook,id: String) -> void:
	book.chosen_bait=id
	book.message(GameState.item(id).desc)

static func _equip(book: FieldBook) -> void:
	if GameState.unreserved_count(book.chosen_bait)<1 and book.chosen_bait!="fishing_bait":
		book.message("还没备好这种饵，先点左边的「制鱼饵」。")
		return
	GameState.flags.preferred_bait=book.chosen_bait
	GameState.flags.preferred_method=book.chosen_method
	book.message("已设为常用。下次打开钓点会带上%s和%s。饵用完了会优先选有余量的饵。"%[GameState.item_name(book.chosen_bait),FieldTackle.METHODS[book.chosen_method]])

static func _mix(book: FieldBook) -> void:
	var r:=book.right
	var g:=GameState
	book.heading(r,"手揉鱼饵　·　可用米 %d"%g.unreserved_count("rice"),"bait_green")
	book.line(r,"用米 ×1 配一种材料，揉 6 分钟。菜籽饵便于跟住鱼影，鲜虾饵更容易钓到大个头。",20)
	var list:=book.scroll(r,191)
	for food: String in ["pond_shrimp"]+FieldTackle.VEGETABLES:
		var n:=g.unreserved_count(food)
		var title:="鲜虾饵 ×4" if food=="pond_shrimp" else "菜籽饵 ×5"
		book.button(list,"Bait_"+food,"%s（余 %d）＋ 米  →  %s"%[g.item_name(food),n,title],_craft.bind(book,food),false,g.item(food).icon,n>0 and g.unreserved_count("rice")>0)
	var links:=book.row(r)
	book.link(links,"寨北舂米","harvest_rice")
	book.link(links,"东岸钓虾","pond_east")
	book.button(links,"BackForecast","回鱼讯",book._page_detail.bind(""))

static func _craft(book: FieldBook,id: String) -> void:
	book.message(FieldTackle.make(id))

static func _open_album(book: FieldBook) -> void:
	book.album_spot=WaterStamps.site()
	book._page_detail("seals")

static func _look(book: FieldBook,spot: String) -> void:
	book.album_spot=spot
	book.message("")

static func _redeem(book: FieldBook,id: String) -> void:
	book.message(WaterStamps.redeem(id))

static func _album(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	var current:=WaterStamps.site()
	var spot:=book.album_spot
	var entry:=WaterStamps.record_at(spot)
	book.heading(l,"巡水印　·　七处水岸  %d / 7"%WaterStamps.count(),"fish")
	var grid:=book.grid(l,4,7)
	for i in WaterStamps.TOUR.size():
		var seal:=FieldSeal.new()
		grid.add_child(seal)
		seal.start(i,spot)
		seal.pressed.connect(_look.bind(book,WaterStamps.TOUR[i]))
	book.line(l,"去过 %d 处　·　放流 %d 尾　·　%s"%[FieldJournal.progress("spots"),FieldJournal.progress("release"),"已得竹抄网，每竿能救一次断线。" if WaterStamps.count()==7 else "集齐七印可得竹抄网。"],20,FieldBook.INK)
	book.heading(r,"今天　·　"+WaterStamps.objective(),"water_leaf")
	book.line(r,"今天盖过章了。明天换一处水岸，旧图章和饵券都会留下。" if WaterStamps.done() else "按指定钓法钓上一尾，瞄准进绿圈或跟线达 65% 即可。每天盖一枚印，得一张饵券。",20,FieldBook.GOLD)
	var countdown:=posmod(WaterStamps.TOUR.find(spot)-WaterStamps.index(),7)
	var label:=str(LakesideLayout.spot(spot).name)+("　·　今天轮到" if spot==current else "　·　还有 %d 天"%countdown)
	book.line(r,label,22,FieldBook.INK)
	if entry.is_empty():
		book.line(r,"还没有盖过这枚印。按 C 换钓法，按 R 瞄准。错过这一站，七天后会再来。",19)
	else:
		book.line(r,"第 %d 天　%s %.1f 厘米　·　盖章 %d 次\n%s　%s　跟线 %d%%"%[int(entry.day),GameState.item_name(entry.fish),float(entry.cm),int(entry.times),GameState.item_name(entry.bait),FieldTackle.METHODS[int(entry.method)],int(entry.score)],19)
	book.line(r,"饵券 %d 张　·　每张能换一份"%WaterStamps.coupons(),21,FieldBook.GOLD)
	var choices:=book.row(r,5)
	for id: String in WaterStamps.COUPONS:
		var gift:=book.button(choices,"Exchange_"+id,"%s ×%d"%[GameState.item_name(id),WaterStamps.COUPONS[id]],_redeem.bind(book,id),false,id,WaterStamps.coupons()>0)
		gift.add_theme_font_size_override("font_size",18)
	var options:=book.row(r)
	book.link(options,"标记"+str(LakesideLayout.spot(spot).name),spot)
	book.button(options,"ReturnForecast","看这里的鱼讯",_select.bind(book,spot))
