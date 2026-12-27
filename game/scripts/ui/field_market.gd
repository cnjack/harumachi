class_name FieldMarket
extends RefCounted

static func draw(book: FieldBook) -> void:
	if book.detail=="fair":
		FairPage.draw(book)
		return
	var workshop:=book.detail=="plans"
	var g:=GameState
	var l:=book.left
	var r:=book.right
	book.heading(l,"菜园的收菜亭","field_order")
	var tabs:=book.row(l)
	book.button(tabs,"Orders","送菜篮",_mode.bind(book,false),not workshop,"field_order")
	book.button(tabs,"Plans","做农具",_mode.bind(book,true),workshop,"water_leaf")
	book.button(tabs,"Fair","三鲜摊",FairPage.open.bind(book),false,"level_badge")
	var delivered:=FieldJournal.progress("deliveries")
	for i in 4:
		var item:=FieldOrders.offer(i)
		var text:=str(item[0])+("　·　已送" if FieldOrders.handed(i) else "　·　%d 生活币"%FieldOrders.price(i))
		var icon:=str(GameState.item(item[1].keys()[0]).icon)
		if workshop:
			var plan: Array=FieldOrders.PLANS[i]
			text=str(plan[1])+("　·　已装好" if FieldOrders.installed(plan[0]) else "")
			icon=["water_leaf","fish","hen","basket_net"][i]
		var b:=book.button(l,"Offer%d"%i,str(i+1)+"　"+text,_pick.bind(book,i),book.order==i,icon)
		book.keys.append(b)
	book.line(l,"已送 %d 篮　·　第 %d 天早晨换清单"%[delivered,FieldOrders.batch()*3+4],19,FieldBook.DARK)
	var i:=book.order
	var near:=FieldOrders.near(book.location())
	if workshop:
		var plan: Array=FieldOrders.PLANS[i]
		book.heading(r,plan[1],"water_leaf")
		book.line(r,plan[6])
		var progress:=FieldJournal.progress(plan[2])
		book.line(r,"送菜篮 %d / %d　·　%s %d / %d"%[mini(delivered,plan[4]),plan[4],FieldOrders.LABELS[plan[2]],mini(progress,plan[3]),plan[3]],21,FieldBook.GOLD)
		if FieldOrders.installed(plan[0]):
			book.line(r,"已经装好，往后都可以用。",23,FieldBook.DARK)
			return
		_ingredients(book,plan[5])
		if near:
			var unlocked: bool=delivered>=plan[4] and progress>=plan[3]
			book.button(r,"Build","制作并安装  ·  15 分钟" if unlocked else "达成两项后开放",_build.bind(book,i),unlocked,"water_leaf",unlocked)
	else:
		var offer:=FieldOrders.offer(i)
		book.heading(r,offer[0],"field_order")
		book.line(r,offer[2])
		_ingredients(book,offer[1])
		var sent: Dictionary=g.daily.get("delivered_basket",{})
		if not sent.is_empty():book.line(r,"今日已送「%s」　 +%d 生活币"%[sent.title,sent.pay],22,FieldBook.GOLD)
		elif FieldOrders.handed(i):book.line(r,"这份已经送到了，换一篮试试。",22,FieldBook.GOLD)
		elif near:
			var amount:=FieldOrders.price(i)
			book.button(r,"Deliver","交这一篮  ·  得 %d 生活币"%amount,_deliver.bind(book,i,FieldOrders.batch()),true,"field_order")
		book.line(r,"一天任选一篮，每份只送一次。交货花 6 分钟。留给主线和委托的材料不算在内。",19)
	if not near:book.link(r,"去菜园南边的收菜亭","field_crate")

static func _ingredients(book: FieldBook,items: Dictionary) -> void:
	for key: String in items:
		var stock:=GameState.unreserved_count(key)
		var row:=book.row(book.right)
		row.add_child(UITheme.icon(GameState.item(key).icon,38))
		book.line(row,"%s ×%d　·　可用 %d"%[GameState.item_name(key),items[key],stock],21,FieldBook.INK if stock>=items[key] else FieldBook.GOLD)

static func _pick(book: FieldBook,i: int) -> void:
	book.order=i
	book.message("")

static func _mode(book: FieldBook,plans: bool) -> void:
	book.order=0
	book._page_detail("plans" if plans else "")

static func _deliver(book: FieldBook,i: int,batch: int) -> void:
	if FieldOrders.near(book.location()):book.message(FieldOrders.deliver(i,batch))

static func _build(book: FieldBook,i: int) -> void:
	if FieldOrders.near(book.location()):book.message(FieldOrders.build(i))
