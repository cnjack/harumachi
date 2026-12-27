class_name FairPage
extends RefCounted
## One set of three local specialties. Recommendations do not reserve
## ingredients and never start the sale.
const RULES:=[
	"收成记一星。施肥或引蜂，再加一星。搭种或轮作又一星。稻米按收量评。",
	"钓获记一星。跟线达到 65% 和瞄准进圈各加一星。放流或直接送进网箱的这一尾不计。",
	"鸡舍按蛋数、亲近度或成年伙伴评。网箱收三份得二星，四份得三星。稻田养殖也算。"]
const WHERE:=["在荷塘菜园收菜","去南岸钓鲫鱼","在鸡舍收蛋"]

static func open(book: FieldBook) -> void:
	book.samples=FieldFair.choose()
	book.fair_week=FieldFair.week()
	book.gift=0
	book.listing=0
	book.page="market"
	book._page_detail("fair")

static func _slot(book: FieldBook,i: int) -> void:
	book.listing=i
	book.message("")

static func _fill(book: FieldBook,id: String) -> void:
	book.samples[book.listing]=id
	for k in range(1,3):
		var i:=posmod(book.listing+k,3)
		if book.samples[i]=="":
			book.listing=i
			break
	book.message("选好了。可以换一种，最后再确认出摊。")

static func _pick(book: FieldBook,i: int) -> void:
	book.gift=i
	book.message("出摊后会收到"+FieldJournal.contents(FieldFair.GIFTS[i])+"。")

static func _sell(book: FieldBook) -> void:
	book.message(FieldFair.sell(book.location(),book.fair_week,book.samples,book.gift))

static func draw(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	var done:=FieldFair.done()
	var sale: Dictionary=FieldFair.noted().get("sold",{})
	var batch: Array=sale.choices if done else book.samples
	var week:=FieldFair.week()
	book.heading(l,"三鲜摊　·　"+str(FieldFair.theme()[0]),"field_order")
	book.line(l,"第 %d 至 %d 天，三类各一份。每周可出摊一次。"%[week*7+1,week*7+7],19)
	for i in 3:
		var id: String=batch[i]
		var icon:=str(GameState.item(id).icon) if id!="" else str(["farm","fish","hen"][i])
		var note:="本周还没选" if id=="" else "%s　%d 星　%d 分"%[GameState.item_name(id),FieldFair.rating(i,id),FieldFair.points(i,id)]
		var tile:=book.button(l,"Shelf%d"%i,"%d  %s　·　%s"%[i+1,FieldFair.TYPES[i],note],_slot.bind(book,i),i==book.listing and not done,icon,not done)
		book.keys.append(tile)
	var best:=int(GameState.flags.get("fair_record",{}).get("score",0))
	var score:=FieldFair.review(batch)
	book.line(l,"这次 %d / 100 分　·　最高 %d 分　·　已摆摊 %d 次"%[score.score,best,FieldJournal.progress("fairs")],19,FieldBook.GOLD)
	var row:=book.row(l,6)
	book.button(row,"BackOrders","回菜篮",book._page_detail.bind(""))
	if not done:
		book.button(row,"Recommend","试配高分",open.bind(book))
		book.button(row,"ReviewSale","看回礼",_slot.bind(book,3),book.listing==3)
	if done:
		book.heading(r,"这周收摊了　·　"+FieldFair.showgrade(sale.score),"level_badge")
		book.line(r,"第 %d 天，三样物产一共得了 %d 分。带回 %d 生活币和%s。"%[sale.day,sale.score,sale.pay,FieldJournal.contents(FieldFair.GIFTS[int(sale.gift)])],21,FieldBook.DARK)
		var next: Array=FieldFair.THEMES[(week+1)%FieldFair.THEMES.size()]
		book.line(r,"下次是第 %d 天的「%s」。本周的物品照常留在背包，出摊要用下一周的新记录。"%[week*7+8,next[0]],19)
		book.button(r,"FairTasks","看看收成",book.select_page.bind("tasks"),true,"level_badge")
	elif book.listing==3:_rewards(book,score)
	else:_ingredients(book)

static func _ingredients(book: FieldBook) -> void:
	var r:=book.right
	var i:=book.listing
	book.heading(r,"本周"+FieldFair.TYPES[i]+"　·　选一份",["farm","fish","hen"][i])
	book.line(r,"应季加 5 分　"+FieldFair.favourites(i),19,FieldBook.GOLD)
	book.line(r,RULES[i],19)
	var choices:=FieldFair.samples(i)
	if choices.is_empty():
		book.line(r,"本周还没记过这一类。买来的物品不能解锁记录。",20,FieldBook.INK)
		book.link(r,WHERE[i],FieldFair.PLACES[i])
		if i==2:book.link(r,"去荷塘起网","net_board")
	else:
		var list:=book.scroll(r,146)
		for id: String in choices:
			var stock:=GameState.unreserved_count(id)
			var tile:=book.button(list,"Enter_"+id,"%s　%d 星　%d 分　·　余 %d"%[GameState.item_name(id),choices[id],FieldFair.points(i,id),stock],_fill.bind(book,id),book.samples[i]==id,GameState.item(id).icon,stock>0)
			tile.add_theme_font_size_override("font_size",19)
		book.button(r,"ToGifts","选回礼，核对三样物产",_slot.bind(book,3),true,"field_order")

static func _rewards(book: FieldBook,score: Dictionary) -> void:
	var r:=book.right
	book.heading(r,"出摊 15 分钟　·　回礼三选一","level_badge")
	for i in 3:
		var gift: Dictionary=FieldFair.GIFTS[i]
		var tile:=book.button(r,"Thank%d"%i,"%s　%s"%[FieldFair.THANKS[i],FieldJournal.contents(gift)],_pick.bind(book,i),book.gift==i,GameState.item(gift.keys()[0]).icon)
		tile.add_theme_font_size_override("font_size",19)
	var why:=FieldFair.blocked(book.location(),book.fair_week,book.samples,book.gift)
	book.line(r,"每类一至三星得 12、20、28 分。三种不同物产再加 1 分。钓到和养出同种鱼，要有两尾。",18)
	if why!="":book.line(r,why,18,FieldBook.GOLD)
	if not FieldOrders.near(book.location()):book.link(r,"标记收菜亭","field_crate")
	else:
		var title:="还差 %d 类"%(3-int(score.count)) if int(score.count)<3 else "确认出摊　·　%s　·　%d 生活币"%[FieldFair.showgrade(score.score),score.pay]
		book.button(r,"SellFair",title,_sell.bind(book),true,"field_order",why=="")
