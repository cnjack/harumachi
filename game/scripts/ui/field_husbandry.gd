class_name FieldHusbandry
extends RefCounted
## Views for the chicken keeper and the pond nets. Actions always check
## that the player is at the correct site, even after turning a page.
static func hens(book: FieldBook) -> void:
	var g:=GameState
	var near:=HillFlock.near(book.location())
	var row:=HillFlock.read()
	var fed:=HillFlock.today("fed")
	var water:=HillFlock.today("water")
	var left:=book.left
	var right:=book.right
	book.heading(left,"山腰鸡舍　·　%d 只鸡"%(3+int(HillFlock.age()>0)),"hen")
	var basket:=HillFlock.basket()
	if VillageFood.ready():
		book.line(left,"可收　"+FieldJournal.contents(basket),22,FieldBook.GOLD)
	elif fed:book.line(left,"明早可取　"+FieldJournal.contents(basket),22,FieldBook.DARK)
	else:book.line(left,"等你喂食　·　%s"%("下次有土鸡肉" if int(row.get("feeds",0))%2 else "再喂两次分土鸡肉"),21)
	book.line(left,"水槽%s　·　垫草%s　·　亲近 %d / %d"%["满" if water else "待换水","已换" if HillFlock.today("clean") else "可整理",HillFlock.trust(),HillFlock.MAX_TRUST])
	var bar:=UIKitComponents.progress(460,15)
	bar.value=100.*HillFlock.trust()/HillFlock.MAX_TRUST
	left.add_child(bar)
	var nest: String="空窝　·　准备一枚鸡蛋和一张芭蕉叶"
	if HillFlock.age()>=0:
		var growing: String=["窝里有蛋","刚刚破壳","长大了，每次多收一个蛋"][HillFlock.age()]
		nest=HillFlock.name_of_chick()+"　·　"+growing
	book.line(left,nest,21,FieldBook.DARK)
	var options:=book.grid(left,2)
	for item: Array in [["","喂食与取蛋","hen"],["pet","陪鸡玩","chick"],["nest","孵小鸡","ing_egg"],["mix","拌青料","feed_mix"]]:
		var b:=book.button(options,"Flock_"+item[2],item[1],book._page_detail.bind(item[0]),book.detail==item[0],item[2])
		b.custom_minimum_size.x=242
	book.line(left,"每天喂食和换水后，窝里的小鸡会长一阶段。没来照料也不会生病。",19)
	if not near:
		book.heading(right,"去鸡舍","compass")
		book.line(right,"从村南门往上走，在第一段平路往东拐。食槽旁按 E 快速喂米、捡蛋。鸡舍木牌前按 E 可以照料鸡群。")
		if book.detail=="mix":book.line(right,"带一份米、小麦或玉米，再带一种蔬菜。也可以在菜园和荷塘网箱拌青料。")
		book.link(right,"标记鸡舍","harvest_coop")
		book.link(right,"先去稻场领米","harvest_rice")
		return
	match book.detail:
		"mix":mix(book)
		"pet":_play(book)
		"nest":_nest(book)
		_:
			book.heading(right,"今天的照料","ing_egg")
			if VillageFood.ready():
				book.button(right,"Basket","收下整篮",_care.bind(book,"collect"),true,"ing_egg")
			elif not fed:
				var feed:=book.row(right)
				for grain: String in HillFlock.GRAINS:
					var count:=g.unreserved_count(grain)
					book.button(feed,"Feed_"+grain,"喂%s ×%d"%[g.item_name(grain),count],_care.bind(book,"feed",grain),grain=="rice","",count>0)
				var amount:=g.unreserved_count("feed_mix")
				book.button(right,"Feed_mix","喂青料  ·  多收一个蛋  ·  余 %d"%amount,_care.bind(book,"feed","feed_mix"),amount>0,"feed_mix",amount>0)
			else:book.line(right,"今天已经吃饱了。明早就可以来捡蛋。",21,FieldBook.GOLD)
			book.button(right,"Drink","清水已换" if water else "换清水  ·  3 分钟",_care.bind(book,"water"),false,"water_leaf",not water)
			if row.has("compost_at"):
				var ready:=int(row.compost_at)<=g.day
				book.button(right,"CollectSoil","收堆肥 ×1" if ready else "垫草正沤肥，明天来取",_care.bind(book,"soil"),ready,"fertilizer",ready)
			else:
				book.button(right,"Clean","换下垫草沤肥  ·  6 分钟",_care.bind(book,"clean"),false,"fertilizer",fed and not HillFlock.today("clean"))
			book.line(right,"满亲近后，换水再喂食或喂食后换水，都能多收一个蛋。鸡舍会替你保管整篮收成。",19)

static func _care(book: FieldBook,action: String,arg: Variant=null) -> void:
	if not HillFlock.near(book.location()):return
	var result: String
	match action:
		"feed":result=HillFlock.feed(arg)
		"collect":result=HillFlock.collect()
		"water":result=HillFlock.water()
		"clean":result=HillFlock.clean()
		"soil":result=HillFlock.collect_compost()
		"pet":result=HillFlock.respond(arg)
		"nest":result=HillFlock.nest(arg)
	book.message(result)

static func _play(book: FieldBook) -> void:
	var right:=book.right
	book.heading(right,"看懂它们的小动作","chick")
	if HillFlock.today("pet"):
		book.line(right,HillFlock.SIGNS[HillFlock.cue()][2]+" 明天再陪它们玩吧。")
	else:
		book.line(right,HillFlock.SIGNS[HillFlock.cue()][0],24,FieldBook.DARK)
		for i in HillFlock.SIGNS.size():
			book.button(right,"Care%d"%i,HillFlock.SIGNS[i][1],_care.bind(book,"pet",i))
	book.line(right,"陪它们玩花 4 分钟。每天最多增进一次亲近。",20)
	book.button(right,"BackHens","回鸡舍",book._page_detail.bind(""))

static func _nest(book: FieldBook) -> void:
	var right:=book.right
	if HillFlock.age()>=0:
		book.heading(right,HillFlock.name_of_chick()+"的小窝","chick")
		if HillFlock.age()==2:book.line(right,"已经加入鸡群了。从下次喂食起，每篮都会多出一个蛋。")
		else:
			book.line(right,"照料 %d / 2 夜　·　%s"%[HillFlock.age(),"今晚会长大一些" if HillFlock.today("fed") and HillFlock.today("water") else "还需喂饱、换水"],22,FieldBook.DARK)
			book.line(right,"第一夜破壳，第二夜长成大鸡。忙时让它在鸡舍休息就好，不会倒退。")
	else:
		book.heading(right,"给新伙伴取个名字","chick")
		book.line(right,"喂过一次大鸡后，用鸡蛋 ×1 和芭蕉叶 ×1 铺窝。花 8 分钟，只能安置一只。")
		for i in HillFlock.CHICKS.size():
			var coat: String=["暖黄色","深褐色","米白色"][i]
			book.button(right,"Nest%d"%i,"%s  ·  %s"%[HillFlock.CHICKS[i],coat],_care.bind(book,"nest",i),false,"chick")
		book.link(right,"芭蕉叶在寨北的芭蕉林","harvest_leaf")
	book.button(right,"BackHens","回鸡舍",book._page_detail.bind(""))

static func mix(book: FieldBook) -> void:
	var right:=book.right
	book.heading(right,"谷物与菜叶","feed_mix")
	book.line(right,"挑一份谷物和另一种蔬菜，花 6 分钟拌青料 ×3。喂鸡、投网箱都能用。")
	var box:=book.scroll(right,202)
	var possible:=false
	for grain: String in HillFlock.GRAINS:
		if GameState.unreserved_count(grain)<1:continue
		for leaf: String in HillFlock.VEGETABLES:
			if grain==leaf or GameState.unreserved_count(leaf)<1:continue
			possible=true
			book.button(box,"Mix_"+grain+"_"+leaf,"%s ＋ %s  →  青料 ×3"%[GameState.item_name(grain),GameState.item_name(leaf)],_mix.bind(book,grain,leaf),false,"feed_mix")
	if not possible:book.line(box,"带一份米、小麦或玉米，再带青菜、胡萝卜、萝卜、黄瓜、毛豆、南瓜、玉米、番茄、土豆或西瓜中的另一种。")
	book.button(right,"BackMix","拌好了，返回",book._page_detail.bind(""))

static func _mix(book: FieldBook,grain: String,leaf: String) -> void:
	var at:=book.location()
	if not (HillFlock.near(at) or TerraceGarden.near(at) or PondNets.near(at)):return
	book.message(HillFlock.mix(grain,leaf))

static func nets(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	book.heading(l,"荷塘北岸　·　两只竹网箱","basket_net")
	for i in 2:
		var row:=PondNets.get_net(i)
		var title: String=PondNets.NAMES[i]+"　·　"
		var status:="放入一尾鱼虾"
		if row.is_empty():title+="空网箱"
		else:
			title+=GameState.item_name(row.fish)
			status="%d / %d 夜　·　"%[row.days,PondNets.needed(row.fish)]
			status+="可起网" if PondNets.ready(row) else ("已投喂" if PondNets.fed(row) else "等投喂")
		var select:=book.button(l,"Net%d"%i,title+"　　"+status,_select.bind(book,i),book.tank==i,"basket_net" if row.is_empty() else str(row.fish))
		select.custom_minimum_size.y=62
		book.keys.append(select)
	book.line(l,"每天可投一份饲料，隔天长一阶段。没投喂就暂停成长。收成会留在网里，起网时一起入包。")
	book.line(l,"清网当天喂喜欢的饲料算一次精养。两次精养收三份，平养收两份。",20,FieldBook.GOLD)
	var near:=PondNets.near(book.location())
	if near:
		var menu:=book.row(l)
		book.button(menu,"MixAtNets","拌青料",book._page_detail.bind("mix"),false,"feed_mix")
		book.button(menu,"FishFromNets","去钓鱼",book.select_page.bind("angling"),false,"fish")
	var net:=PondNets.get_net(book.tank)
	if not near:
		book.heading(r,"从青竹林往东走","compass")
		book.line(r,"在荷塘北岸的木牌边按 E，能看到网里的鱼虾。南岸有鲫鱼，东岸能钓河虾，西岸有三种鱼。")
		if not net.is_empty():
			book.line(r,"%s爱吃%s。精养 %d 次。"%[GameState.item_name(net.fish),PondNets.likes(net.fish),net.good],22,FieldBook.DARK)
		book.link(r,"标记荷塘网箱","net_board")
		return
	if book.detail=="mix":
		mix(book)
		return
	if net.is_empty():
		book.heading(r,"挑一尾放进去","basket_net")
		book.line(r,"每网放一尾，花 4 分钟。未养大也能原样收回。预留给节日或委托的鱼虾不会动用。",20)
		var pool:=book.scroll(r,247)
		for fish: String in PondNets.SPECIES:
			var n:=GameState.unreserved_count(fish)
			book.button(pool,"Stock_"+fish,"%s ×%d   ·   %d 夜"%[GameState.item_name(fish),n,PondNets.needed(fish)],_net_work.bind(book,"stock",fish),false,fish,n>0)
		return
	var mature:=PondNets.ready(net)
	var feeding:=PondNets.fed(net)
	var clean:=PondNets.washed(net)
	book.heading(r,"%s　·　精养 %d 次"%[GameState.item_name(net.fish),net.good],net.fish)
	var gauge:=UIKitComponents.progress(460,13)
	gauge.value=100.*int(net.days)/PondNets.needed(net.fish)
	r.add_child(gauge)
	if mature:
		book.line(r,"网里的鱼虾都长好了。腾出背包再起网，整网会同时收好。")
		book.button(r,"HarvestNet","起网 ×%d  ·  3 分钟"%(2+int(int(net.good)>=2)),_net_work.bind(book,"pick"),true,"backpack")
	elif book.detail=="withdraw":
		book.line(r,"提前收回，只取回放进去的那一尾。已经投过的饲料和成长进度都不会保留。")
		book.button(r,"KeepRaising","继续养",book._page_detail.bind(""),true,"basket_net")
		book.button(r,"Withdraw","只取回一尾  ·  3 分钟",_net_work.bind(book,"withdraw"))
	else:
		book.line(r,"喜欢"+PondNets.likes(net.fish)+"。",20,FieldBook.DARK)
		if not feeding:
			var list:=book.scroll(r,147)
			for id: String in PondNets.FEEDS:
				var count:=GameState.unreserved_count(id)
				var liked:=PondNets.liked(net.fish,id)
				book.button(list,"Toss_"+id,"投%s   ·   余 %d%s"%[GameState.item_name(id),count,"   喜欢" if liked else ""],_net_work.bind(book,"feed",id),liked and count>0,GameState.item(id).icon,count>0)
		else:
			var note:="今晚记一次精养" if clean and PondNets.liked(net.fish,net.food) else "明天长一阶段"
			book.line(r,"已喂"+GameState.item_name(net.food)+"　·　"+note,21,FieldBook.GOLD)
		var actions:=book.row(r)
		book.button(actions,"Wash","网眼干净" if clean else "清网  ·  4 分钟",_net_work.bind(book,"wash"),not clean,"basket_net",not clean)
		book.button(actions,"ReturnEarly","提前收回",book._page_detail.bind("withdraw"))

static func _select(book: FieldBook,i: int) -> void:
	book.tank=i
	book._page_detail("")

static func _net_work(book: FieldBook,task: String,id: String="") -> void:
	if not PondNets.near(book.location()):return
	var result:=""
	match task:
		"stock":result=PondNets.stock(book.tank,id)
		"feed":result=PondNets.feed(book.tank,id)
		"wash":result=PondNets.clean(book.tank)
		"pick":result=PondNets.harvest(book.tank)
		"withdraw":result=PondNets.harvest(book.tank,true)
	book.detail=""
	book.message(result)
