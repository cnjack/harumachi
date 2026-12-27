class_name FieldStore
extends RefCounted
## Ripe beds are an explicit selection. Uprooting needs a separate action
## whose caption explains that the original regrowing crop will be lifted.

static func begin(book: FieldBook,page: String) -> void:
	book.picking=GardenStore.ripe()
	book._page_detail(page)

static func _select(book: FieldBook,i: int) -> void:
	book.bed=i
	var id: String=TerraceGarden.BEDS[i]
	if book.detail=="pickup":
		if GameState.plot_state(id)!="ripe":return
		if id in book.picking:book.picking.erase(id)
		else:book.picking.append(id)
	book.message("")

static func _move(book: FieldBook,i: int) -> void:
	book.message(GardenStore.move(book.location(),TerraceGarden.BEDS[book.bed],i))

static func _collect(book: FieldBook,lift: bool) -> void:
	book.plot_job(book.picking,"pick",func() -> String:
		var result:=GardenStore.collect(book.location(),book.picking,lift)
		book.picking=GardenStore.ripe()
		return result)

static func _take(book: FieldBook,crop: String) -> void:
	book.message(GardenStore.withdraw(crop))

static func draw(book: FieldBook,near: bool) -> void:
	var l:=book.left
	var taking:=book.detail=="pickup"
	var top:=book.row(l,8)
	book.button(top,"ToTrays","移栽",begin.bind(book,"trays"),book.detail=="trays","farm")
	book.button(top,"ToPickup","收菜",begin.bind(book,"pickup"),taking,"backpack")
	book.button(top,"ToTin","种匣",begin.bind(book,"tin"),book.detail=="tin","seed_carrot")
	var grid:=book.grid(l,3,8)
	for i in 6:
		var id: String=TerraceGarden.BEDS[i]
		var p: Dictionary=GameState.plots[id]
		var ready:=GameState.plot_state(id)=="ripe"
		var crop:=str(p.crop)
		var label:="空畦"
		if crop!="":
			var days:=int(GameState.crop_def(crop).days)-int(p.days)
			label="收获" if ready else ("再生" if p.regrown else "还差")+" %d 天"%days
			if ready and taking:label="选中" if id in book.picking else "待选"
		var title:="%d  %s\n%s"%[i+1,GameState.item_name(crop) if crop!="" else "—",label]
		var on: bool=(id in book.picking) if taking else book.bed==i
		var icon:=str(GameState.item(crop).icon) if crop!="" else ""
		var tile:=book.button(grid,"ManageBed%d"%i,title,_select.bind(book,i),on,icon,not taking or ready)
		tile.custom_minimum_size=Vector2(160,75)
		tile.add_theme_font_size_override("font_size",18)
		tile.add_theme_constant_override("icon_max_width",25)
		book.keys.append(tile)
	book.line(l,"默认选中所有成熟的菜，按 1 至 6 增减。普通收菜保留根，换茬会把选中的再生作物起出，各留一包种子。" if taking else "先选一畦，再选苗盘。两头都有菜时会互换。菜畦里的前茬记录和蓄水竹筒留在原地。",19)
	var actions:=book.row(l)
	book.button(actions,"BackSoil","回菜园",book.select_page.bind("beds"))
	book.button(actions,"DrawAgain","排种图",FieldGarden.open_plan.bind(book),false,"farm")
	if book.detail=="tin":_tin(book)
	elif not near:
		book.heading(book.right,"到菜园去","compass")
		book.line(book.right,"可以远看菜畦和取出种子。移栽和收菜要先到荷塘边。")
		book.link(book.right,"标记荷塘菜园","plot_bed4")
	elif taking:_harvest(book)
	else:_trays(book)

static func _trays(book: FieldBook) -> void:
	var r:=book.right
	var id: String=TerraceGarden.BEDS[book.bed]
	var bed:=str(GameState.plots[id].crop)
	var ripe:=GameState.plot_state(id)=="ripe"
	book.heading(r,"第 %d 畦　·　%s"%[book.bed+1,GameState.item_name(bed) if bed!="" else "空畦"],"seed_carrot")
	book.line(r,"移栽花 4 分钟。苗盘里的菜暂停生长，花粉、堆肥和长势保留。隔夜移回地里要重新浇水。",20)
	for i in 2:
		var plant:=GardenStore.tray(i)
		var name:="空盘"
		if not plant.is_empty():
			name="%s　还差 %d 天"%[GameState.item_name(plant.crop),int(GameState.crop_def(plant.crop).days)-int(plant.days)]
		var verb:="放进苗盘" if plant.is_empty() else ("种到田里" if bed=="" else "互换")
		var reason:=GardenStore.can_move(book.location(),id,i)
		var tile:=book.button(r,"Tray%d"%i,"%d  %s　·　%s"%[i+1,name,verb],_move.bind(book,i),false,"farm" if plant.is_empty() else GameState.item(plant.crop).icon,reason=="")
		tile.tooltip_text=reason if reason!="" else "移栽不会再次获得播种经验。"
	if ripe:
		book.button(r,"RipeNotice","这畦已熟，去收菜",begin.bind(book,"pickup"),true,"backpack")
	else:book.line(r,"暂存的苗不占背包格。调换位置后，新邻居一起浇水过夜也能搭种。",19,FieldBook.GOLD)

static func _harvest(book: FieldBook) -> void:
	var r:=book.right
	var ids:=book.picking
	var preview:=GardenStore.forecast(ids)
	var why:=GardenStore.check(book.location(),ids)
	book.heading(r,"收 %d 畦　·　%d 分钟"%[ids.size(),ids.size()*3],"backpack")
	if not preview.items.is_empty():
		book.line(r,"预计 "+FieldJournal.contents(preview.items),20,FieldBook.INK)
		book.line(r,"蓝花留种 %d 包，能再生的作物有 %d 畦。"%[preview.tin,preview.regrow],19)
	if why!="":book.line(r,why,20,FieldBook.GOLD)
	book.button(r,"GatherRipe","收好所选，保留再生根" if preview.regrow>0 else "收好选中的菜",_collect.bind(book,false),true,"backpack",why=="")
	if preview.regrow>0:
		book.button(r,"LiftRoots","连根采收　·　腾地并留种 %d 包"%preview.regrow,_collect.bind(book,true),false,"seed_carrot",why=="")
		book.line(r,"起根后这些菜不再自动长出来。把种匣里的种子重新种下，就能从头养一茬。",18,FieldBook.GOLD)
	elif ids.is_empty() and GardenStore.ripe().is_empty():book.line(r,"有菜成熟后可以一次收几畦，也可先去排种图准备下一茬。")

static func _tin(book: FieldBook) -> void:
	var r:=book.right
	book.heading(r,"随身种匣","seed_carrot")
	book.line(r,"蓝花访过的作物，或连根收的再生菜，每畦都会存一包。排种图先用匣里的种子，也可取到背包带到别处种。",20)
	var col:=book.scroll(r,208)
	var seen:=false
	for crop: String in TerraceGarden.FAMILY:
		var n:=GardenPlan.saved(crop)
		if n<1:continue
		seen=true
		book.button(col,"Take_"+crop,"%s ×%d　　取一包放进背包"%[GameState.item_name(crop),n],_take.bind(book,crop),false,GameState.item(crop).icon)
	if not seen:book.line(col,"还空着。菜地浇透以后去引蜂，试试蓝花。",20,FieldBook.GOLD)
