class_name FieldPaddy
extends RefCounted

static func draw(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	var g:=GameState
	var near:=RicePaddy.near(book.location())
	var stage:=RicePaddy.stage()
	var row:=RicePaddy.state()
	if near and book.detail=="duck" and RicePaddy.can_walk():
		_trail(book)
		return
	book.heading(l,"稻花田　·　荷塘东边","paddy_duck")
	if stage<0:
		book.line(l,"小鸭在田埂边等你。去寨北稻场舂米，拿一份米跟街坊换一盘秧苗。",22,FieldBook.INK)
		book.line(l,"一块田一起收稻、收鱼、捡鸭蛋。插秧后，调好三晚的水位。浅、深、浅，跟着稻苗换。")
		book.line(l,"放鱼和赶鸭都随你。只种稻子也能收米。少来一天也不会枯死。",20,FieldBook.GOLD)
		book.link(l,"去稻场舂米","harvest_rice")
	else:
		book.line(l,"%s　·　有水过了 %d / 3 晚　·　好水 %d 晚"%[RicePaddy.STAGES[stage],stage,int(row.good)],22,FieldBook.INK)
		var phases:=book.row(l,7)
		for j in 3:
			var column:=VBoxContainer.new()
			column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			phases.add_child(column)
			var colour:=FieldBook.GOLD if j==stage else FieldBook.INK
			var tile:=UITheme.label(["一　返青","二　抽穗","三　灌浆"][j],20,colour)
			tile.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(tile)
			var tag:=UITheme.label("过夜了" if j<stage else RicePaddy.DEPTH[RicePaddy.WANTED[j]],19,colour)
			tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(tag)
		var fish: String=row.fish
		var status:=book.row(l,7)
		status.add_child(UITheme.icon(fish if fish!="" else "fish",48))
		book.line(status,"田沟里的%s长了 %d 晚"%[g.item_name(fish),int(row.nights)] if fish!="" else "田沟里没放鱼。返青和抽穗时可以放一尾。",20)
		var nest:=book.row(l,7)
		nest.add_child(UITheme.icon("duck_egg",48))
		book.line(nest,"已巡田 %d 晚，其中最短路线 %d 晚。\n巡两晚能得鸭蛋，走两次最短路线再加一枚。"%[int(row.duck),int(row.perfect)],19)
		book.line(l,"调对三晚水位并让鱼长满三晚，能收三尾鱼。忘记引水只会晚些长，鱼会留在田沟里。",19)
	book.line(l,"收过 %d 茬　·　巡田 %d 次"%[FieldJournal.progress("paddy"),FieldJournal.progress("duck_walk")],20,FieldBook.GOLD)
	if not near:
		book.heading(r,"从东岸到田埂","compass")
		book.line(r,"从荷塘钓虾的地方往东走几步。路南边靠着一间小鸭舍，田边的木牌能打开这一页。")
		if stage in [0,1,2]:
			book.line(r,"现在%s　·　今天%s巡田"%[RicePaddy.DEPTH[RicePaddy.depth()],"已经" if RicePaddy.patrolled() else "还没"],21,FieldBook.GOLD)
		elif RicePaddy.ripe():book.line(r,"可以收了　"+FieldJournal.contents(RicePaddy.bundle()),21,FieldBook.GOLD)
		book.link(r,"标记稻花田","paddy_board")
		return
	if stage<0:
		book.heading(r,"插秧　·　米 ×%d"%g.unreserved_count("rice"),"rice")
		book.line(r,"每天只能收一茬，留一份米，下一次就不必专门去舂米。")
		var cut: bool=g.daily.get("paddy_picked",false)
		book.button(r,"PlantRice","刚收过，明早再来" if cut else "米 ×1 换秧苗，插秧  ·  9 分钟",_act.bind(book,"plant"),true,"rice",not cut and g.unreserved_count("rice")>0)
		book.link(r,"去南岸钓鲫鱼","pond_south")
	elif RicePaddy.ripe():
		book.heading(r,"稻穗黄了","rice")
		book.line(r,FieldJournal.contents(RicePaddy.bundle()),23,FieldBook.GOLD)
		book.line(r,"这一篮会一起装进背包。要是装不下，等腾出空位再回来。")
		book.button(r,"Reap","割稻起鱼　·　10 分钟",_act.bind(book,"reap"),true,"field_order")
		book.line(r,"带着鸭蛋回家，添米和薄荷做稻香鸭蛋饭，或用芭蕉叶和香茅烤鸭蛋。")
	else:
		var wet:=RicePaddy.depth()
		var wish: int=RicePaddy.WANTED[stage]
		book.heading(r,"今天宜%s　·　%s"%[RicePaddy.DEPTH[wish],"正合适" if wet==wish else RicePaddy.DEPTH[wet]],"water_leaf")
		var controls:=book.row(r)
		for n in [1,2]:book.button(controls,"Depth%d"%n,"%s · 4 分钟"%RicePaddy.DEPTH[n],_act.bind(book,"water",str(n)),wish==n,"",wet!=n)
		book.line(r,"雨天自带浅水。睡前的水位算数，适合稻苗能多收米。",19)
		var done:=RicePaddy.patrolled()
		book.button(r,"WalkDuck","今天小鸭已经回窝" if done else "赶鸭捉虫　·　5 分钟",_start.bind(book),true,"paddy_duck",RicePaddy.can_walk())
		if wet==0:book.line(r,"先引水，就能巡田和放鱼。",20,FieldBook.GOLD)
		if row.fish=="" and stage<2:
			book.line(r,"任选一尾放进田沟　·　4 分钟",20,FieldBook.INK)
			var fish_row:=book.row(r,6)
			for id: String in RicePaddy.FISH:
				var n:=g.unreserved_count(id)
				book.button(fish_row,"Paddy_"+id,"%s ×%d"%[g.item_name(id),n],_act.bind(book,"stock",id),false,id,wet>0 and n>0)
		elif row.fish!="":book.line(r,"鱼在田埂下觅食，不用单独投喂。",20)
		if wet>0 and not FieldJournal.can_work(5):book.line(r,"天晚了，明天再来巡田。",19)

static func _act(book: FieldBook,job: String,id: String="") -> void:
	if not RicePaddy.near(book.location()):return
	match job:
		"plant":book.message(RicePaddy.plant())
		"stock":book.message(RicePaddy.stock(id))
		"water":book.message(RicePaddy.water(int(id)))
		"reap":book.message(RicePaddy.harvest())

static func _start(book: FieldBook) -> void:
	book.preview_tile=-1
	book.guide=false
	book._page_detail("duck")

static func _trail(book: FieldBook) -> void:
	var data:=RicePaddy.trail()
	var found:=0
	for j in 3:
		if int(data.eaten)&(1<<j):found+=1
	var l:=book.left
	var r:=book.right
	book.heading(l,"小鸭巡田　·　捉虫 %d / 3"%found,"paddy_duck")
	var trail:=PaddyRoute.new()
	l.add_child(trail)
	trail.setup(data,book.guide,book.preview_tile)
	trail.stepped.connect(walk.bind(book))
	book.line(l,"方向键、W A S D 或点击相邻水格　·　不能斜走",19,FieldBook.INK)
	book.heading(r,"已经走了 %d 步　·　最短 %d 步"%[int(data.moves),int(data.par)],"duck_egg")
	book.line(r,"绕过石头，捉完三处虫，回右上角的窝。可以走回头路，步数多也能完成。",21)
	book.line(r,"花 5 分钟只在回窝时扣除。中途离开，当天回来可以接着走。",19)
	var tools:=book.row(r)
	book.button(tools,"DuckHint","隐藏路线提示" if book.guide else "提示下一步",_hint.bind(book),book.guide,"compass")
	book.button(tools,"DuckAgain","重新走",_reset.bind(book))
	book.button(r,"DuckBack","回到稻花田",book._page_detail.bind(""))
	if book.guide:
		var path:=RicePaddy.solution(data)
		book.line(r,"下一步向%s，再走 %d 步能回窝。"%[["上","右","下","左"][path[0]],path.size()],21,FieldBook.GOLD)

static func _hint(book: FieldBook) -> void:
	book.preview_tile=-1
	book.guide=not book.guide
	book.message("")

static func _reset(book: FieldBook) -> void:
	if not RicePaddy.near(book.location()):return
	book.preview_tile=-1
	book.message(RicePaddy.restart())

static func walk(dir: int,book: FieldBook) -> void:
	if not RicePaddy.near(book.location()) or not RicePaddy.can_walk():return
	book.preview_tile=int(RicePaddy.trail().at)
	var feedback:=RicePaddy.step(dir)
	if RicePaddy.patrolled():book.detail=""
	book.message(feedback)
