class_name VillageOffice
extends RefCounted
## The book can be read anywhere. A signature, sale or animal-care
## transaction always checks the player's current position again.
static func draw(b: FieldBook) -> void:
	var g:=GameState
	var here:=VillageTeam.near(b.location(),VillageTeam.DESK)
	var pen:=VillageTeam.near(b.location(),VillageTeam.PEN)
	var stage:=VillageTeam.stage()
	if pen:
		_ranch(b)
		return
	b.heading(b.left,"村队工单　%d / 5"%stage,"level_badge")
	if stage<VillageTeam.CHAPTERS.size():
		var job: Array=VillageTeam.CHAPTERS[stage]
		b.line(b.left,job[0],25,FieldBook.GOLD)
		b.line(b.left,job[2],20,FieldBook.INK)
		b.line(b.left,job[3],19)
		var reward: String="  ·  %d 币"%job[5] if job[5] else "  ·  农具和首行地"
		b.line(b.left,"开放"+job[1]+reward,19,FieldBook.GOLD)
		if here:
			var reason:=VillageTeam.story_block()
			var label: String="签字交单　·　10 分钟" if reason=="" else "查看还差什么"
			b.button(b.left,"TeamSign",label,_sign.bind(b,stage),reason=="")
		else:b.link(b.left,"去村队办事处","team_desk")
		var route: String=["plot_bed4","harvest_bamboo","harvest_coop","harvest_leaf","team_pump"][stage]
		var direction: String=["荷塘菜园","青竹林","山腰鸡舍","芭蕉林","北坡新田"][stage]
		b.link(b.left,"去"+direction,route)
	else:
		b.line(b.left,"春婆婆在田册末页写了两行字。",20)
		b.line(b.left,"「竹渠有水，溪谷有了鸡叫。明年开春，把这几行田再种满吧。」",23,FieldBook.INK)
		b.line(b.left,"北坡 %d / 24 格　·　牧场 %d / 6 只"%[VillageTeam.rows_owned()*6,VillageTeam.birds().size()])
		b.link(b.left,"去北坡取水","team_pump")
		b.link(b.left,"去溪谷牧场","team_pen")
		if not here:b.link(b.left,"去村队办事处","team_desk")
	b.heading(b.right,"村队柜台　　　%d 生活币"%g.coins,"store")
	var choices:=b.row(b.right)
	for pair: Array in [["plots","田与鸡鸭"],["tools","改农具"],["seeds","选种"]]:
		b.button(choices,"TeamTab_"+pair[0],pair[1],_tab.bind(b,pair[0]),b.counter==pair[0])
	var page:=b.scroll(b.right,252)
	if not here:b.line(page,"在办事处柜台旁可以下单。",18,FieldBook.GOLD)
	match b.counter:
		"seeds":
			for cid: String in g.crops_db:
				var id:="seed_"+cid
				if not g.items_db.has(id):continue
				var ready:=g.item_level(id)<=g.level()
				var cost: String="%d 币"%g.item(id).price if ready else "种植 %d 级"%g.item_level(id)
				var cond: String="温室" if g.crop_def(cid).greenhouse else "%d 天"%g.crop_def(cid).days
				var line:=b.row(page)
				_buy(b,line,id,"%s　·　%s　%s"%[g.item_name(id),cond,cost],here and ready)
				if ready:
					var pack:=b.button(line,"TeamPack_"+id,"×5　%d 币"%(g.item(id).price*5),_order.bind(b,id,5),false,"",here)
					pack.size_flags_horizontal=Control.SIZE_SHRINK_END
		"tools":
			b.line(page,"北坡按行作业，一次照料相邻 3 格或 5 格。",19)
			if g.can_level<2:
				var can:="can_copper" if g.can_level==0 else "can_gold"
				b.line(page,g.item(can).desc,19)
				_buy(b,page,can,"%s　·　%d 币"%[g.item_name(can),g.item(can).price],here)
			else:b.line(page,"金壶已装好　·　一次浇 5 格",20,FieldBook.GOLD)
			var hoe:=VillageTeam.hoe_level()
			if hoe<2:
				var id:="hoe%d"%(hoe+1)
				b.line(page,"改锄头需 "+FieldJournal.contents(VillageTeam.MATERIALS[id]),19)
				_buy(b,page,id,"宽刃锄　3 格　·　220 币" if hoe==0 else "长柄锄　5 格　·　690 币",here)
			else:b.line(page,"长柄锄已装好　·　一次翻 5 格",20,FieldBook.GOLD)
		_:
			var row:=VillageTeam.rows_owned()
			if stage<4:b.line(page,"办完第四份工单领六格田，最后一份开放牧场。",19)
			elif row<4:_buy(b,page,"land","再领 6 格田　·　%d 币"%VillageTeam.PRICE[row],here)
			else:b.line(page,"北坡四行地已领齐。")
			b.line(page,"幼禽送到溪谷。每天喂青料、换清水。",19)
			_buy(b,page,"hen","小鸡　·　2 天长大　　 135 币",here and stage>=5)
			_buy(b,page,"duck","小鸭　·　3 天长大　　 175 币",here and stage>=5)
			_buy(b,page,"feed","青料包 ×5　　　　　 40 币",here)

static func _sign(b: FieldBook,stage: int) -> void:
	b.message(VillageTeam.sign_card(b.location(),stage))

static func _tab(b: FieldBook,key: String) -> void:
	b.counter=key
	b.message("")

static func _buy(b: FieldBook,page: Control,id: String,label: String,enabled: bool) -> void:
	b.button(page,"TeamBuy_"+id,label,_order.bind(b,id),false,"",enabled)

static func _order(b: FieldBook,id: String,quantity:=1) -> void:
	var current:=b.right.find_children("*","ScrollContainer",true,false)
	var old: int=current.front().scroll_vertical if not current.is_empty() else 0
	b.message(VillageTeam.order(b.location(),id,quantity))
	var fresh:=b.right.find_children("*","ScrollContainer",true,false)
	if not fresh.is_empty():fresh.front().set_deferred("scroll_vertical",old)

static func _ranch(b: FieldBook) -> void:
	var g:=GameState
	var birds:=VillageTeam.birds()
	b.heading(b.left,"溪谷牧场　%d / 6"%birds.size(),"hen")
	b.line(b.left,"每天每只吃一包青料。喂足两天的小鸡、三天的小鸭会开始下蛋。",21,FieldBook.INK)
	b.line(b.left,"每天摸一摸，亲近到 4 颗心后，当晚多下一枚蛋。每只最多留 9 枚。",20)
	b.line(b.left,"青料包 ×%d　　%s"%[g.count("feed_mix"),FieldJournal.contents(VillageTeam.basket()) if not VillageTeam.basket().is_empty() else "还没有蛋"],21,FieldBook.GOLD)
	var fresh: bool=VillageTeam.card().get("water",-1)==g.day
	var bar:=b.row(b.left)
	b.button(bar,"TeamWater","已换水" if fresh else "换清水",_tend.bind(b,"water",-1),not fresh,"",not fresh)
	b.button(bar,"TeamCollect","收蛋",_tend.bind(b,"eggs",-1),false,"",not VillageTeam.basket().is_empty())
	b.link(b.left,"去村队买幼禽和青料","team_desk")
	b.heading(b.right,"挨个照料","feed_mix")
	var list:=b.scroll(b.right)
	if birds.is_empty():b.line(list,"这里能住六只鸡鸭。买来第一只幼禽，食槽边就热闹了。")
	for i in birds.size():
		var bird: Dictionary=birds[i]
		var age:=maxi(0,VillageTeam.adults_at(bird)-int(bird.age))
		var species: String="鸡" if bird.kind=="hen" else "鸭"
		var days: String="还差 %d 天"%age if age>0 else "已长大"
		b.line(list,"%02d　%s　　%s　　亲近 %d / 6"%[i+1,species,days,bird.trust],21,FieldBook.INK)
		var row:=b.row(list)
		var fed: bool=bird.fed==g.day
		var pet: bool=bird.petted==g.day
		b.button(row,"FeedBird%d"%i,"喂过了" if fed else "喂青料",_tend.bind(b,"feed",i),not fed,"",not fed)
		b.button(row,"PetBird%d"%i,"摸过了" if pet else "摸一摸",_tend.bind(b,"pet",i),false,"",not pet)

static func _tend(b: FieldBook,kind: String,i: int) -> void:
	b.message(VillageTeam.tend(b.location(),kind,i))
