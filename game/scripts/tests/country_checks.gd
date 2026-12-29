extends "res://scripts/tests/field_play_checks.gd"
## Exercise interactive chapters via the same player, key map, mouse delivery,
## inventory and SQLite saves as a normal day in Rongwan.

func exercise(runner: Node) -> void:
	var old:=GameState.to_dict().duplicate(true)
	var paused:=GameState.clock_paused
	var controls: RefCounted=load("res://scripts/tests/mountain_checks.gd").new(runner)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--country-shots="):controls.capture=arg.trim_prefix("--country-shots=")
	await run(runner,controls)
	GameState.from_dict(old)
	GameState.clock_paused=paused
	await runner.frames(3)

func check(label: String,ok: bool,why: Variant="") -> void:
	t.check("COUNTRY",label,ok,str(why))

func _scenarios() -> void:
	await _garden_round()
	await _close()
	await _derby_round()
	await _close()
	_derby_rules()
	await _chickens()
	await _close()
	_call_rules()
	await _nets()
	await _close()
	_net_rules()
	await _rotations()
	await _close()
	await _fair()
	await _close()
	_fair_rules()
	await _portraits()

func _tap(centre: Vector2) -> void:
	var motion:=InputEventMouseMotion.new()
	motion.position=centre
	motion.global_position=centre
	main.get_viewport().push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=centre
		event.global_position=centre
		main.get_viewport().push_input(event,true)
		await t.get_tree().process_frame

func _flight(surface: BeeGarden,dest: Vector2) -> bool:
	var flight:=surface.trip
	await _tap(surface.get_global_rect().position+dest)
	if flight.aim.distance_to(dest)>1.:return false
	for n in 480:
		if flight.bee.distance_to(dest)<1. and flight.stay>=PollenTrip.HOLD:return true
		await t.get_tree().process_frame
	return false

func _garden_round() -> void:
	GameState.open_plots(TerraceGarden.BEDS,true) # expanded garden fixture
	var g:=GameState
	var pos:=TerraceGarden.position(0)+Vector3.BACK*1.27
	await probe.move_to(pos)
	if not await _press("plot_bed0") or not await _opened("beds"):return
	await _mouse("Starter")
	await _mouse("Layout")
	await _mouse("Set_komatsuna")
	await _button("FillPlan")
	var draft:=book.plan.duplicate()
	var gain:=GardenPlan.preview(draft)
	check("suggest keeps my first bed, fits the tin and finds the two leaf-root pairs",draft.size()==6 and draft.get("bed0")=="komatsuna" and gain.pair.size()>=4 and GardenPlan.check(draft)=="",[draft,gain])
	await _page("01_plan")
	if draft.size()!=6:return
	await probe.key(KEY_1)
	await _mouse("Set_carrot")
	check("a full drawing can still exchange two seed packets",book.plan.bed0=="carrot" and GardenPlan.counts(book.plan)==GardenPlan.counts(draft) and g.count("seed_carrot")==2)
	await _button("ResetPlan")
	await _button("Set_komatsuna")
	await _button("FillPlan")
	await _mouse("RememberPlan")
	await _button("ResetPlan")
	await _mouse("RecallPlan")
	check("a drawing alone plants nothing and can be reopened",book.plan==draft and g.count("seed_carrot")==2 and g.plots.bed0.crop=="")
	var now:=g.minute
	var bag:=g.inventory.duplicate()
	GardenPlan.seed(Vector3.ZERO,draft)
	GardenPlan.seed(pos,{"bed0":"carrot","bed1":"carrot","bed2":"carrot"})
	GardenPlan.seed(pos,{"bed1":"strawberry"})
	GardenPlan.seed(pos,{"plot1":"komatsuna"})
	check("lack of stock, wrong site, greenhouse seed and non-garden land reject the entire batch",g.minute==now and g.inventory==bag and g.plots.bed0.crop=="" and g.plots.bed1.crop=="")
	g.minute=1435.
	GardenPlan.seed(pos,draft)
	check("an unfinished batch cannot silently roll into the next day",g.minute==1435. and g.inventory==bag)
	g.minute=now
	await _mouse("SowPlan")
	GardenPlan.seed(pos,draft)
	check("confirmed batch spends each packet and three minutes per bed only once",is_equal_approx(g.minute,now+18) and g.count("seed_carrot")==0 and FieldJournal.progress("planned_beds")==6 and GardenPlan.recall().is_empty(),[g.minute,now])
	var dry:=PollenTrip.new()
	check("no flowers before watering",dry.candidates.is_empty())
	await probe.key(KEY_E)
	var solution:=_solve(TerraceGarden.channels())
	for i in solution.size():
		for turn in int(solution[i]):await probe.key(KEY_1+i)
	await _mouse("Flood")
	await probe.key(KEY_Q)
	now=g.minute
	await _mouse("Bees")
	var area:=book.find_child("BeeGarden",true,false) as BeeGarden
	check("after irrigation the same beds receive a visit",area!=null and book.trip.candidates.size()==6)
	if not area:return
	var run:=book.trip
	await probe.key(KEY_D)
	check("steering the bee does not move the farmer",run.bee.x>PollenTrip.START.x and main.player.global_position.distance_to(pos)<.2)
	await _button("ResetPollen")
	area=book.find_child("BeeGarden",true,false) as BeeGarden
	run=book.trip
	var landed:=true
	for i in 6:
		var flower:=PollenTrip.BLUE if i%2==0 else PollenTrip.GOLD
		if not await _flight(area,flower) or not await _flight(area,PollenTrip.centre(i)):
			landed=false
			break
		if i==1:await _page("02_flight")
	check("pointer flies through intervening flowers to six deliberate destinations",landed and run.complete() and run.stamps.get("bed0")=="blue" and run.stamps.get("bed1")=="gold",[run.bee,run.aim,run.stay,run.stamps])
	if not landed:return
	await _page("03_stamps")
	run.finish(Vector3.ZERO)
	g.plots.bed1.water=false
	run.finish(pos)
	g.plots.bed1.water=true
	check("leaving or changing a plot cancels the entire unconfirmed flight",not run.settled and g.minute==now and not TerraceGarden.get_info("bed0").has("pollen"))
	await _mouse("CommitPollen")
	run.finish(pos)
	check("committed pollen cannot be applied twice",run.settled and g.minute==now+12 and PollenTrip.new().candidates.is_empty() and int(g.flags.get("bee_best",0))>0 and FieldJournal.progress("pollinated")==6)
	await _page("04_pollinated")
	await _close()
	var stored:=g.save_game()
	g.new_game()
	var loaded:=g.load_game()
	g.clock_paused=true
	check("arrangement and both flower effects survive SQLite",stored and loaded and g.flags.get("bed_pattern")==draft and TerraceGarden.get_info("bed0").get("pollen")=="blue" and TerraceGarden.get_info("bed1").get("pollen")=="gold")
	for day in 5:
		if g.plot_state("bed0")=="ripe" and g.plot_state("bed1")=="ripe":break
		for id: String in TerraceGarden.BEDS:TerraceGarden.work(id,"water")
		g.advance_day()
	await t.frames(6)
	var expected:=int(g.crop_def(draft.bed1).get("yield",1))+1+int(TerraceGarden.get_info("bed1").get("border",false))
	var actual:=g.harvest("bed1")
	var other:=g.harvest("bed0")
	check("gold stacks with a neighbour bonus, blue stores one seed without an inventory slot",actual.get("n",0)==expected and not other.is_empty() and GardenPlan.saved("komatsuna")==1 and FieldJournal.progress("bee_seed")==1,[expected,actual,other])
	g.harvest("bed0")
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _mouse("Layout")
	await _mouse("RecallPlan")
	await _page("05_seed_tin")
	check("a saved layout filters to empty beds and reports a seed shortage",book.plan.size()==2 and GardenPlan.check(book.plan)!="" and GardenPlan.saved("komatsuna")==1,book.plan)
	g.add_item("seed_komatsuna",1,true)
	GardenPlan.seed(pos,{"bed0":"komatsuna"})
	check("a fresh crop consumes the tin first and inherits no pollen",g.count("seed_komatsuna")==1 and GardenPlan.saved("komatsuna")==0 and not TerraceGarden.get_info("bed0").has("pollen"))
	await _close()

func _morning() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.minute=439.
	g.weather="sunny"
	g.bag_cap=32

func _derby_round() -> void:
	_morning()
	var g:=GameState
	await probe.move_to(Vector3(-31.3,0,-62.))
	await probe.key(KEY_G)
	if not await _opened("angling"):return
	await _page("06_bank")
	await _mouse("Scorecard")
	await _page("07_rules")
	await _close()
	if not await _press("pond_west"):return
	var panel: FishingPanel=main.ui.fishing_panel
	if not panel:return
	panel.set_process(false)
	var s:=panel.session
	var before:=g.minute
	var bait:=g.count("fishing_bait")
	await probe.key(KEY_V)
	check("V opens the west bank with all three active morning schools",s.derby!=null and s.derby.schools.size()==3 and panel.chart.visible and not panel.gear.visible)
	if not s.derby:return
	probe.input(KEY_A,true)
	await t.frames(2)
	for i in 5:panel._process(.05)
	probe.input(KEY_A,false)
	await t.frames(3)
	check("the arrow cursor follows keyboard input and the fisher stays on shore",s.derby.cursor.x<290 and main.player.global_position.distance_to(Vector3(-31.3,0,-62.))<.25)
	await probe.key(KEY_V)
	check("cancelling a preview consumes neither ticket nor bait",s.derby==null and FishDerby.entries(s.spot).is_empty() and g.count("fishing_bait")==bait and g.minute==before)
	await _tap(panel.derby.get_global_rect().get_center())
	await t.frames(4)
	check("the competition button is reachable by pointer",s.derby!=null and panel.chart.is_visible_in_tree())
	if not s.derby:return
	var corner:=panel.card.get_global_rect()
	check("water chart fits the tackle card",corner.grow(1).encloses(panel.chart.get_global_rect()) and Rect2(Vector2.ZERO,main.ui.root.size).grow(1).encloses(corner),corner)
	await probe.frame("08_school")
	var chosen:=s.derby.schools[2]
	var hit:=s.derby.centre(2,FishDerby.FLIGHT)
	await _tap(panel.chart.global_position+hit)
	check("a click casts at the forecast splash, debiting one bait and twelve minutes",s.state==FishingSession.State.CAST and s.accuracy>.99 and g.count("fishing_bait")==bait-1 and g.minute==before+12. and FishDerby.entries(s.spot).size()==1 and s.splash.x>.05,[s.state,s.accuracy,s.splash])
	if s.state!=FishingSession.State.CAST:return
	for i in 8:panel._process(.04)
	# The rod and ripples update after SkeletonModifier3D applies the grip.
	# Wait here even when the optional screenshot pass is disabled.
	await t.frames(5)
	check("airborne float does not create a moving ring above the water",panel.scene_view.bobber.visible and not panel.scene_view.ring.visible and panel.scene_view.bobber.global_position.y>VillageFood.WATER_Y+.5)
	await probe.frame("09_throw")
	for i in 12:panel._process(.05)
	await t.frames(5)
	await probe.frame("10_ripples")
	var ring:=panel.scene_view.ring
	check("float rings and splashes use pond elevation even away from the neutral hook",ring.visible and absf(ring.global_position.y-VillageFood.WATER_Y-.018)<.002 and ring.global_position.distance_to(panel.scene_view.hook)>.07,[ring.visible,ring.global_position])
	for i in 105:
		if s.state!=FishingSession.State.WAIT:break
		panel._process(.05)
	panel._process(.07)
	await t.frames(5)
	var drops:=0
	for drop: MeshInstance3D in panel.scene_view._droplets:
		if drop.visible and drop.global_position.y>ring.global_position.y and drop.global_position.distance_to(ring.global_position)<.35:drops+=1
	check("bite sprays all eight droplets over the chosen landing",drops==8,drops)
	await probe.key(KEY_E)
	for j in 720:
		if s.state!=FishingSession.State.REEL:break
		panel._held=s.suggested_hold()
		panel._process(.05)
		if j==40:await probe.frame("11_tension")
	panel._held=false
	check("timed cast actually lands the desired species after a live reel",s.state==FishingSession.State.LANDED and s.result.get("fish")==chosen and s.scorecard.get("points",0)>60,[s.state,s.result])
	if s.state!=FishingSession.State.LANDED:return
	await probe.frame("12_points")
	var subtotal:=FishDerby.total(s.spot)
	await probe.key(KEY_F)
	await probe.key(KEY_F)
	check("release never re-scores the same fish",s.assigned and FishDerby.total(s.spot)==subtotal and g.count(chosen)==0)
	await _close()
	var stored:=g.save_game()
	g.new_game()
	var loaded:=g.load_game()
	g.clock_paused=true
	check("SQLite resumes today at the second cast, with no live fish to release",stored and loaded and FishDerby.total("pond_west")==subtotal and FishDerby.entries("pond_west").size()==1 and g.assign_catch(s.ticket).has("error"))
	await probe.move_to(Vector3(-31.3,0,-62.))
	if not await _press("pond_west"):return
	panel=main.ui.fishing_panel
	if not panel:return
	panel.set_process(false)
	s=panel.session
	for i in [0,1]:
		await probe.key(KEY_C)
		await probe.key(KEY_V)
		if not s.derby:
			check("reopened competition",false)
			return
		var target:=s.derby.schools[i]
		s.derby.move_to(s.derby.centre(i,FishDerby.FLIGHT))
		await probe.key(KEY_SPACE)
		var hooked:=await _land(panel)
		check("space and manual reel at depth %d"%s.method,hooked and s.result.get("fish")==target and s.scorecard.get("turn",0)==i+2,[s.result,target])
	await probe.frame("13_medal")
	check("a medal saves a scorecard and grants one coupon",FishDerby.best(s.spot)>=150 and FishDerby.best(s.spot)==FishDerby.total(s.spot) and FishDerby.honours()==1 and FieldJournal.progress("derby_coupons")==1,s.scorecard)
	await probe.key(KEY_V)
	check("a fourth competition cast is blocked without blocking normal fishing",s.derby==null and panel.derby.disabled and panel.gear.visible and s.cast_error!="")
	await probe.key(KEY_R)
	await probe.key(KEY_E)
	check("regular targeting still casts after a contest",s.state==FishingSession.State.CAST and FishDerby.entries(s.spot).size()==3 and s.splash==Vector2.ZERO)
	await _close()
	await probe.key(KEY_G)
	if not await _opened("angling"):return
	await _mouse("Scorecard")
	await _page("14_card")
	await _mouse("ToCoupons")
	await _button("Exchange_bait_prawn")
	check("earned derby coupon can actually be exchanged",g.count("bait_prawn")==2 and WaterStamps.coupons()==0)
	await _close()

func _derby_rules() -> void:
	_morning()
	var g:=GameState
	g.borrow_fishing_kit()
	var s:=FishingSession.new("pond_west")
	var before:=g.minute
	s.toggle_derby()
	g.remove_item("fishing_bait",g.count("fishing_bait"))
	s.tap()
	check("no bait cannot burn a contest slot",s.cast_error!="" and FishDerby.entries(s.spot).is_empty() and g.minute==before)
	g.add_item("fishing_bait",12,true)
	g.minute=721.
	s.tap()
	check("a stale early school cannot create a noon lotus fish",s.cast_error!="" and FishDerby.entries(s.spot).is_empty() and g.minute==721.)
	s.toggle_derby()
	s.toggle_derby()
	if not s.derby:return
	check("midday excludes both dawn species",s.derby.schools==["fish_tilapia"])
	s.derby.move_to(Vector2(12,12))
	s.tap()
	check("outside the school uses the regular draw",s.state==FishingSession.State.CAST and s.accuracy==0.)
	for i in 220:s.step(.05,false)
	check("a missed bite is one and only one zero",s.state==FishingSession.State.MISSED and FishDerby.entries(s.spot).size()==1 and s.scorecard.get("points",-1)==0)
	s.toggle_derby()
	s.tap()
	s.close()
	s.close()
	check("leaving with a line out costs one turn, independent of other sites",FishDerby.entries(s.spot).size()==2 and FishDerby.entries("pond_east").is_empty() and not g.land_fish(s.ticket,1.).has("fish"))
	var okay:=true
	for site: String in ["pond_east","pond_south"]:
		for i in 3:
			var round_:=FishDerby.new(site,"fishing_bait",0)
			round_.move_to(round_.centre(0,FishDerby.FLIGHT))
			var ticket:=g.begin_fishing(site,0.,.92,"fishing_bait",0,0.,round_)
			if ticket.has("error"):
				okay=false
				continue
			var caught:=g.land_fish(ticket.ticket,.94)
			if not caught.has("derby") or not g.land_fish(ticket.ticket,.99).has("error"):okay=false
	check("two gold sites share the single daily award, with no second settlement",okay and FishDerby.honours()==2 and FieldJournal.progress("derby_coupons")==1 and FieldJournal.progress("derby_gold")==2)
	g.advance_day()
	check("tomorrow reopens draws and preserves personal records",FishDerby.entries("pond_south").is_empty() and FishDerby.best("pond_east")>=250 and FishDerby.honours()==2 and not g.daily.has("derby_prize"))

func _overlay_fits(view: Control) -> bool:
	var bounds:=Rect2(Vector2.ZERO,main.ui.root.size).grow(.5)
	for node in view.get_children():
		if not node is Control or not node.visible:continue
		if not bounds.encloses(node.get_global_rect()):return false
		for other in view.get_children():
			if other==node or not other is Control or not other.visible:continue
			if node.get_global_rect().intersects(other.get_global_rect()):return false
	return true

func _chickens() -> void:
	_morning()
	var g:=GameState
	var yard: VillageOrchard=main.world.harvest
	var audible:=true
	for i in 4:
		var clip:=Audio.stream("sfx/fx_hen_%d.wav"%i)
		if clip==null or clip.get_length()<=.1 or clip.get_length()>=FlockCall.CUE:audible=false
	check("the four isolated calls each fit inside their visual cue",audible)
	var at:=CloudTrail.at(27.44,100.16)
	await probe.move_to(at)
	if not await _press("hen_board") or not await _opened("hens"):return
	await _page("20_coop")
	await _mouse("ToPasture")
	var button:=book.find_child("Pasture0",true,false) as Button
	check("water is needed before taking out the flock",button!=null and button.disabled)
	await _button("LeavePaths")
	await _mouse("Drink")
	await _mouse("ToPasture")
	await _page("21_paths")
	var camera: Camera3D=main.get_viewport().get_camera_3d()
	var now:=g.minute
	var bag:=g.inventory.duplicate()
	await _mouse("Pasture0")
	var view:=main.ui.modal_layer.find_child("FlockView",true,false) as FlockView
	check("field camera looks at the three existing birds and keeps the modal lock",view!=null and view.lens.current and view.game.count==3 and view.birds==yard.hens and main.ui.modal=="fields" and g.input_locked())
	if not view:return
	await probe.key(KEY_E)
	await probe.key(KEY_ESCAPE)
	check("escape during a call returns to the same journal and restores camera",camera.current and g.minute==now and g.inventory==bag and book.pane.visible and yard.whistle==null and main.ui.dim.visible)
	await _mouse("Pasture1")
	view=main.ui.modal_layer.find_child("FlockView",true,false) as FlockView
	if not view:return
	view.set_process(false)
	var run:=view.game
	await t.frames(50)
	view._process(0.)
	await probe.frame("22_wait")
	check("all three names, score and controls stay apart",_overlay_fits(view))
	await _tap(view.action.get_global_rect().get_center())
	for i in 12:view._process(.05)
	check("the call highlights exactly the first bird from a stable four-call pattern",run.lit==run.sequence[0] and run.sequence.size()==4 and run.sequence==FlockCall.new(1).sequence)
	await probe.frame("23_call")
	for i in 120:view._process(.05)
	await probe.key(KEY_1+(run.sequence[0]+1)%3)
	check("a wrong response has a free retry",run.phase==FlockCall.Phase.AGAIN and g.minute==now and g.inventory==bag and not g.daily.has("pasture"))
	await probe.frame("24_again")
	await probe.key(KEY_R)
	await probe.key(KEY_SPACE)
	for i in 180:view._process(.05)
	check("slow replay of the same sequence goes back to answer mode",view.speed<1. and run.phase==FlockCall.Phase.ANSWER and run.replays==1)
	await _tap(view.positions[run.sequence[0]])
	await _tap(view.labels[run.sequence[1]].get_global_rect().get_center())
	check("the body and the label are both clickable",run.answered==2,run.answered)
	for i in range(2,run.sequence.size()):await probe.key(KEY_1+run.sequence[i])
	await t.frames(60)
	view._process(0.)
	await probe.frame("25_return")
	check("correct answers gather the flock without touching inventory",run.phase==FlockCall.Phase.HOME and g.inventory==bag and not g.daily.has("pasture") and _overlay_fits(view),[run.phase,run.answered])
	var bait:=g.count("fishing_bait")
	await probe.key(KEY_E)
	run.finish(at)
	check("collecting returns control with one prize, one route advance and exactly six minutes",g.count("fishing_bait")==bait+3 and g.minute==now+6 and FlockCall.rank(1)==1 and FieldJournal.progress("first_whistle")==0 and yard.whistle==null and camera.current)
	await _close()
	g.add_item("rice",4,true)
	g.add_item("banana_leaf",1,true)
	g.add_item("egg",1,true)
	HillFlock.feed("rice")
	HillFlock.nest(2)
	g.advance_day()
	HillFlock.collect()
	HillFlock.feed("rice")
	HillFlock.water()
	g.advance_day()
	await t.frames(4)
	await probe.key(KEY_G)
	if not await _opened("hens"):return
	await _button("Drink")
	await _button("ToPasture")
	await _button("Pasture2")
	view=main.ui.modal_layer.find_child("FlockView",true,false) as FlockView
	check("a raised chick joins her family as a fourth, named adult with better yields",view!=null and view.game.count==4 and view.birds.back()==yard.pullet and view.game.sequence.has(3) and view.game.sequence.size()==6 and FlockCall.find(2).fertilizer==2 and FlockCall.name_of(3)=="梨花")
	if not view:return
	await t.frames(56)
	await probe.frame("26_family")
	check("adult labels still fit the field camera",_overlay_fits(view))
	await probe.key(KEY_G)
	check("G releases all field locks and removes the special camera",main.ui.modal=="" and not g.input_locked() and camera.current and yard.whistle==null)
	await t.frames(12)

func _call_rules() -> void:
	_morning()
	var pos:=CloudTrail.at(27.44,100.16)
	var g:=GameState
	HillFlock.water()
	var perfect:=true
	var last:=FlockCall.new(0)
	for i in 3:
		var trial:=FlockCall.new(0)
		trial.listen()
		for j in 56:trial.step(.1)
		for id in trial.sequence:trial.answer(id)
		perfect=perfect and trial.phase==FlockCall.Phase.HOME and FlockCall.find(0).values()==[1]
		var count:=FieldJournal.progress("flock_calls")
		trial.finish(Vector3.ZERO)
		last.finish(pos)
		perfect=perfect and FieldJournal.progress("flock_calls")==count
		trial.finish(pos)
		last=trial
		perfect=perfect and FlockCall.blocked(2,pos)!=""
		g.advance_day()
		HillFlock.water()
	check("three perfect days master a path and only one route per day can be spent",perfect and FieldJournal.progress("first_whistle")==3 and FlockCall.find(0).values()==[2])
	var stored:=g.save_game()
	g.new_game()
	check("route mastery saves across SQLite",stored and g.load_game() and FlockCall.rank(0)==3)
	g.clock_paused=true

func _play_swim(label: String) -> bool:
	var view:=main.ui.modal_layer.find_child("PondView",true,false) as PondView
	if not view:return false
	view.set_process(false)
	var game:=view.game
	var mesh: Node3D=view.nursery.schools[game.index].get_child(0)
	await t.frames(5)
	check("the active view owns the pen and keeps its controls separate "+label,view.lens.current and view.nursery.guide==game and _overlay_fits(view))
	probe.input(KEY_LEFT,true)
	await t.frames(3)
	for i in 5:view._process(.02)
	probe.input(KEY_LEFT,false)
	await t.frames(3)
	check("directional input steers the live leader "+label,game.pos.x<0. and game.keys.is_empty(),[game.pos,game.keys])
	for n in 4:
		await _tap(view.screen(game.trail[n]))
		if game.aim.distance_to(game.trail[n])>.012 or game.stops>n:return false
		for j in 100:
			if game.stops>n:break
			view._process(.04)
			if j==8 and n==1:
				await probe.frame(label+"a_leader")
				break
		for j in 100:
			if game.stops>n:break
			view._process(.04)
		if game.stops!=n+1:return false
	await t.frames(6)
	check("waypoints require the physical fish to arrive "+label,game.complete() and game.clock>2. and Vector2(mesh.position.x,mesh.position.z).distance_to(game.pos)<.08,[mesh.position,game.pos,game.clock])
	await probe.frame(label+"b_loop")
	var before:=GameState.minute
	await _tap(view.finish.get_global_rect().get_center())
	await t.frames(5)
	game.finish(book.location())
	var stock:=PondNets.get_net(game.index)
	check("one swim per fed pen and day, no lingering close-up camera "+label,game.spent and PondNets.guided(stock) and GameState.minute==before+4 and PondGuide.blocked(game.index,book.location())!="" and book.pane.visible)
	return game.spent

func _nets() -> void:
	_morning()
	var g:=GameState
	var c: Camera3D=main.get_viewport().get_camera_3d()
	var pen: PondNursery=main.world.harvest.get_node("Nursery")
	g.add_item("fish_crucian",1,true)
	g.add_item("pond_shrimp",1,true)
	g.add_item("rice",7,true)
	g.add_item("komatsuna",3,true)
	var fish_before:=g.count("fish_crucian")
	var caught:=int(g.fishing.landed)
	await probe.move_to(Vector3(-13.,0,-77.29))
	if not await _press("net_board") or not await _opened("pens"):return
	await _button("Stock_fish_crucian")
	await _button("Toss_rice")
	await _button("Wash")
	await _page("31_rice")
	var before:=g.minute
	await _mouse("GuideSwim")
	await probe.key(KEY_ESCAPE)
	check("aborted swim cannot use time or mark a visit",c.current and g.minute==before and not PondNets.guided(PondNets.get_net(0)) and pen.guide==null)
	await _mouse("GuideSwim")
	var first:=await _play_swim("32")
	check("first complete route entered from the west pen",first)
	if not first:return
	await probe.key(KEY_2)
	await _button("Stock_pond_shrimp")
	await _button("Toss_rice")
	await _button("GuideSwim")
	check("east prawns have their own route and record",await _play_swim("33") and PondGuide.best("pond_shrimp")>0)
	await _close()
	g.advance_day()
	await t.frames(3)
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _button("Toss_komatsuna")
	await _button("Wash")
	await _button("GuideSwim")
	check("second day accumulates another completed trip",await _play_swim("34") and FieldJournal.progress("swims")==3)
	await _close()
	g.advance_day()
	await t.frames(5)
	var stock:=PondNets.get_net(0)
	check("the harvested count matches the four real swimmers",PondNets.ready(stock) and PondNets.amount(stock)==4 and pen.schools[0].get_child_count()==4 and pen.pennants[0].visible and not pen.pennants[1].visible)
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _page("35_mature")
	await _mouse("Retain_plenty")
	stock=PondNets.get_net(0)
	check("one parent retained, three in bag and none added to fishing stats",g.count("fish_crucian")==fish_before+2 and stock.get("breed")=="plenty" and PondNets.generation(stock)==2 and not PondNets.fed(stock) and g.daily.get("raised",{}).get("fish_crucian")==3 and g.fishing.landed==caught,[stock,g.daily.get("raised")])
	await _page("36_second")
	await _button("Toss_komatsuna")
	await _button("Wash")
	await _button("GuideSwim")
	check("lettered controls stay bound to the new generation",await _play_swim("37"))
	await _close()
	g.advance_day()
	var save:=g.save_game()
	g.new_game()
	var load_ok:=g.load_game()
	g.clock_paused=true
	stock=PondNets.get_net(0)
	check("the parent, diet, personal record and visits survive reload",save and load_ok and stock.get("diet",[])==["komatsuna"] and PondNets.generation(stock)==2 and int(stock.get("visits",0))==1 and PondGuide.best("fish_crucian")>0 and PondNets.best("fish_crucian").get("yield",0)==4)
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _button("Toss_rice")
	await _button("Wash")
	await _button("GuideSwim")
	check("fry grow into a full school after daily guidance",await _play_swim("38"))
	await _close()
	g.advance_day()
	await t.frames(6)
	stock=PondNets.get_net(0)
	check("two distinct liked feeds, care and guidance produce five",PondNets.ready(stock) and PondNets.amount(stock)==5 and pen.schools[0].get_child_count()==5 and pen.schools[0].get_children().all(func(f):return f.visible))
	await _view("39_swimmers",Vector3(-14.3,3.48,-74.24),Vector3(-14.7,.12,-71.15),42.)
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _page("40_full")
	await _mouse("Retain_early")
	stock=PondNets.get_net(0)
	check("a fast third generation can mature in one night",stock.get("breed")=="early" and PondNets.nights(stock)==1 and PondNets.generation(stock)==3 and g.count("fish_crucian")==fish_before+6)
	await _button("Toss_rice")
	await _mouse("NetAlbum")
	await _page("41_album")
	await _close()
	g.advance_day()
	PondNets.harvest(0)
	check("raising never inflates the angling records",PondNets.get_net(0).is_empty() and PondNets.best("fish_crucian").get("generation")==3 and g.fishing.landed==caught and g.count("fish_crucian")==fish_before+8)

func _net_rules() -> void:
	_morning()
	var g:=GameState
	var pos:=Vector3(-13.,0,-77.29)
	g.add_item("fish_lotus",1,true)
	g.add_item("corn",4,true)
	PondNets.stock(0,"fish_lotus")
	var dry:=PondGuide.blocked(0,pos)
	PondNets.feed(0,"corn")
	var stale:=PondGuide.new(0)
	for stop in stale.trail:
		stale.lead(stop)
		for i in 48:stale.step(.073)
	PondNets.harvest(0,true)
	PondNets.stock(0,"fish_lotus")
	PondNets.feed(0,"corn")
	stale.finish(pos)
	check("unfed or withdrawn fish cannot give credit to another generation",dry!="" and not stale.spent and not PondNets.guided(PondNets.get_net(0)) and stale.complete())
	for night in 3:
		PondNets.feed(0,"corn")
		g.advance_day()
	var old:=PondNets.get_net(0).duplicate(true)
	var bag:=g.inventory.duplicate()
	var now:=g.minute
	g.bag_cap=g.slots_used()
	var response:=PondNets.harvest(0,false,"plenty")
	g.bag_cap=30
	PondNets.harvest(0,false,"bad")
	PondNets.harvest(0,true,"early")
	check("no partial harvest or phantom parent on full bag or malformed requests","背包" in response and g.inventory==bag and PondNets.get_net(0)==old and g.minute==now and FieldJournal.progress("kept_stock")==0,response)
	g.minute=g.DAY_END-34
	PondNets.harvest(0,false,"early")
	check("not enough time to retain does not block a short regular harvest",PondNets.get_net(0)==old and "起网" in PondNets.harvest(0) and g.count("fish_lotus")==2)
	var consistent:=true
	for id: String in PondNets.SPECIES:
		var legacy:={"fish":id,"days":PondNets.needed(id),"good":2}
		var fast: Dictionary=legacy.duplicate()
		fast.breed="early"
		var mixed: Dictionary=legacy.duplicate()
		mixed.breed="plenty"
		mixed.diet=PondNets.SPECIES[id][1]
		consistent=consistent and PondNets.ready(legacy) and PondNets.generation(legacy)==1 and PondNets.amount(legacy)==3 and PondNets.nights(fast)==PondNets.nights(legacy)-1 and PondNets.amount(mixed)==4
	check("all six species retain old rows and support both rearing choices",consistent)

func _rotations() -> void:
	_morning()
	GameState.open_plots(TerraceGarden.BEDS,true) # expanded garden fixture
	var g:=GameState
	var pos:=TerraceGarden.position(0)+Vector3.BACK*1.27
	var plan:={"bed0":"tomato","bed1":"cucumber","bed2":"eggplant"}
	for id: String in plan.values():g.add_item("seed_"+id,1,true)
	GardenPlan.seed(pos,plan)
	g.add_item("fertilizer",1,true)
	g.add_item("bamboo_tube",1,true)
	TerraceGarden.work("bed0","water")
	TerraceGarden.work("bed0","fert")
	TerraceGarden.work("bed0","tube")
	var run:=PollenTrip.new()
	run.stamps.bed0="blue"
	run.finish(pos)
	await probe.move_to(pos)
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _page("51_seedlings")
	await _mouse("SwapCrop")
	var xp:=g.farm_xp
	await _mouse("Tray0")
	await _page("52_park")
	var parked:=GardenStore.tray(0)
	check("a parked seedling carries its earned care, but the tube stays with the soil",parked.get("boost",false) and parked.get("fert",false) and parked.get("pollen")=="blue" and g.plots.bed0.crop=="" and not TerraceGarden.get_info("bed0").has("pollen") and TerraceGarden.get_info("bed0").has("stored"),parked)
	await probe.key(KEY_2)
	await _mouse("Tray0")
	check("same-day swap moves the watered root and gives no duplicate sowing XP",g.plots.bed1.crop=="tomato" and g.plots.bed1.water and GardenStore.tray(0).get("crop")=="cucumber" and g.farm_xp==xp and TerraceGarden.get_info("bed1").get("pollen")=="blue")
	await _button("Tray1")
	await _close()
	g.advance_day()
	var save:=g.save_game()
	g.new_game()
	var ok:=g.load_game()
	g.clock_paused=true
	g.weather="sunny"
	check("no growth, stale water, or lost pollen on a saved tray",ok and save and GardenStore.tray(1).get("pollen")=="blue" and GardenStore.tray(1).get("days",-1)==0 and GardenStore.tray(1).get("wet_day",-1)!=g.day)
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _button("SwapCrop")
	await _button("Tray1")
	await probe.key(KEY_2)
	await _button("Tray0")
	check("two trays restore to two different beds without duplication",not g.plots.bed0.water and g.plots.bed0.crop=="tomato" and g.plots.bed1.crop=="cucumber" and GardenStore.tray(0).is_empty() and GardenStore.tray(1).is_empty())
	await _close()
	for n in 5:
		for id: String in plan:TerraceGarden.work(id,"water")
		g.advance_day()
	await t.frames(4)
	var due:=GardenStore.ripe()
	var before:=g.minute
	var snapshot:=g.inventory.duplicate()
	g.bag_cap=g.slots_used()+1
	GardenStore.collect(pos,due,true)
	check("not enough space leaves the entire harvest, seed rewards and clock untouched",due.size()==3 and due==GardenStore.ripe() and g.inventory==snapshot and g.minute==before and GardenPlan.saved("tomato")==0)
	g.bag_cap=32
	GardenStore.move(pos,"bed1",0)
	GardenStore.collect(pos,["bed1","bed1"],true)
	GardenStore.collect(Vector3.ZERO,due,true)
	GardenStore.collect(pos,["bed1","bed4"],true)
	check("ripe plants cannot be parked and invalid selections cannot harvest any roots",due==GardenStore.ripe() and GardenStore.tray(0).is_empty() and g.minute==before)
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _mouse("ReadyBatch")
	await probe.key(KEY_2)
	await _page("53_pick")
	await _mouse("LiftRoots")
	check("lifting only the selected crop roots leaves two empty beds and one unpicked plant",g.plot_state("bed0")=="tilled" and g.plot_state("bed2")=="tilled" and g.plot_state("bed1")=="ripe" and GardenPlan.saved("tomato")==2 and GardenPlan.saved("eggplant")==1 and g.minute==before+6.,[book.picking,g.minute,before])
	await _mouse("GatherRipe")
	check("ordinary group picking keeps cucumber roots regrowing",g.plots.bed1.crop=="cucumber" and g.plots.bed1.regrown and GardenPlan.saved("cucumber")==0 and g.minute==before+9.)
	await _mouse("ToTin")
	await _page("54_tin")
	g.bag_cap=g.slots_used()
	GardenStore.withdraw("tomato")
	check("no seed is lost when the bag is full",GardenPlan.saved("tomato")==2)
	g.bag_cap=32
	await _mouse("Take_tomato")
	check("a loose tin packet can go to the house or river farm",g.count("seed_tomato")==1 and GardenPlan.saved("tomato")==1)
	await _close()
	_morning()
	for id in ["bed0","bed1"]:
		g.add_item("seed_carrot",1,true)
		TerraceGarden.work(id,"sow","seed_carrot")
		g.plots[id].days=6
	g.farm_xp=int(g.LEVELS[7])-1
	var base:=int(g.crop_def("carrot").yield)
	g.add_item("carrot",g.STACK_MAX-2*base,true)
	g.bag_cap=g.slots_used()
	check("preflight includes the level-eight bonus even when XP crosses mid-batch","背包" in GardenStore.check(pos,["bed0","bed1"]) and int(GardenStore.forecast(["bed0","bed1"]).room.carrot)==base*2+1)

func _fair() -> void:
	_morning()
	GameState.open_plots(TerraceGarden.BEDS,true) # expanded garden fixture
	var g:=GameState
	var at:=Vector3(14.16,0,-38.10)
	var allotment:=TerraceGarden.position(0)
	g.add_item("komatsuna",2,true)
	g.add_item("egg",1,true)
	g.add_item("feed_mix",3,true)
	g.add_item("banana_leaf",1,true)
	g.add_item("fertilizer",1,true)
	g.borrow_fishing_kit()
	var wrong:=["komatsuna","fish_crucian","egg"]
	g.add_item("fish_crucian",1,true)
	check("a full shopping bag cannot substitute for personal experience",FieldFair.review(wrong).count==0 and FieldFair.blocked(at,0,wrong,1)!="")
	TerraceGarden.seed_box()
	GardenPlan.seed(allotment,{"bed0":"komatsuna","bed1":"carrot","bed2":"carrot","bed3":"komatsuna","bed4":"sunflower","bed5":"radish"})
	TerraceGarden.work("bed0","fert")
	for day in 3:
		for id: String in TerraceGarden.BEDS:TerraceGarden.work(id,"water")
		if day>0:HillFlock.collect()
		HillFlock.feed("feed_mix")
		HillFlock.water()
		if day==0:HillFlock.nest(0)
		g.advance_day()
	HillFlock.collect()
	g.harvest("bed0")
	g.harvest("bed1")
	check("crop care, a grown chick and the collection basket qualify two rows",FieldFair.rating(0,"komatsuna")==3 and FieldFair.rating(2,"egg")==3 and FieldFair.rating(2,"hill_chicken")>0,FieldFair.noted())
	for n in 3:
		var start:=g.begin_fishing("pond_south",0.,.8,"fishing_bait",0,.98)
		if start.has("error"):
			check("fresh angling",false,start)
			return
		g.land_fish(start.ticket,.9)
		if n!=2:
			g.assign_catch(start.ticket,n==1)
			check("released or stocked catches withdraw the new card "+str(n),FieldFair.rating(1,"fish_crucian")==0)
	var score:=FieldFair.review(FieldFair.choose())
	check("real work produces a valid 100-point opening market",score.score==100 and FieldFair.choose()==wrong,[score,FieldFair.choose()])
	await probe.move_to(at)
	if not await _press("field_crate") or not await _opened("market"):return
	await _page("60_orders")
	await _mouse("Fair")
	await _page("61_enter")
	await _mouse("Enter_carrot")
	check("hand-selecting a different harvest adjusts live points",book.samples.size()==3 and book.samples[0]=="carrot" and FieldFair.review(book.samples).score<100,book.samples)
	await _button("Recommend")
	await probe.key(KEY_2)
	await _page("62_fish")
	await _button("ReviewSale")
	await _mouse("Thank2")
	await _page("63_reward")
	var old:=g.coins
	var now:=g.minute
	var prior:=g.inventory.duplicate()
	var revision:=FieldFair.week()
	await _mouse("SellFair")
	FieldFair.sell(at,revision,wrong,0)
	await _page("64_receipt")
	var package: Node3D=main.world.harvest.delivery_crate
	check("sale pays exactly once, shows the real crate and spends 15 minutes",FieldFair.done() and g.coins==old+score.pay and g.minute==now+15. and package.visible and FieldJournal.progress("gold_fair")==1,[FieldFair.noted(),g.coins-old,g.minute-now])
	check("trade consumes three distinct items and gives the chosen supply without touching daily orders",g.count("feed_mix")==int(prior.get("feed_mix",0))+3 and wrong.all(func(id):return g.count(id)==int(prior[id])-1) and not g.daily.has("delivered_basket") and not FieldOrders.handed(0))
	await _mouse("FairTasks")
	await _mouse("BadgePage1")
	await _page("65_skills")
	var target:=g.count("seed_tomato")
	await _mouse("Claim_planned_beds")
	await _button("BadgePage0")
	await _mouse("AtFair")
	check("advanced prizes link back to a read-only weekly receipt",g.count("seed_tomato")==target+2 and book.page=="market" and book.find_child("SellFair",true,false)==null and book.detail=="fair")
	await _close()
	var saved:=g.save_game()
	g.new_game()
	var ok:=g.load_game()
	g.clock_paused=true
	check("reload keeps the fair receipt and paid badges",ok and saved and FieldFair.done() and int(g.flags.get("fair_record",{}).get("score",0))==100 and FieldJournal.progress("paid_planned_beds")==1)
	for day in 4:g.advance_day()
	var stock:=g.inventory.duplicate()
	var coins:=g.coins
	FieldFair.sell(at,revision,wrong,2)
	check("the next seven-day board keeps high scores, rejects an old listing and touches no goods",FieldFair.week()==1 and not FieldFair.done() and FieldFair.noted().is_empty() and g.coins==coins and stock==g.inventory and g.flags.get("fair_record",{}).get("score",0)==100)

func _fair_rules() -> void:
	_morning()
	var g:=GameState
	var at:=Vector3(14.16,0,-38.10)
	var entry:=["tomato","fish_crucian","fish_crucian"]
	for i in 3:FieldFair.mark(i,entry[i],3)
	g.inventory={"tomato":2,"fish_crucian":1}
	check("a single fish cannot cover two shelves",FieldFair.choose().has("") and FieldFair.review(entry).items.fish_crucian==2 and FieldFair.blocked(at,0,entry,2)!="")
	g.inventory.fish_crucian=3
	g.flags.bakery_order_active=true
	var bag:=g.inventory.duplicate()
	FieldFair.sell(at,0,entry,2)
	check("reserved bakery ingredients cannot go to the fair",g.inventory==bag and not FieldFair.done() and g.unreserved_count("tomato")==0)
	g.flags.erase("bakery_order_active")
	g.bag_cap=2
	var message:=FieldFair.sell(at,0,entry,2)
	check("a gift with no free slot keeps the entire offer and payment intact","背包" in message and not FieldFair.done() and g.inventory==bag)
	g.bag_cap=32
	FieldFair.sell(Vector3.ZERO,0,entry,0)
	FieldFair.sell(at,0,entry,-1)
	FieldFair.sell(at,0,entry.slice(0,2),1)
	g.minute=g.DAY_END-40
	FieldFair.sell(at,0,entry,1)
	check("bad venue, stale selections, short lists and late evening cannot settle the stall",not FieldFair.done() and g.inventory==bag and FieldJournal.progress("fairs")==0)
	g.minute=600.
	FieldFair.sell(at,0,entry,1)
	check("a legal two-fish sale spends both and records both toward the glut",g.count("fish_crucian")==1 and g.daily.get("sold_n",{}).get("fish_crucian")==2)
	var valid:=true
	for row: Array in FieldJournal.MILESTONES:
		for id: String in row[4]:
			if not g.items_db.has(id):valid=false
	check("all twenty one-time milestones reference actual rewards",valid and FieldJournal.MILESTONES.size()==20)

func _stock_ready(animal: FieldAnimal,needed: String) -> bool:
	if not animal or not animal.is_visible_in_tree() or animal.species!=needed:return false
	if animal.model.get_meta("model_id","")!="FW_"+needed:return false
	var mesh:=animal.body.mesh as ArrayMesh
	if not mesh or mesh.get_surface_count()!=1:return false
	var count:=mesh.surface_get_array_index_len(0)/3
	var coat:=animal.dye.get_shader_parameter("coat") as Texture2D
	return count>=35000 and animal.get_child_count()==1 and coat and coat.get_width()>=1024 and animal.dye.shader==FieldAnimal.ANIMATION

func _portraits() -> void:
	_morning()
	var g:=GameState
	var yard: VillageOrchard=main.world.harvest
	var render:=DisplayServer.get_name()!="headless" and not OS.get_environment("HARUMACHI_SAVE_DIR").is_empty()
	var current: Camera3D=main.get_viewport().get_camera_3d()
	_verify_props(yard)
	var henhouse:=CloudTrail.at(27.44,100.16)
	await probe.move_to(Vector3(19.7,0,-36))
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _mouse("FieldAlbum")
	await _page("70_intro")
	check("no free pictures in a new book and no remote photography",book.page=="album" and FieldAlbum.total()==0 and not g.flags.has("country_album") and not book.find_child("AimPortrait",true,false))
	var routes: Array=[]
	for region in ["town","farm","mountain"]:
		for spot in MapPlaces.places(region):routes.append(spot.id)
	check("all album and fair directions are real map pins",FieldFair.PLACES.all(func(id):return id in routes) and range(12).all(func(i):return FieldAlbum.place(i) in routes))
	await _mouse("Photo1")
	await _mouse("Route_harvest_coop")
	check("the chicken shortcut closes the journal and navigates to the actual house",main.ui.map_destination.get("id")=="harvest_coop" and main.ui.modal=="")
	main.ui.map_destination={}
	await _close()
	var beds:=TerraceGarden.position(0)+Vector3.BACK*1.27
	TerraceGarden.seed_box()
	GardenPlan.seed(beds,{"bed0":"komatsuna"})
	g.plots.bed0.days=2
	g.plots_changed.emit()
	HillFlock.store({"age":1,"chick":2})
	yard._refresh_brood()
	var net:=Vector3(-13.,0.,-77.29)
	var paddy:=Vector3(12.37,0,-61.54)
	var day:=g.day
	var start:=g.minute
	var feed:=g.inventory.duplicate(true)
	for i in FieldAlbum.SUBJECTS.size():
		var kind: String=FieldAlbum.SUBJECTS[i]
		var pos:=beds if i==0 else (henhouse if i<5 else (paddy if i==5 else net))
		if i>=6:
			PondNets.put(i%2,{"fish":kind,"days":1,"good":1})
			yard.get_node("Nursery").refresh()
		await probe.move_to(pos)
		await probe.key(KEY_G)
		if not await _opened("beds" if i==0 else ("hens" if i<5 else ("rice" if i==5 else "pens"))):return
		await _mouse("FieldAlbum")
		if book.subject!=i:await _mouse("Photo%d"%i)
		var subject:=FieldAlbum.find(book,i)
		var model: bool=subject==yard.beds[0] if i==0 else _stock_ready(subject as FieldAnimal,"chick" if i==4 else kind)
		check("physical subject and textured stock "+kind,model)
		if not model:return
		await _mouse("AimPortrait")
		var view:=main.ui.modal_layer.find_child("FieldPortrait",true,false) as FieldPortrait
		if not view:
			check("open lens "+kind,false)
			return
		await t.frames(7)
		var pre:=view.lens.fov
		probe.input(KEY_W,true)
		probe.input(KEY_A,true)
		await t.frames(12)
		probe.input(KEY_A,false)
		probe.input(KEY_W,false)
		await t.frames(5)
		check("orbit and zoom hold player and keep the frame on "+kind,view.lens.current and view.lens.fov<pre and not view.lens.is_position_behind(subject.global_position) and _overlay_fits(view) and main.player.global_position.distance_to(pos)<.25)
		if i>0 and i<5:
			var safe:=true
			var at:=Vector2(subject.global_position.x,subject.global_position.z)
			for j in 36:
				var angle:=j*TAU/36.
				var aim:=at+Vector2(sin(angle),cos(angle))*FieldPortrait._inside_yard(at,angle,1.6)
				if not Rect2(29.75,98.88,5.10,4.72).has_point(aim) or aim.distance_to(Vector2(33.54,100.43))<1.655:safe=false
			check("full orbit inside the fence and clear of the hutch "+kind,safe)
		if i==0:check("hide harvest highlights while framing the crop",not yard.beds[0].glow.visible)
		check("photographer steps out of the frame "+kind,not main.player.visible)
		await probe.frame("71_%02d_%s"%[i,kind])
		if render:
			await probe.key(KEY_E)
			await t.frames(6)
			check("shutter previews before saving "+kind,view.still!=null and view.preview.visible and FieldAlbum.file(i)=="")
			if i==0:
				await probe.key(KEY_R)
				check("retake discards the preview, keeps time and inventory intact",view.still==null and FieldAlbum.total()==0 and g.inventory==feed and g.minute==start)
				await probe.key(KEY_E)
				await t.frames(6)
			await probe.key(KEY_E)
			await t.frames(6)
			var picture:=FieldAlbum.photo(i)
			check("actual full viewport image persisted for "+kind,picture!=null and picture.get_width()>=1000 and picture.get_height()>=600 and FieldAlbum.total()==i+1)
			await _page("72_%02d_book"%i)
		else:await probe.key(KEY_ESCAPE)
		check("returns from "+kind+" to the journal",current.current and main.player.visible and book.pane.visible and book.page=="album")
		if i==0:check("ripe sparkle restored after review",yard.beds[0].glow.visible)
		if i<11:await _close()
	check("photography never spends time, nets or supplies",g.day==day and g.minute==start and g.inventory==feed and not PondNets.get_net(0).is_empty())
	if render:
		for level in 3:await _mouse("AlbumGift")
		var done:=g.inventory.duplicate()
		FieldAlbum.collect()
		check("each set of four new subjects earns a single parcel",FieldAlbum.gift_level()==3 and g.inventory==done and g.count("seed_watermelon")>=2)
	await _close()
	var result:=g.save_game()
	g.new_game()
	var reloaded:=g.load_game()
	g.clock_paused=true
	check("album after SQLite reload",result and reloaded and (FieldAlbum.total()==12 and FieldAlbum.photo(11)!=null and FieldAlbum.gift_level()==3 if render else FieldAlbum.total()==0))
	var previous:=yard.pullet
	HillFlock.store({"age":2,"chick":2})
	yard._refresh_brood()
	await t.frames(4)
	check("an adult chick gets adult plumage without a second fourth bird",previous==yard.pullet and _stock_ready(yard.pullet,"hen_rice") and yard.pullet.scale==Vector3.ONE)


func _verify_props(yard: VillageOrchard) -> void:
	var tally: Dictionary={}
	var pasture: Dictionary={}
	for item: Node3D in yard.find_children("*","Node3D",true,false):
		var id:=str(item.get_meta("model_id",""))
		if not id.begins_with("FW_") or item.get_parent() is FieldAnimal:continue
		var meshes:=WorldBuilder.find_meshes(item)
		if meshes.size()==1 and meshes[0].mesh is ArrayMesh and meshes[0].mesh.surface_get_array_index_len(0)/3>=35000:
			var local:=item.transform*WorldBuilder.local_aabb(item)
			if absf(local.position.y)<.002:
				var group:=pasture if item.global_position.z< -164. else tally
				group[id]=int(group.get(id,0))+1
	check("the valley has its own supported grain bowl and egg basket",pasture=={"FW_feed_basin":1,"FW_hen_nest":1},pasture)
	check("Rodin feed and water bowls, nesting basket, compost box and both floats rest on their anchors",tally=={"FW_feed_basin":2,"FW_hen_nest":1,"FW_compost":1,"FW_net_float":2},tally)
	var grouped:=0
	for tag in yard.channels.labels:
		var marker:=tag.get_parent() as Node3D
		var mesh:=WorldBuilder.find_meshes(marker)
		if marker.get_meta("model_id","")!="RS_cedar" or mesh.size()!=1 or tag.text.is_empty():continue
		if mesh[0].mesh is ArrayMesh and absf(marker.global_position.y)<.01 and tag.position.distance_to(Vector3(0,.914,.066))<.002:grouped+=1
	check("all six crop states sit on individual generated cedar markers",grouped==6,grouped)
	var offset:=Vector2(-.06,.535)
	var home:=Vector2(1.784,-1.787)+offset*1.7
	var clear:=true
	for step in 36:
		var angle:=step*TAU/36.
		var end:=home+Vector2(sin(angle),cos(angle))*FieldPortrait._inside_paddy(home,angle,1.55)
		if end.y< -1.111:clear=false
	check("a completed patrol never frames the duck through a shelter post",clear)
