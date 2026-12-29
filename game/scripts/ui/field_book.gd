class_name FieldBook
extends VBoxContainer
## One paper spread. Near a work site the right page offers actions; away
## from it the same page serves as the day's to-do list and map guide.
const TABS:=[["beds","菜园","farm"],["pipes","引水","water_leaf"],["angling","鱼讯","fish"],
	["hens","鸡舍","hen"],["pens","网箱","basket_net"],["rice","稻田","paddy_duck"],["market","菜篮","field_order"],["tasks","收成","level_badge"],["team","村队",""]]
const GOLD:=Color("a05a22")
const INK:=Color("244e40")
const DARK:=Color("315846")
var ui: GameUI
var pane: PanelContainer
var page:="beds"
var bed:=0
var subject:=0
var plan: Dictionary={}
var picking: Array=[]
var trip: PollenTrip
var detail:=""
var feedback:=""
var tab_bar: HBoxContainer
var left: VBoxContainer
var right: VBoxContainer
var footer: Label
var clock: Label
var keys: Array[Button]=[]
var selected_spot:="pond_south"
var tank:=0
var album_spot:=""
var order:=0
var fair_week:=-1
var samples: Array=[]
var listing:=0
var gift:=0
var preview_tile:=-1
var guide:=false
var skip_kit:=false
var chosen_crop:="komatsuna"
var selected_dish:="leaf_feast"
var chosen_bait:="fishing_bait"
var chosen_method:=0
var counter:="plots"

func setup(host: GameUI,box: PanelContainer,section: String,index: int) -> void:
	ui=host
	pane=box
	page=section
	chosen_bait=FieldTackle.bait()
	chosen_method=FieldTackle.method()
	selected_spot=FieldFishing.closest(self)
	bed=clampi(index,0,5)
	name="FieldBook"
	custom_minimum_size=Vector2(1132,612)
	add_theme_constant_override("separation",14)
	var top:=row(self)
	top.add_child(UITheme.icon("farm",53))
	top.add_child(UITheme.label("榕湾田园手记",34,INK))
	var ribbon:=button(top,"Today","今日 · 备菜",select_page.bind("today"),true,"calendar")
	ribbon.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	var photos:=button(top,"FieldAlbum","相册",AlbumPage.open.bind(self),false,"camera")
	photos.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	var space:=Control.new()
	space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(space)
	clock=UITheme.label("",21,UITheme.INK_SOFT)
	top.add_child(clock)
	top.add_child(ui._close_button("合上手记  G / Esc"))
	tab_bar=row(self)
	var spread:=row(self,18)
	spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left=_page(spread,548,Color("edf0d8"))
	right=_page(spread,566,Color("fff9e9"))
	footer=UITheme.label("",21,GOLD)
	footer.custom_minimum_size=Vector2(1100,31)
	footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(footer)
	refresh()

func _page(parent: Control,w: int,shade: Color) -> VBoxContainer:
	var card:=PanelContainer.new()
	card.custom_minimum_size=Vector2(w,438)
	card.add_theme_stylebox_override("panel",UITheme.box(shade,Color("d6c597"),1,16,18,false))
	parent.add_child(card)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",11)
	card.add_child(col)
	return col

func row(parent: Control,gap:=10) -> HBoxContainer:
	var line:=HBoxContainer.new()
	line.add_theme_constant_override("separation",gap)
	parent.add_child(line)
	return line

func grid(parent: Control,columns: int,gap:=10) -> GridContainer:
	var tiles:=GridContainer.new()
	tiles.columns=columns
	tiles.add_theme_constant_override("v_separation",gap)
	tiles.add_theme_constant_override("h_separation",gap)
	parent.add_child(tiles)
	return tiles

func scroll(parent: Control,height:=264) -> VBoxContainer:
	var area:=ScrollContainer.new()
	area.custom_minimum_size.y=height
	area.size_flags_vertical=Control.SIZE_EXPAND_FILL
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	area.follow_focus=true
	parent.add_child(area)
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",8)
	area.add_child(box)
	return box

func button(parent: Control,id: String,text: String,call: Callable,primary:=false,icon: String="",enabled:=true) -> Button:
	var b:=UIKitComponents.button(text,call,"primary" if primary else "secondary",true)
	b.name=id
	b.disabled=not enabled
	b.custom_minimum_size.y=48
	b.add_theme_font_size_override("font_size",21)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if icon!="":
		for kind in ["normal","hover","pressed","disabled"]:
			var trim:=b.get_theme_stylebox(kind)
			trim.content_margin_left=16
			trim.content_margin_right=16
		b.icon=UITheme.icon_texture(icon)
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",31)
	parent.add_child(b)
	return b

func line(parent: Control,text: String,sz:=21,tint:=UITheme.INK_SOFT) -> Label:
	var note:=UITheme.label(text,sz,tint)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(note)
	return note

func heading(parent: Control,text: String,icon: String="") -> void:
	var h:=row(parent)
	if icon!="":h.add_child(UITheme.icon(icon,43))
	h.add_child(UITheme.label(text,26,INK))

func select_page(id: String) -> void:
	page=id
	detail=""
	feedback=""
	refresh()

func message(text: String) -> void:
	feedback=text
	refresh()

func go(id: String) -> void:
	for region in ["town","mountain","farm"]:
		for place: Dictionary in MapPlaces.places(region):
			if place.id==id:
				ui.map_destination=place.duplicate(true)
				ui.close_modal()
				GameState.toast.emit("标好了「%s」，沿小地图的金圈走。"%place.name)
				return

func location() -> Vector3:
	if ui.world_main.in_room or ui.world_main.world.region!="town":return Vector3(900,0,0)
	return ui.world_main.player.global_position

func link(parent: Control,text: String,id: String) -> void:
	button(parent,"Route_"+id,text,go.bind(id),true,"compass")

func _input(event: InputEvent) -> void:
	if page!="rice" or detail!="duck" or ui.modal!="fields" or not is_visible_in_tree() or is_queued_for_deletion():return
	if not event is InputEventKey or not event.pressed or event.echo:return
	var dir: int=[KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_W,KEY_D,KEY_S,KEY_A].find(event.keycode)
	if dir<0:return
	get_viewport().set_input_as_handled()
	FieldPaddy.walk(dir%4,self)

func _unhandled_input(event: InputEvent) -> void:
	if ui.modal!="fields" or not is_visible_in_tree() or is_queued_for_deletion():return
	if not event is InputEventKey or not event.pressed or event.echo:return
	var k: int=event.keycode
	if k>=KEY_1 and k<=KEY_6 and k-KEY_1<keys.size():
		get_viewport().set_input_as_handled()
		var target:=keys[k-KEY_1]
		if is_instance_valid(target) and not target.disabled:target.pressed.emit()
	elif k in [KEY_Q,KEY_E]:
		var ix:=0
		if page=="today":ix=-1 if k==KEY_E else 0
		for i in TABS.size():
			if TABS[i][0]==page:ix=i
		get_viewport().set_input_as_handled()
		select_page(TABS[posmod(ix+(1 if k==KEY_E else -1),TABS.size())][0])

func refresh() -> void:
	for base: Control in [tab_bar,left,right]:
		for node in base.get_children():
			base.remove_child(node)
			node.queue_free()
	keys.clear()
	for tab: Array in TABS:
		button(tab_bar,"Tab_"+str(tab[0]),tab[1],select_page.bind(tab[0]),tab[0]==page,tab[2])
	clock.text="第 %d 天    %s    %s    背包 %d / %d"%[GameState.day,GameState.clock_text(),GameState.weather_name(),GameState.slots_used(),GameState.bag_cap]
	footer.text=feedback if feedback!="" else "Q / E 翻页　 · 　G 或 Esc 收起手记　 · 　走到地点旁，就能动手照料。"
	match page:
		"beds":_garden()
		"pipes":_pipes()
		"angling":FieldFishing.draw(self)
		"pens":FieldHusbandry.nets(self)
		"hens":FieldHusbandry.hens(self)
		"today":FieldToday.draw(self)
		"album":AlbumPage.draw(self)
		"rice":FieldPaddy.draw(self)
		"market":FieldMarket.draw(self)
		"tasks":_tasks()
		"team":VillageOffice.draw(self)
	ui._center.call_deferred(pane)

func _choose_bed(i: int) -> void:
	bed=i
	detail=""
	feedback=""
	refresh()

func _garden() -> void:
	var g:=GameState
	var near:=TerraceGarden.near(location())
	if detail in ["pickup","trays","tin"]:
		FieldStore.draw(self,near)
		return
	if detail=="layout":
		FieldGarden.draw_plan(self,near)
		return
	if detail=="pollen":
		FieldGarden.draw_trip(self,near)
		return
	FieldGarden.tools(self,near)
	var tiles:=grid(left,3,9)
	for i in 6:
		var id: String=TerraceGarden.BEDS[i]
		var plot: Dictionary=g.plots[id]
		var crop: String=plot.crop
		var info: String="待播种" if crop=="" else g.item_name(crop)
		var days:=int(g.crop_def(crop).get("days",0))-int(plot.days)
		var status: String="空畦" if crop=="" else ("能采啦" if days<=0 else ("已浇" if plot.water else "待浇")+" · %d 天"%days)
		if not plot.open:
			info="未开垦"
			status="村队领地"
		var tile:=button(tiles,"Bed%d"%i,"",_choose_bed.bind(i),i==bed)
		_bed_card(tile,i,crop,info,status,days,plot.water)
		keys.append(tile)
	line(left,"同日浇透相邻的两畦，叶菜配根菜、花配果菜、豆配谷物，各多收一份。换类轮作还可多收一份。")
	var tools:=row(left)
	button(tools,"Irrigate","接竹渠",select_page.bind("pipes"),false,"water_leaf")
	button(tools,"SaveSeeds","晒种留种",_page_detail.bind("save"),false,"level_badge")
	if near:
		button(tools,"MixAtGarden","拌青料",_page_detail.bind("mix"),false,"feed_mix")
		if detail=="mix":
			FieldHusbandry.mix(self)
			return
	var pid: String=TerraceGarden.BEDS[bed]
	var plot: Dictionary=g.plots[pid]
	var crop: String=plot.crop
	var history:=TerraceGarden.get_info(pid)
	if detail=="save":
		_save_seeds(near)
		return
	if not plot.open:
		heading(right,"第 %d 畦　·　尚未领地"%(bed+1),"farm")
		line(right,TerraceGarden.UNLOCK)
		button(right,"FirstBed","去第 1 畦",_choose_bed.bind(0),true,"seed_komatsuna")
		link(right,"标记村队办事处","team_desk")
		return
	if not near:
		heading(right,"出发去菜园","compass")
		line(right,"从主街往北，过稻场往荷塘拐。先种第 1、2 畦，其余四畦见村队工单「一篮新菜」。")
		if crop!="":_report(pid)
		else:line(right,"先到菜地前领取种子盒。旁边有水桶，不用等借到洒水壶。")
		link(right,"标记荷塘菜园","plot_bed4")
		return
	if FieldJournal.progress("starter")==0 and crop=="" and not skip_kit:
		heading(right,"开园种子盒","seed_carrot")
		line(right,"两包青菜、两包胡萝卜，再加萝卜和向日葵各一包。先用两包，其余留着扩种。")
		line(right,"先把青菜和胡萝卜种在一起。播完点「接竹渠」，或从塘边提水浇一畦。")
		button(right,"Starter","领六包种子",_start,true,"backpack")
		button(right,"NoKit","我有种子",_keep_seeds)
		return
	if crop=="":
		heading(right,"第 %d 畦　·　选种子"%(bed+1),"seed_komatsuna")
		var previous:=str(history.get("previous",""))
		line(right,"上一茬种了%s，换不同类的菜会多收一份。"%g.item_name(previous) if previous!="" else "先挑一包种子。天数按每天都有水算。")
		var list:=scroll(right,252)
		var seeds:=g.seeds_owned(pid)
		for item: String in seeds:
			var cid: String=g.item(item).seed
			var grow:=int(g.crop_def(cid).days)
			var text:="%s ×%d   ·  %s   ·   %d 天"%[g.item_name(cid),g.unreserved_count(item),TerraceGarden.FAMILY.get(cid,""),grow]
			if TerraceGarden.can_rotate(pid,cid):text+="   轮作 +1"
			var pick:=button(list,"Sow_"+cid,text,_work.bind("sow",item),false,g.item(cid).icon)
			pick.disabled=g.unreserved_count(item)<1
			pick.tooltip_text="适合种在%s旁边，播种花 3 分钟。"%TerraceGarden.partner_label(cid)
		if seeds.is_empty():
			if not g.flags.get("seed_tin",{}).is_empty():
				button(list,"FromTin","从种匣排种",FieldGarden.open_plan.bind(self),true,"seed_carrot")
			else:line(list,"背包里没有适合露天种的种子了。可以把刚收的蔬菜留种，或者去小卖部补货。")
		var refill:=row(right)
		if FieldJournal.progress("starter")==0:button(refill,"Starter","领种子盒",_start,false,"backpack")
		link(refill,"找小卖部补种子","store")
	else:
		heading(right,"第 %d 畦　·　%s"%[bed+1,g.item_name(crop)],g.item(crop).icon)
		_report(pid)
		if g.plot_state(pid)=="ripe":
			button(right,"Pick","收获这畦  ·  3 分钟",_work.bind("pick"),true,"backpack")
			button(right,"ReadyBatch","批量收菜或收后换茬",FieldStore.begin.bind(self,"pickup"),false,"crop_komatsuna")
			line(right,"普通收获保留再生根。想改种别的菜，在换茬时选择起根，种匣会多一包种子。",19)
		else:
			button(right,"Water","今天浇透了" if plot.water else "提水浇菜  ·  3 分钟",_work.bind("water"),not plot.water,"water_leaf",not plot.water)
			button(right,"Fertilise","已施肥" if plot.fert else "用堆肥加快生长  ·  还有 %d 袋"%g.unreserved_count("fertilizer"),_work.bind("fert"),false,"fertilizer",not plot.fert)
			var tube:=int(history.get("stored",0))>g.day
			button(right,"StoreWater","竹筒已蓄水" if tube else "竹筒蓄水  ·  明天自动浇",_work.bind("tube"),false,"bamboo_tube",not tube and plot.water)

func _bed_card(tile: Button,i: int,crop: String,info: String,status: String,days: int,watered: bool) -> void:
	tile.custom_minimum_size=Vector2(163,108)
	tile.tooltip_text="第 %d 畦　%s　%s"%[i+1,info,status]
	tile.accessibility_name=tile.tooltip_text
	var top:=HBoxContainer.new()
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top.alignment=BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation",5)
	tile.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.offset_top=8
	top.offset_bottom=-47
	top.add_child(UITheme.icon(GameState.item(crop).icon if crop!="" else "farm",37))
	var title:=UITheme.label("%d %s"%[i+1,info],19,INK)
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top.add_child(title)
	var colour:=UITheme.INK_SOFT
	if crop!="":
		if days<=0:
			status="可收获"
			colour=Color("814711")
		elif watered:colour=Color("1b596b")
		else:
			status="缺水 · %d 天"%days
			colour=Color("8a3e1e")
	var pollen:=str(TerraceGarden.get_info(TerraceGarden.BEDS[i]).get("pollen",""))
	if pollen!="":
		status=("增产" if pollen=="gold" else "留种")+" · "+("熟" if days<=0 else ("润" if watered else "干")+"%d天"%days)
	var text:=UITheme.label(status,18,colour)
	text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.offset_top=57
	text.offset_bottom=-13
	if crop!="":
		var bar:=UIKitComponents.progress(96,6,colour)
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.min_value=0
		bar.value=maxf(6.,100.*(1.-float(days)/int(GameState.crop_def(crop).days)))
		tile.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		bar.offset_left=-50
		bar.offset_right=50
		bar.offset_top=-21
		bar.offset_bottom=-14

func _keep_seeds() -> void:
	skip_kit=true
	message("可以直接用自己的种子。想领种子盒，选一块空畦。")

func _start() -> void:
	message(TerraceGarden.seed_box())

func _page_detail(id: String) -> void:
	detail=id
	feedback=""
	refresh()

func _report(pid: String) -> void:
	var p: Dictionary=GameState.plots[pid]
	var c:=GameState.crop_def(p.crop)
	var row_data:=TerraceGarden.get_info(pid)
	var bar:=UIKitComponents.progress(440,15)
	bar.value=100.*int(p.days)/int(c.days)
	right.add_child(bar)
	var remaining:=maxi(0,int(c.days)-int(p.days))
	line(right,"生长 %d / %d 天　·　%s　·　预计 %d 份"%[p.days,c.days,"成熟" if remaining==0 else ("已浇水" if p.water else "缺水"),int(c.yield)+int(p.fert)+TerraceGarden.bonus(pid)],23,DARK)
	var attrs:=PackedStringArray()
	if row_data.get("rotated",false):attrs.append("轮作 +1")
	if row_data.get("border",false):attrs.append("相邻搭种 +1")
	if row_data.get("pollen")=="gold":attrs.append("访花 +1")
	if row_data.get("pollen")=="blue":attrs.append("收后留种 1 包")
	if p.fert:attrs.append("堆肥 +1")
	if int(c.regrow)>0:attrs.append("采后 %d 天再熟"%c.regrow)
	if attrs.is_empty():attrs.append("适合与%s相邻，浇透两畦后过夜。"%TerraceGarden.partner_label(p.crop))
	line(right,"　·　".join(attrs),20,GOLD)

func _save_seeds(near: bool) -> void:
	heading(right,"晒种架","level_badge")
	line(right,"每天可挑出一份亲手种过的作物，花 8 分钟晒两包种子。节日和委托预留的先留在包里。")
	if not near:
		link(right,"去荷塘菜园","plot_bed4")
		return
	var options:=scroll(right,235)
	for crop: String in TerraceGarden.FAMILY:
		if crop=="strawberry" or int(GameState.zukan.crops.get(crop,0))<=0:continue
		var amount:=GameState.unreserved_count(crop)
		button(options,"Seed_"+crop,"%s ×%d  →  种子 ×2"%[GameState.item_name(crop),amount],_dry.bind(crop),false,GameState.item(crop).icon,amount>0 and not GameState.daily.get("saved_seed",false))
	if options.get_child_count()==0:line(options,"先种一茬，收获时记得留一份。")
	button(right,"BackBeds","回菜地",_page_detail.bind(""))

func _dry(crop: String) -> void:
	message(TerraceGarden.save_seed(crop))

func _work(action: String, arg: String="") -> void:
	if not TerraceGarden.near(location()):return
	var id: String=TerraceGarden.BEDS[bed]
	plot_job([id],action,TerraceGarden.work.bind(id,action,arg))

# A batch uses one close-up at the nearest affected bed. Ordering and time
# belong to the selected transaction, including when a player skips the view.
func plot_job(ids: Array,action: String,commit: Callable) -> void:
	if not is_visible_in_tree() or ui.modal!="fields":return
	var plot: PlotView
	var distance:=INF
	if not ui.instant and action in FieldAction.EQUIPMENT:
		for candidate: PlotView in ui.world_main.world.harvest.beds:
			if candidate.pid not in ids:continue
			var metres:=candidate.global_position.distance_squared_to(location())
			if metres<distance:
				distance=metres
				plot=candidate
	var before: Dictionary={}
	if plot:
		before=GameState.plots[plot.pid].duplicate(true)
		plot.awaiting_contact=true
	message(commit.call())
	if plot:
		if before!=GameState.plots[plot.pid] and is_visible_in_tree() and ui.modal=="fields":
			FieldAction.play(self,action,TerraceGarden.BEDS.find(plot.pid))
		else:
			plot.awaiting_contact=false
			plot.refresh()

func _pipes() -> void:
	heading(left,"塘水从左上角流入","fish")
	var tiles:=grid(left,3,6)
	var pipes:=TerraceGarden.channels()
	var wet:=TerraceGarden.connected(pipes)
	var done: bool=GameState.daily.get("opened_pond",false)
	for i in 6:
		var tile:=FieldChannel.new()
		tiles.add_child(tile)
		tile.name="Pipe%d"%i
		tile.custom_minimum_size=Vector2(162,118)
		tile.setup(pipes[i],i in wet,i==0,GameState.plots[TerraceGarden.BEDS[i]].crop!="")
		tile.disabled=done
		if done:tile.tooltip_text="今天已放水，明早换新渠。"
		tile.pressed.connect(_turn.bind(i))
		keys.append(tile)
	line(left,"今天已经放水。竹渠的位置留到明天清晨再换。" if done else "点击竹管或按 1 至 6 转动，青色表示已通水。每一格对应菜地里相同位置的一畦。")
	heading(right,"已接通 %d / 6 畦"%wet.size(),"farm")
	var thirsty:=PackedStringArray()
	for i in 6:
		var p: Dictionary=GameState.plots[TerraceGarden.BEDS[i]]
		if p.crop!="" and not p.water and GameState.plot_state(TerraceGarden.BEDS[i])!="ripe":thirsty.append(str(i+1))
	line(right,"待浇水的菜畦　"+"、".join(thirsty) if not thirsty.is_empty() else "现在没有需要补水的菜畦。",22,INK)
	line(right,"每天开闸一次，花 5 分钟。只浇通水的菜畦。少接一两格也可以，剩下的用桶浇。")
	if TerraceGarden.near(location()):
		button(right,"Flood","今天已开闸" if done else "开闸放水",_flood,true,"farm",not done and not thirsty.is_empty() and not wet.is_empty())
	else:link(right,"去菜园开闸","plot_bed4")
	button(right,"Beds","回到菜地",select_page.bind("beds"))

func _turn(i: int) -> void:
	TerraceGarden.rotate(i)
	message("")

func _flood() -> void:
	if TerraceGarden.near(location()):message(TerraceGarden.irrigate())

func _tasks() -> void:
	var advanced:=detail=="advanced"
	var block:=10 if advanced else 0
	var tabs:=row(left,8)
	var due:=[0,0]
	for i in FieldJournal.MILESTONES.size():
		var entry: Array=FieldJournal.MILESTONES[i]
		if FieldJournal.progress(entry[0])>=int(entry[3]) and FieldJournal.progress("paid_"+entry[0])==0:due[i/10]+=1
	for i in 2:
		var label: String=["田园入门","进阶手艺"][i]
		if due[i]>0:label+="　待领 %d"%due[i]
		button(tabs,"BadgePage%d"%i,label,_page_detail.bind("advanced" if i else ""),advanced==(i==1))
	button(right,"AtFair","三鲜摊　·　"+str(FieldFair.theme()[0])+("　已出摊" if FieldFair.done() else "　去挑三样物产"),FairPage.open.bind(self),false,"field_order")
	var rows:=[scroll(left,325),scroll(right,325)]
	for i in range(block,block+10):
		var spec: Array=FieldJournal.MILESTONES[i]
		var list: Control=rows[(i-block)/5]
		var count:=mini(int(spec[3]),FieldJournal.progress(spec[0]))
		var paid:=FieldJournal.progress("paid_"+spec[0])>0
		var available: bool=count>=int(spec[3]) and not paid
		var text: String="%s    %d / %d  ·  %s"%[spec[1],count,spec[3],"已领取" if paid else ("领取 "+FieldJournal.contents(spec[4]) if available else FieldJournal.contents(spec[4]))]
		var b:=button(list,"Claim_"+str(spec[0]),text,_gift.bind(spec[0]),available,"level_badge",available)
		b.add_theme_font_size_override("font_size",18 if text.length()>24 else 19)
		line(list,spec[2],18)

func _gift(key: String) -> void:
	message(FieldJournal.claim(key))
