extends RefCounted

var t: Node
var main: Node
var probe: RefCounted
var field_views: RefCounted

func check(label: String, ok: bool, detail: Variant="") -> void:
	t.check("FIELDS",label,ok,str(detail))

func run(runner: Node) -> void:
	t=runner
	main=t.main
	probe=load("res://scripts/tests/mountain_checks.gd").new(t)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--field-shots="):probe.capture=arg.get_slice("=",1)
	check("six garden sites with real soil in the north",GameState.plots.has("bed5") and main.world.harvest.find_child("Plot_bed5",true,false)!=null)
	check("custom lures can be crafted from harvested food",GameState.items_db.has("bait_green") and GameState.items_db.has("bait_prawn"))
	check("chick care and stocking are available through the field journal",InputMap.has_action("fields") and GameState.items_db.has("feed_mix"))
	await t.frames(1)

	var saved:=GameState.to_dict().duplicate(true)
	var pause_before:=GameState.clock_paused
	_garden()
	_flock()
	_nets()
	_gear()
	_circuit()
	_paddy()
	_planning()
	_food()
	_orders()
	_migration(saved)
	field_views=load("res://scripts/tests/field_play_checks.gd").new()
	await field_views.run(t,probe)
	GameState.from_dict(saved)
	GameState.clock_paused=pause_before
	await t.frames(2)

func _garden() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.open_plots(TerraceGarden.BEDS,true)
	g.minute=610.
	g.weather="sunny"
	var before:=g.inventory.duplicate()
	g.bag_cap=g.slots_used()
	var blocked:=TerraceGarden.seed_box()
	check("starter kit stays sealed when the complete bundle will not fit",not FieldJournal.progress("starter") and "背包" in blocked and before==g.inventory,blocked)
	g.bag_cap=32
	TerraceGarden.seed_box()
	var seeds:=g.count("seed_carrot")
	TerraceGarden.seed_box()
	check("one complete starter kit",seeds==2 and g.count("seed_carrot")==2)
	TerraceGarden.work("bed0","sow","seed_komatsuna")
	TerraceGarden.work("bed1","sow","seed_carrot")
	TerraceGarden.work("bed4","sow","seed_radish")
	check("planted neighbours share the regular growth engine",g.plot_state("bed0")=="seeded" and g.plot_state("bed1")=="seeded" and g.plot_state("bed4")=="seeded")
	var all_dry:=true
	for d in range(1,201):
		var grid:=TerraceGarden.puzzle(d)
		if grid.size()!=6 or TerraceGarden.connected(grid).size()==6:all_dry=false
	check("the first two hundred days start with a live puzzle",all_dry)
	g.daily.pipes=[10,10,12,2,10,9]
	var at:=g.minute
	TerraceGarden.irrigate()
	TerraceGarden.irrigate()
	check("one flood reaches six beds and never pays twice",is_equal_approx(g.minute-at,5.) and g.plots.bed4.water and FieldJournal.progress("waterway")==1)
	g.add_item("bamboo_tube",1,true)
	TerraceGarden.work("bed0","tube")
	g.advance_day()
	check("stored water works overnight and joint irrigation earns a neighbour bonus",g.plots.bed0.water and TerraceGarden.bonus("bed0")==1 and TerraceGarden.bonus("bed1")==1 and TerraceGarden.bonus("bed4")==0)
	TerraceGarden.work("bed1","water")
	g.advance_day()
	var n:=g.count("komatsuna")
	TerraceGarden.work("bed0","pick")
	check("first harvest has one extra item and leaves the other bonus intact",g.count("komatsuna")==n+3 and TerraceGarden.bonus("bed1")==1)
	var v:=g.count("seed_komatsuna")
	TerraceGarden.save_seed("komatsuna")
	TerraceGarden.save_seed("komatsuna")
	check("sun-drying trades one crop for two seeds once per day",g.count("seed_komatsuna")==v+2 and g.count("komatsuna")==n+2)
	TerraceGarden.work("bed0","sow","seed_carrot")
	check("a new family activates rotation rather than repeated monoculture",TerraceGarden.bonus("bed0")==1 and not TerraceGarden.can_rotate("bed0","komatsuna"))
	var paid:=g.count("fertilizer")
	FieldJournal.claim("first_crop")
	var success:=g.save_game()
	g.new_game()
	var reloaded:=g.load_game()
	FieldJournal.claim("first_crop")
	check("soil history, progress and one-time prizes survive SQLite",success and reloaded and g.count("fertilizer")==paid+1 and TerraceGarden.bonus("bed0")==1 and TerraceGarden.bonus("bed1")==1)
	g.clock_paused=true


func _fresh() -> void:
	GameState.new_game()
	GameState.clock_paused=true
	GameState.minute=437.
	GameState.bag_cap=32
	GameState.weather="sunny"

func _flock() -> void:
	_fresh()
	var g:=GameState
	g.inventory={"rice":10,"egg":2,"banana_leaf":1,"radish":2}
	HillFlock.nest(0)
	check("unfed flock cannot take a nesting egg",HillFlock.age()==-1 and g.count("egg")==2)
	HillFlock.mix("rice","radish")
	check("one grain and one vegetable become three rations",g.count("rice")==9 and g.count("radish")==1 and g.count("feed_mix")==3)
	HillFlock.feed("feed_mix")
	HillFlock.feed("rice")
	HillFlock.clean()
	HillFlock.clean()
	HillFlock.nest(1)
	HillFlock.nest(2)
	check("feed and nest are unique even when alternating the journal and the trough",g.count("rice")==9 and g.count("feed_mix")==2 and g.count("egg")==1 and HillFlock.name_of_chick()=="芝麻" and HillFlock.age()==0)
	HillFlock.respond((HillFlock.cue()+1)%3)
	var trust0:=HillFlock.trust()
	HillFlock.respond(HillFlock.cue())
	HillFlock.respond(HillFlock.cue())
	check("read the cue, try again and build trust only once",trust0==0 and HillFlock.trust()==1)
	g.advance_day()
	g.advance_day()
	check("no water pauses growth and days away never spoil a basket",HillFlock.age()==0 and HillFlock.basket()=={"egg":2} and VillageFood.ready())
	var old:=g.inventory.duplicate()
	g.inventory={"washi":g.STACK_MAX*g.bag_cap}
	HillFlock.collect_compost()
	HillFlock.collect()
	check("full bag keeps both the fertilizer and entire egg basket",HillFlock.read().has("compost_at") and VillageFood.ready() and FieldJournal.progress("earth")==0)
	g.inventory=old
	HillFlock.collect_compost()
	HillFlock.collect_compost()
	VillageFood.gather("harvest_coop")
	check("one compost and a mixed-feed double egg basket",g.count("fertilizer")==1 and g.count("egg")==3 and FieldJournal.progress("earth")==1)
	HillFlock.water()
	HillFlock.feed("rice")
	g.advance_day()
	check("first cared night hatches a chick and the keeper retains the meat share",HillFlock.age()==1 and HillFlock.basket().get("hill_chicken",0)==1)
	g.advance_day()
	HillFlock.collect()
	HillFlock.feed("rice")
	HillFlock.water()
	check("the chick can pause between two good nights",HillFlock.age()==1)
	var saved:=g.save_game()
	g.new_game()
	var restored:=g.load_game()
	g.clock_paused=true
	g.advance_day()
	check("SQLite retains the chick, its coat and accrued care",saved and restored and HillFlock.age()==2 and HillFlock.name_of_chick()=="芝麻" and FieldJournal.progress("hatch")==1)
	for i in 5:
		HillFlock.collect()
		HillFlock.feed("rice")
		HillFlock.respond(HillFlock.cue())
		HillFlock.water()
		HillFlock.water()
		g.advance_day()
	check("full trust, drinking water and grown chick stack once",HillFlock.trust()==6 and int(HillFlock.basket().egg)==3 and FieldJournal.progress("hatch")==1,HillFlock.basket())
	HillFlock.collect()
	HillFlock.water()
	HillFlock.feed("feed_mix")
	check("water before feed gives the same bonus plus greens",int(HillFlock.basket().egg)==4)
	g.advance_day()
	g.inventory={"egg":g.STACK_MAX-1,"washi":g.STACK_MAX*(g.bag_cap-1)}
	HillFlock.collect()
	check("multi-egg overflow keeps the original partial stack untouched",VillageFood.ready() and g.count("egg")==g.STACK_MAX-1)

func _nets() -> void:
	_fresh()
	var g:=GameState
	g.inventory={"fish_crucian":2,"pond_shrimp":1,"rice":8,"feed_mix":2,"fish_lotus":1,"fish_ayu":1}
	PondNets.stock(0,"fish_ayu")
	PondNets.stock(-1,"fish_crucian")
	check("unsupported fish and missing pens cannot take inventory",g.count("fish_ayu")==1 and g.count("fish_crucian")==2 and PondNets.get_net(0).is_empty())
	PondNets.stock(0,"fish_crucian")
	PondNets.stock(0,"fish_lotus")
	PondNets.stock(1,"pond_shrimp")
	check("two pens hold independent stock",PondNets.get_net(0).fish=="fish_crucian" and PondNets.get_net(1).fish=="pond_shrimp" and g.count("fish_lotus")==1 and g.count("fish_crucian")==1)
	PondNets.clean(0)
	PondNets.feed(0,"rice")
	PondNets.feed(0,"rice")
	PondNets.feed(1,"rice")
	PondNets.harvest(0)
	g.advance_day()
	g.advance_day()
	check("feed once, early harvest denied, empty day pauses both",int(PondNets.get_net(0).days)==1 and int(PondNets.get_net(0).good)==1 and int(PondNets.get_net(1).good)==0 and g.count("rice")==6)
	PondNets.feed(0,"feed_mix")
	PondNets.clean(0)
	PondNets.clean(0)
	PondNets.feed(1,"rice")
	var saved:=g.save_game()
	g.new_game()
	var restored:=g.load_game()
	g.clock_paused=true
	PondNets.feed(1,"rice")
	g.advance_day()
	check("care on the second night survives save and reload without double consumption",saved and restored and g.count("rice")==5 and PondNets.ready(PondNets.get_net(0)) and int(PondNets.get_net(0).good)==2)
	var cargo:=g.inventory.duplicate()
	g.inventory={"washi":g.STACK_MAX*g.bag_cap}
	var fail:=PondNets.harvest(0)
	check("mature fish stay in a full net",fail.contains("背包") and PondNets.ready(PondNets.get_net(0)) and FieldJournal.progress("net")==0)
	g.inventory=cargo
	PondNets.harvest(0)
	PondNets.harvest(1)
	PondNets.harvest(0)
	check("a carefully fed net yields three and a plain net two with no invented catches",g.count("fish_crucian")==4 and g.count("pond_shrimp")==2 and FieldJournal.progress("net")==2 and int(g.fishing.landed)==0 and g.fishing.caught.is_empty())
	var diary:=DaySummary.capture()
	g.advance_day()
	check("the nightly ledger keeps aquaculture distinct from angling",diary.raised=={"fish_crucian":3,"pond_shrimp":2} and diary.fish.is_empty() and g.flags.last_day_summary.raised==diary.raised and g.daily.get("raised",{}).is_empty())
	PondNets.stock(0,"fish_lotus")
	PondNets.feed(0,"rice")
	PondNets.clean(0)
	g.advance_day()
	var poor:=int(PondNets.get_net(0).good)
	PondNets.harvest(0,true)
	PondNets.harvest(0,true)
	check("early withdrawal returns one original and does not count a harvest",poor==0 and g.count("fish_lotus")==1 and FieldJournal.progress("net")==2 and PondNets.get_net(0).is_empty())
	check("returning an immature fish does not count as raised",DaySummary.capture().raised.is_empty())
	var before:=g.inventory.duplicate()
	g.minute=g.DAY_END-31
	PondNets.stock(1,"pond_shrimp")
	HillFlock.mix("rice","carrot")
	check("late-night work cannot consume inputs",g.inventory==before and PondNets.get_net(1).is_empty())

func _fish(line: FishingSession,roll: float) -> bool:
	line.tap(roll,.5)
	line.wait_seconds=.01
	for i in 18:line.step(.05,false)
	if line.state!=FishingSession.State.BITE:return false
	line.tap()
	for n in 760:
		if line.state!=FishingSession.State.REEL:break
		line.step(.05,line.suggested_hold())
	return line.state==FishingSession.State.LANDED

func _gear() -> void:
	_fresh()
	var g:=GameState
	g.borrow_fishing_kit()
	g.inventory.merge({"komatsuna":3,"rice":6,"pond_shrimp":1},true)
	var start:=g.minute
	FieldTackle.make("komatsuna")
	FieldTackle.make("pond_shrimp")
	check("two lure recipes spend exactly two rice, vegetables and shrimp",g.count("bait_green")==5 and g.count("bait_prawn")==4 and g.count("rice")==4 and g.count("komatsuna")==2 and g.count("pond_shrimp")==0 and is_equal_approx(g.minute-start,12.))
	var morning:=FieldTackle.pool("pond_west","fishing_bait",0,7.5,"sunny")
	var noon:=FieldTackle.pool("pond_west","bait_prawn",2,12.,"rain")
	var sunset:=FieldTackle.pool("pond_west","bait_prawn",2,18.,"rain")
	var green:=FieldTackle.pool("pond_west","bait_green",1,7.5,"sunny")
	check("forecast shares the actual hours and cannot summon unavailable species",morning.size()==3 and noon.size()==1 and noon[0].id=="fish_tilapia" and sunset.size()==3)
	check("bait, depth and rain change real draw weights independently",float(sunset[1].weight)>float(morning[1].weight)*5. and float(green[2].weight)>float(morning[2].weight)*5. and float(green[1].weight)==float(morning[1].weight))
	var before:=g.inventory.duplicate()
	var cast_minute:=g.minute
	var invalid:=g.begin_fishing("pond_west",0,.5,"rice")
	var bad_method:=g.begin_fishing("pond_west",0,.5,"bait_green",8)
	check("invalid gear cannot consume rice, bait or clock",invalid.has("error") and bad_method.has("error") and g.inventory==before and g.minute==cast_minute)
	var line:=FishingSession.new("pond_west")
	line.select_bait(1)
	line.switch_method()
	line.toggle_aim()
	for i in 40:
		if absf(line.aim_position()-line.aim_target)<.012:break
		line.step(.02,false)
	check("aim can be practised freely",g.inventory==before and g.minute==cast_minute and g._fishing_ticket.is_empty())
	var landed:=_fish(line,0.)
	check("green float tackle lands tilapia, widens the target and uses ten minutes",landed and line.accuracy>.8 and line.result.fish=="fish_tilapia" and line.track_width>.424 and g.count("bait_green")==4 and g.count("fishing_bait")==10 and g.minute==cast_minute+10.0,[line.accuracy,line.track_width,line.message])
	if not landed:return
	var old_ticket:=line.ticket
	var lengths: Dictionary=g.fishing.best_cm.duplicate(true)
	var release:=line.assign(false)
	var repeat:=line.assign(true)
	check("one newly landed fish can be released once and remains in records",release.has("released") and repeat.has("error") and not g.has("fish_tilapia") and PondNets.get_net(0).is_empty() and lengths==g.fishing.best_cm and FieldJournal.progress("release")==1)
	line.select_bait(2)
	line.switch_method()
	cast_minute=g.minute
	landed=_fish(line,.55)
	check("fresh shrimp bait reaches bottom-feeding loach",landed and line.result.fish=="fish_loach" and g.minute==cast_minute+15 and g.count("bait_prawn")==3 and FieldJournal.progress("baits")==2,[line.message,line.result])
	g.cancel_fishing(old_ticket)
	var net:=line.assign(true)
	var second:=g.assign_catch(line.ticket,false)
	check("sending to a pen consumes the exact catch and expires the release offer",net.has("net") and second.has("error") and not g.has("fish_loach") and PondNets.get_net(0).get("fish","")=="fish_loach" and FieldJournal.progress("release")==1)
	line.select_bait(0)
	line.switch_method()
	landed=_fish(line,.99999)
	check("rare golden fish can be landed with standard gear",landed and line.result.fish=="fish_lotus" and int(g.fishing.landed)==3 and FieldJournal.progress("spots")==1,line.message)
	var snapshot:=g.to_dict().duplicate(true)
	g.from_dict(snapshot)
	check("loading retains inventory, never revives a landing or a cast",g.assign_catch(line.ticket,false).has("error") and g.count("fish_lotus")==1 and g._fishing_ticket.is_empty())
	line.close()
	g.inventory={"fishing_bait":1,"washi":g.STACK_MAX*(g.bag_cap-1)}
	g.minute=700.
	line=FishingSession.new("fish_river")
	landed=_fish(line,0.)
	check("spending the last bait frees the last slot for a catch",landed and not g.has("fishing_bait") and g.has("fish_crucian") and g.slots_used()==g.bag_cap)
	line.close()
	check("keeping a catch by closing the panel invalidates pending transfers",g.assign_catch(line.ticket,true).has("error") and g.count("fish_crucian")==1)

func _food() -> void:
	_fresh()
	var g:=GameState
	var missing: Array=[]
	for key: String in FishArt.FIELDS+FishArt.PADDY:
		var image:=UITheme.icon_texture(key)
		if not image or image.get_image().get_pixel(0,0).a>.1:missing.append(key)
		if not g.recipe(key).get("field",false):continue
		var recipe:=g.recipe(key)
		for item: String in recipe.inputs:g.add_item(item,recipe.inputs[item],true)
		var reason:=g.craft(key)
		if reason!="" or not MealModels.can_display(key) or not DailyLife.edible(key) or g.unit_price(key,1.)<=0:missing.append([key,reason])
		g.inventory.clear()
	var expected:=["tilapia_fire","lotus_lime","loach_pot","corn_cakes","garden_rice","paddy_rice","roast_egg"]
	check("twenty transparent symbols and seven distinct cooked table dishes",missing.is_empty() and expected.all(func(id):return g.zukan.dishes.has(id)) and g.zukan.dishes.size()==7,[missing,g.zukan.dishes.keys()])

func _migration(snapshot: Dictionary) -> void:
	var g:=GameState
	var prior:=snapshot.duplicate(true)
	for id: String in TerraceGarden.BEDS:prior.plots.erase(id)
	prior.flags.hill_hens={"feeds":2,"fed":1}
	prior.flags.erase("field_book")
	prior.flags.erase("pond_nets")
	prior.flags.erase("terraces")
	prior.day=5
	prior.minute=1424.
	prior.inventory={"rice":2}
	g.from_dict(prior)
	var legacy:=HillFlock.basket()
	HillFlock.collect()
	check("pre-garden saves gain six empty beds and retain a legacy egg basket even at night",g.plots.bed5.open and g.plots.bed5.crop=="" and int(legacy.get("hill_chicken",0))==1 and g.has("hill_chicken") and g.has("egg") and g.count("rice")==2)
	check("old saves do not silently claim tutorial rewards or start animal timers",FieldJournal.progress("starter")==0 and HillFlock.age()==-1 and PondNets.get_net(0).is_empty())

func _orders() -> void:
	_fresh()
	var g:=GameState
	g.inventory={"fish_crucian":4,"rice":9,"egg":3,"bamboo_tube":15,"banana_leaf":8,"fishing_bait":4,"pond_shrimp":2}
	var old:=g.inventory.duplicate()
	FieldOrders.deliver(0,0)
	FieldOrders.build(0)
	check("incomplete orders and locked blueprints do not take supplies",old==g.inventory)
	var coins:=g.coins
	var pay:=FieldOrders.price(1)
	var today:=FieldOrders.batch()
	FieldOrders.deliver(1,today)
	FieldOrders.deliver(2,today)
	check("only one daily order pays, recorded at the advertised rate",g.coins==coins+pay and int(g.ledger["in"])==pay and g.count("egg")==3 and FieldJournal.progress("deliveries")==1 and g.daily.sold_n=={"fish_crucian":1,"rice":1})
	var saved:=g.save_game()
	g.new_game()
	var read_ok:=g.load_game()
	g.clock_paused=true
	FieldOrders.deliver(2,today)
	g.advance_day()
	FieldOrders.deliver(1,today)
	check("reload and the following morning cannot replay a delivered basket",saved and read_ok and g.coins==coins+pay and FieldOrders.handed(1) and not FieldOrders.handed(2))
	FieldOrders.deliver(2,today)
	g.advance_day()
	g.advance_day()
	var before:=g.inventory.duplicate()
	FieldOrders.deliver(2,today)
	check("third night changes the offers and rejects stale buttons",today!=FieldOrders.batch() and not FieldOrders.handed(2) and FieldOrders.offer(2)[1].has("hill_chicken") and g.inventory==before and FieldJournal.progress("deliveries")==2)
	for goal in ["waterway","spots","baskets","net"]:FieldJournal.record(goal,3)
	var starting:=g.minute
	for i in 4:
		FieldOrders.build(i)
		FieldOrders.build(i)
	check("four permanent upgrades pay the exact cost just once",g.count("bamboo_tube")==6 and g.count("banana_leaf")==3 and g.count("fishing_bait")==2 and g.minute==starting+60)
	var line:=FishingSession.new("pond_west")
	check("crafted tackle lengthens the reaction window and widens aim",line.bite_window()>4. and line.focus_radius()>.12)
	PondNets.stock(0,"fish_crucian")
	PondNets.stock(1,"pond_shrimp")
	PondNets.clean(0)
	check("one shared screen filters both stocked nets",PondNets.washed(PondNets.get_net(1)))
	g.weather="sunny"
	TerraceGarden.seed_box()
	g.open_plots(TerraceGarden.BEDS,true)
	TerraceGarden.work("bed3","sow","seed_radish")
	g.plots.bed3.water=false
	g.daily.pipes=[10,10,12,2,10,9]
	TerraceGarden.irrigate()
	g.advance_day()
	check("after unlocking, the reservoir and hen drinker both fill overnight",HillFlock.today("water") and g.plots.bed3.water and int(g.flags.get("irrigate_on",0))==g.day)
	var old_order:=FieldOrders.batch()
	for cycle in range(old_order,old_order+10):
		var distinct: Array=[]
		g.day=cycle*3+1
		for i in 4:distinct.append(FieldOrders.offer(i)[0])
		g.day+=2
		for i in 4:
			if FieldOrders.offer(i)[0]!=distinct[i]:distinct.clear();break
		if distinct.size()!=4:
			check("consistent three-day basket batch",false,cycle)
			return
	check("thirty days of offers are stable until each third night",true)

func _circuit() -> void:
	_fresh()
	var g:=GameState
	g.borrow_fishing_kit()
	g.add_item("fishing_bait",18,true)
	var problems: Array=[]
	var week: Dictionary={}
	var wrong:=g.begin_fishing("pond_south",0.,.5,"fishing_bait",1,1.)
	if wrong.has("ticket"):g.land_fish(wrong.ticket,1.)
	var low:=g.begin_fishing("pond_south",0.,.5,"fishing_bait",0,.79)
	if low.has("ticket"):g.land_fish(low.ticket,.64)
	check("method and skill must both qualify",not WaterStamps.done() and WaterStamps.coupons()==0)
	for day in range(1,15):
		var stop:=WaterStamps.site()
		var style:=WaterStamps.method()
		if day<=7:week[stop]=style
		elif week.get(stop,-1)==style:problems.append([day,"same style"])
		if day==5:
			g.advance_day()
			continue
		g.skip_to(444.)
		var cast:=g.begin_fishing(stop,.53,.44,"fishing_bait",style,.8 if day%2 else 0.)
		if cast.has("ticket"):
			var result:=g.land_fish(cast.ticket,.1 if day%2 else .65)
			if not result.get("stamp",false):problems.append([day,"no stamp"])
			g.assign_catch(cast.ticket)
			var again:=g.begin_fishing(stop,0.,.5,"fishing_bait",style,1.)
			if again.has("ticket"):
				if g.land_fish(again.ticket,1.).get("stamp",false):problems.append([day,"twice"])
				g.assign_catch(again.ticket)
			else:problems.append(again)
		else:problems.append(cast)
		if day==7:
			check("skipping one day gives six seals and never blocks the next visit",WaterStamps.count()==6 and WaterStamps.coupons()==6,[WaterStamps.count(),WaterStamps.coupons()])
			var saved:=g.save_game()
			g.new_game()
			var reloaded:=g.load_game()
			g.clock_paused=true
			check("late redemption and the last stamped fish survive SQLite",saved and reloaded and WaterStamps.done() and WaterStamps.coupons()==6 and WaterStamps.record_at(stop).has("fish"))
		g.advance_day()
	check("two weeks of playable stops and changing techniques, per-day limits and a catch-up",problems.is_empty() and week.size()==7 and WaterStamps.count()==7 and WaterStamps.coupons()==13 and int(WaterStamps.record_at("fish_bend").times)==1,problems)
	var cap:=g.bag_cap
	g.bag_cap=g.slots_used()
	WaterStamps.redeem("bait_prawn")
	WaterStamps.redeem("rice")
	check("bad choices and a full bag keep bait vouchers available",WaterStamps.coupons()==13 and not g.has("bait_prawn"))
	g.bag_cap=cap
	for i in 14:WaterStamps.redeem("bait_green")
	check("vouchers spend once without erasing the collection",WaterStamps.count()==7 and WaterStamps.coupons()==0 and g.count("bait_green")==26)
	var line:=FishingSession.new("pond_south")
	line.tap(0.,.4)
	line.wait_seconds=.01
	for i in 18:line.step(.05,false)
	line.tap()
	for i in 200:
		if line.saved_line:break
		line.step(.05,true)
	check("all seven marks give one real rescue during a fight",line.saved_line and line.tension<.45 and line.state==FishingSession.State.REEL)
	for i in 200:
		if line.state!=FishingSession.State.REEL:break
		line.step(.05,true)
	check("keeping the line too tight afterwards still breaks it",line.state==FishingSession.State.MISSED and g._fishing_ticket.is_empty())
	line.close()

func _paddy() -> void:
	_fresh()
	var g:=GameState
	var fails: Array=[]
	for day in range(1,367):
		var data:=RicePaddy.generate(day)
		var pos:=RicePaddy.START
		var insects: Array=data.bugs.duplicate()
		var steps:=RicePaddy.solution(data)
		for dir: int in steps:
			var next:=RicePaddy.next_tile(pos,dir)
			if next<0 or next in data.rocks or absi(pos%4-next%4)+absi(pos/4-next/4)!=1:fails.append(day)
			pos=next
			insects.erase(next)
		if pos!=RicePaddy.HOME or not insects.is_empty() or steps.size()!=data.par:fails.append(day)
	check("a leap year of duck puzzles reaches the nest after getting all three insects",fails.is_empty(),fails.slice(0,3))
	g.inventory={"rice":5,"fish_crucian":1,"fish_loach":1}
	var tick:=g.minute
	RicePaddy.stock("fish_crucian")
	RicePaddy.water(2)
	RicePaddy.step(0)
	check("a fallow paddy consumes nothing",g.minute==tick and g.count("fish_crucian")==1 and not RicePaddy.planted())
	RicePaddy.plant()
	RicePaddy.plant()
	RicePaddy.stock("fish_crucian")
	g.advance_day()
	g.weather="rain"
	check("one tray uses one rice, a dry night pauses the crop and rain wets it",g.count("rice")==4 and RicePaddy.stage()==0 and RicePaddy.depth()==1 and g.count("fish_crucian")==1)
	RicePaddy.stock("fish_tilapia")
	RicePaddy.stock("fish_crucian")
	RicePaddy.stock("fish_loach")
	check("stock one compatible fish in a watered refuge",not g.has("fish_crucian") and g.has("fish_loach") and RicePaddy.state().fish=="fish_crucian")
	tick=g.minute
	RicePaddy.step(3)
	var path:=RicePaddy.solution(RicePaddy.trail())
	RicePaddy.step(path[0])
	var pos:=int(RicePaddy.trail().at)
	var saved:=g.save_game()
	g.new_game()
	var loaded:=g.load_game()
	g.clock_paused=true
	check("mid-route SQLite load retains fish, direction, target and no cost",saved and loaded and g.minute==tick and int(RicePaddy.trail().at)==pos and RicePaddy.solution(RicePaddy.trail())==path.slice(1) and RicePaddy.state().fish=="fish_crucian")
	RicePaddy.restart()
	check("restart restores the daily route and no time passes",g.minute==tick and RicePaddy.trail().at==RicePaddy.START and RicePaddy.solution(RicePaddy.trail())==path)
	for d in 3:
		RicePaddy.water(RicePaddy.WANTED[d])
		tick=g.minute
		for dir: int in RicePaddy.solution(RicePaddy.trail()):RicePaddy.step(dir)
		RicePaddy.step(3)
		RicePaddy.restart()
		if g.minute!=tick+5 or not RicePaddy.patrolled():fails.append(d)
		g.advance_day()
	check("three ideal depths, exactly one five-minute patrol per day and no repeat rewards",fails.is_empty() and RicePaddy.ripe() and RicePaddy.bundle()=={"rice":7,"fish_crucian":3,"duck_egg":2},RicePaddy.bundle())
	tick=g.minute
	g.bag_cap=g.slots_used()+1
	var old:=g.inventory.duplicate()
	RicePaddy.harvest()
	check("one missing slot holds the rice, fish and duck eggs together",g.inventory==old and g.minute==tick and RicePaddy.ripe())
	g.bag_cap=32
	RicePaddy.harvest()
	RicePaddy.harvest()
	RicePaddy.plant()
	check("rice can be milled once and never counts as rod or net catches",g.minute==tick+10 and g.count("rice")==11 and g.count("fish_crucian")==3 and g.count("duck_egg")==2 and not RicePaddy.planted() and g.fishing.landed==0 and FieldJournal.progress("net")==0 and int(g.daily.harvest_items.rice)==7 and int(g.daily.raised.duck_egg)==2)
	g.advance_day()
	RicePaddy.plant()
	for d in 3:
		RicePaddy.water(3-int(RicePaddy.WANTED[d]))
		g.advance_day()
	check("three suboptimal water levels still give rice without raising fish or ducks",RicePaddy.bundle()=={"rice":4},RicePaddy.bundle())
	g.minute=g.DAY_END-34
	RicePaddy.harvest()
	check("late work protects the finished paddy and never advances the calendar",RicePaddy.ripe())

func _planning() -> void:
	_fresh()
	var g:=GameState
	g.inventory={}
	var cold:=FieldPlanner.meal("leaf_feast")
	var identifiers: Array=[]
	for region in ["town","farm","mountain"]:
		for place: Dictionary in MapPlaces.places(region):identifiers.append(place.id)
	var missing: Array=[]
	for key: String in FieldPlanner.dishes():
		var parts:=FieldPlanner.meal(key)
		for ingredient: String in parts.missing:
			var route:=FieldPlanner.origin(ingredient)
			if route[0] not in identifiers or route[1]=="回家做菜":missing.append(ingredient)
	check("all fifteen dishes lead to registered map locations with a usable ingredient source",missing.is_empty() and FieldPlanner.dishes().size()==15,missing)
	check("hand-grabbed rice starts with six distinct ingredients and three kitchen steps",cold.missing.size()==6 and cold.steps==["bamboo_rice","lime_chicken","leaf_feast"],cold)
	g.inventory={"bamboo_rice":1,"tomato":2,"fish_loach":1,"mint":1}
	g.flags.bakery_order_active=true
	var prepared:=FieldPlanner.meal("leaf_feast")
	var soup:=FieldPlanner.meal("loach_pot")
	check("ingredients already cooked are not requested again and reserved tomatoes do not count",not prepared.missing.has("rice") and not prepared.missing.has("bamboo_tube") and prepared.minutes==cold.minutes-int(g.recipe("bamboo_rice").minutes) and soup.missing=={"tomato":1},[prepared,soup])
	FieldPlanner.pin("leaf_feast")
	var old_book:=g.to_dict().duplicate(true)
	g.from_dict(old_book)
	g.clock_paused=true
	check("saved meal reminder never spends or locks ingredients",FieldPlanner.marked()=="leaf_feast" and g.unreserved_count("bamboo_rice")==1)
	g.open_plots(["yard0","gh0","farm0","court"],true)
	g.plots.yard0.crop="tomato"
	g.plots.yard0.days=g.crop_def("tomato").days
	g.plots.gh0.crop="strawberry"
	g.plots.farm0.crop="corn"
	g.plots.farm0.water=true
	var status:=FieldPlanner.overview()
	check("today includes all districts, greenhouse, watering, ripe crop and fallow counts",status.yard.ripe==1 and status.greenhouse.dry==1 and status.farm.filled==1 and status.courtyard.free==1 and status.terrace.free==TerraceGarden.STARTER.size() and FieldPlanner.origin("tomato")[0]=="home",status)
	_fresh()
	g.inventory={"rice":1,"bamboo_tube":1}
	g.bag_cap=g.slots_used()
	var made:=g.craft("bamboo_rice")
	check("a full bag can still cook a portion when the ingredients release space",made=="" and g.inventory=={"bamboo_rice":1},[made,g.inventory])
	g.inventory={"rice":2,"bamboo_tube":2}
	g.bag_cap=g.slots_used()
	made=g.craft("bamboo_rice")
	check("no room after cooking leaves both stacks intact",made!="" and g.inventory=={"rice":2,"bamboo_tube":2},[made,g.inventory])
