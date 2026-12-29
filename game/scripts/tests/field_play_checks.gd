extends RefCounted
## Integration from real in-world prompts, key events and bound UI actions.
## A screenshot run uses the same assertions as the headless suite.
var t: Node
var main: Node
var probe: RefCounted
var book: FieldBook
var clipped: Array=[]
var missing: Array=[]

func check(label: String,ok: bool,why: Variant="") -> void:
	t.check("FIELD_PLAY",label,ok,str(why))

func run(runner: Node,controls: RefCounted) -> void:
	t=runner
	main=t.main
	probe=controls
	var prior: Array=[main.player.global_transform,main.in_room,main.room_kind,main.world.region,main.player.frozen,main.ui.instant,main.rig.yaw,main.rig.pitch,main.ui.map_destination,GameState.clock_paused,main.world.indoor,main.world.public_interior_kind,main.rig.dist,main.rig.fixed,main.rig.collide]
	main.ui.instant=false
	main.in_room=false
	main.room_kind=""
	main.player.frozen=false
	main.world.set_region("town")
	main.world.set_indoor_look(false)
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.minute=440.
	g.weather="sunny"
	g.bag_cap=32
	await t.frames(4)
	await _scenarios()
	check("all illustrated pages stay inside the viewport",clipped.is_empty(),clipped)
	check("all actions are wired to live, enabled controls",missing.is_empty(),missing)
	if main.ui.modal!="":main.ui.close_modal()
	main.player.global_transform=prior[0]
	main.player.reset_physics_interpolation()
	main.in_room=prior[1]
	main.room_kind=prior[2]
	main.world.set_region(prior[3])
	main.player.frozen=prior[4]
	main.ui.instant=prior[5]
	main.rig.yaw=prior[6]
	main.rig.pitch=prior[7]
	main.ui.map_destination=prior[8]
	g.clock_paused=prior[9]
	main.world.set_indoor_look(prior[10],prior[11])
	main.rig.dist=prior[12]
	main.rig.fixed=prior[13]
	main.rig.collide=prior[14]
	main.rig.snap()
	await t.frames(5)

func _scenarios() -> void:
	GameState.open_plots(TerraceGarden.BEDS,true) # expanded garden fixture
	await _map()
	await _beds()
	await _cast()
	await _aquaculture()
	await _coop()
	await _kitchen()
	await _orders()
	await _paddy()
	await _planning()

func _press(id: String) -> bool:
	var player: Player=main.player
	var p: Interactable=t.point(id)
	if not p:
		check("physical point "+id,false)
		return false
	player.face_towards(p.global_position)
	player._update_target()
	var actual:=player.target
	check("target "+id,actual!=null and actual.id==id,[player.global_position,actual.id if actual else ""])
	if not actual or actual.id!=id:return false
	await probe.key(KEY_E)
	return true

func _opened(page: String) -> bool:
	await t.frames(4)
	book=main.ui.root.find_child("FieldBook",true,false) as FieldBook
	var ok: bool=main.ui.modal=="fields" and is_instance_valid(book) and book.page==page
	check("world control opens "+page+" and pauses movement",ok and GameState.input_locked(),[main.ui.modal,book.page if book else ""])
	if not ok and main.ui.modal!="":main.ui.close_modal()
	return ok

func _button(id: String) -> void:
	var button:=book.find_child(id,true,false) as Button
	if not button or button.disabled or not button.is_visible_in_tree():
		missing.append([id,book.page,"disabled" if button else "absent"])
		return
	button.pressed.emit()
	await t.frames(3)
	await _skip_action()

func _skip_action() -> void:
	if main.ui.modal_layer.has_node("FieldAction"):await probe.key(KEY_SPACE)

func _mouse(id: String,skip:=true) -> void:
	var control:=book.find_child(id,true,false) as Button
	if not control:
		missing.append(id)
		return
	var centre:=control.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=centre
	motion.global_position=centre
	main.get_viewport().push_input(motion,true)
	await t.frames(2)
	for pressed in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=pressed
		click.position=centre
		click.global_position=centre
		main.get_viewport().push_input(click,true)
		await t.frames(2)
	await t.frames(3)
	if skip:await _skip_action()

func _page(id: String) -> void:
	await t.frames(5)
	var bounds:=book.pane.get_global_rect()
	var screen:=Rect2(Vector2.ZERO,main.ui.root.size)
	if not screen.grow(.5).encloses(bounds):clipped.append([id,bounds,screen])
	await probe.frame(id)

func _close() -> void:
	if main.ui.modal=="fields":await probe.key(KEY_G)
	elif main.ui.modal!="":await probe.key(KEY_ESCAPE)
	await t.frames(4)

func _view(label: String,eye: Vector3,look: Vector3,lens:=48.) -> void:
	if probe.capture=="":return
	var cam:=Camera3D.new()
	main.add_child(cam)
	var previous: Camera3D=main.get_viewport().get_camera_3d()
	cam.global_position=eye
	cam.look_at(look)
	cam.fov=lens
	cam.make_current()
	var visible: bool=main.ui.root.visible
	main.ui.root.hide()
	await t.frames(7)
	await probe.frame(label)
	main.ui.root.visible=visible
	if previous:previous.make_current()
	cam.queue_free()
	await t.frames(2)

func _map() -> void:
	await probe.move_to(Vector3(19.7,0,-36))
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _page("01_guide")
	await _button("Route_plot_bed4")
	check("navigation marks the real garden without leaving a modal behind",main.ui.map_destination.get("id","")=="plot_bed4" and main.ui.modal=="" and not GameState.input_locked())
	await probe.key(KEY_M)
	await t.frames(5)
	if main.ui.modal=="map":
		var canvas: WorldMapCanvas=main.ui.map_panel.canvas
		check("garden, west bank and nursery have separate map labels",canvas._trail_buttons.has("plot_bed4") and canvas._trail_buttons.has("pond_west") and canvas._trail_buttons.has("net_board") and canvas._trail_buttons.has("paddy_board"))
		await probe.frame("02_north_map")
	await _close()
	main.ui.map_destination={}

func _beds() -> void:
	var g:=GameState
	await probe.move_to(TerraceGarden.position(0)+Vector3.BACK*1.27)
	if not await _press("plot_bed0"):return
	if not await _opened("beds"):return
	await _page("03_kit")
	await _mouse("Starter")
	check("a real pointer event on the starter button grants seeds",GameState.count("seed_carrot")==2)
	await _page("04_seeds")
	await _button("Sow_komatsuna")
	await _mouse("Bed1")
	check("illustrated cards leave mouse hits to the underlying active button",book.bed==1)
	for i in range(1,6):
		await probe.key(KEY_1+i)
		var crop: String=["komatsuna","carrot","sunflower","radish","komatsuna","carrot"][i]
		await _button("Sow_"+crop)
	check("all six plots accept different seeds via the book and keyboard",TerraceGarden.BEDS.all(func(k):return GameState.plots[k].crop!="") and g.count("seed_carrot")==0)
	await _page("05_planted")
	await probe.key(KEY_E)
	check("E turns the page instead of interacting through an open book",book.page=="pipes" and main.ui.modal=="fields")
	await _page("06_channels")
	var solution:=_solve(TerraceGarden.channels())
	for i in solution.size():
		for turn in int(solution[i]):await probe.key(KEY_1+i)
	check("real inlet can be solved entirely with number keys",TerraceGarden.connected(TerraceGarden.channels()).size()==6,[solution,TerraceGarden.channels()])
	await _button("Flood")
	await _page("07_water")
	var channel_view: TerraceChannels=main.world.harvest.channels
	var positions:=TerraceGarden.channels()
	await probe.key(KEY_1)
	check("open gate locks today’s channels and fills the actual six bamboo outlets",TerraceGarden.channels()==positions and channel_view.flowing.size()==6 and channel_view.splashes.all(func(node):return node.visible))
	check("opening the sluice irrigates each planted row",TerraceGarden.BEDS.all(func(k):return GameState.plots[k].water) and FieldJournal.progress("waterway")==1)
	await probe.key(KEY_Q)
	await probe.key(KEY_1)
	g.add_item("bamboo_tube",1,true)
	await _button("StoreWater")
	await _close()
	check("only a bed with reserved water shows an upright tube",channel_view.flasks[0].visible and not channel_view.flasks[1].visible)
	await _view("07b_runnels",Vector3(10.63,3.41,-40.2),Vector3(10.92,.08,-45.8),48.)
	check("G releases the field input lock",not g.input_locked() and main.ui.modal=="")
	g.advance_day()
	await t.frames(4)
	check("after dawn the tube disappears and only its bed is wet",not channel_view.flasks[0].visible and channel_view.flowing.is_empty() and "润" in channel_view.labels[0].text and "干" in channel_view.labels[1].text)
	await _view("08_sprouts",Vector3(4.26,5.9,-37.8),Vector3(11.62,.38,-46.31),54.)
	for pid: String in TerraceGarden.BEDS:
		TerraceGarden.work(pid,"water")
	g.advance_day()
	await t.frames(4)
	await probe.move_to(TerraceGarden.position(0)+Vector3.BACK*1.23)
	await _view("09_garden",Vector3(18.11,6.6,-38.3),Vector3(11.46,.28,-46.05),51.)
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _page("10_ripe")
	await _button("Pick")
	await _button("SaveSeeds")
	await _page("11_dry")
	await _button("Seed_komatsuna")
	await _button("Tab_tasks")
	await _page("12_rewards")
	await _button("Claim_first_crop")
	check("field UI harvests, saves seed, and claims exactly one prize",g.count("komatsuna")==2 and g.count("seed_komatsuna")==2 and g.has("fertilizer") and FieldJournal.progress("paid_first_crop")==1)
	await _close()

func _solve(tiles: Array) -> Array:
	# Independent brute force of the rotations the player can perform.
	for code in 4096:
		var trial:=tiles.duplicate()
		var turns: Array=[]
		for i in 6:
			var n: int=(code>>(2*i))&3
			turns.append(n)
			for j in n:trial[i]=TerraceGarden.turn(trial[i])
		if TerraceGarden.connected(trial).size()==6:return turns
	return []

func _land(panel: FishingPanel) -> bool:
	var line:=panel.session
	if line.state!=FishingSession.State.CAST:return false
	line.wait_seconds=.02
	for j in 18:panel._process(.05)
	if line.state!=FishingSession.State.BITE:return false
	await probe.key(KEY_E)
	for j in 760:
		if line.state!=FishingSession.State.REEL:break
		panel._held=line.suggested_hold()
		panel._process(.05)
		if j==35:await probe.frame("17_reel")
	panel._held=false
	return line.state==FishingSession.State.LANDED

func _cast() -> void:
	var g:=GameState
	g.skip_to(438.)
	VillageFood.gather("harvest_rice")
	await probe.move_to(Vector3(-31.3,0,-62.))
	await probe.key(KEY_G)
	if not await _opened("angling"):return
	await _page("13_fish_news")
	check("the book recognises the west bank from player position",book.selected_spot=="pond_west")
	await _mouse("WaterStamps")
	await _page("13b_tour")
	check("today's mark points to the west bank and floating rig",book.album_spot=="pond_west" and WaterStamps.method()==1)
	await _button("ReturnForecast")
	await _button("MakeBaits")
	await _page("14_bait")
	await _button("Bait_komatsuna")
	await _button("BackForecast")
	await _button("Rig_bait_green")
	await _button("Style1")
	await _button("Equip")
	await _close()
	if not await _press("pond_west"):return
	var panel: FishingPanel=main.ui.fishing_panel
	check("west bank opens a live view with equipped bait and depth",is_instance_valid(panel) and panel.session.lure=="bait_green" and panel.session.method==1)
	if not panel:
		await _close()
		return
	panel.set_process(false)
	await probe.frame("15_cast")
	var line:=panel.session
	var before:=g.minute
	await probe.key(KEY_R)
	for j in 58:
		if absf(line.aim_position()-line.aim_target)<.022:break
		panel._process(.02)
	await probe.frame("16_aim")
	await probe.key(KEY_SPACE)
	var landed:=await _land(panel)
	check("R and space can target the ripple and land a real fish with one bait",landed and line.accuracy>.8 and g.count("bait_green")==4 and g.minute==before+10,[line.message,line.accuracy])
	if landed:
		await probe.frame("18_landed")
		var prior:=g.count(line.result.fish)
		await probe.key(KEY_F)
		await probe.key(KEY_F)
		check("F releases exactly one catch",line.assigned and g.count(line.result.fish)==prior-1 and FieldJournal.progress("release")==1)
		await probe.frame("19_release")
		await probe.key(KEY_1)
		await probe.key(KEY_C)
		check("number keys and C swap gear between casts",line.lure=="fishing_bait" and line.method==2)
		g.skip_to(719.)
		await probe.key(KEY_SPACE)
		landed=await _land(panel)
		if landed:await probe.key(KEY_T)
		check("T sends a second catch to the first empty pen",landed and PondNets.get_net(0).get("fish","")=="fish_tilapia" and not g.has("fish_tilapia") and FieldJournal.progress("release")==1)
	await _close()
	await probe.key(KEY_G)
	if await _opened("angling"):
		await _button("WaterStamps")
		await _page("19b_mark")
		check("landings earn a single daily stamp even after release and a second cast",WaterStamps.coupons()==1 and WaterStamps.count()==1)
		await _button("Exchange_bait_prawn")
		await _mouse("Mark_fish_reeds")
		check("stamps remember their fish after coupons are spent and markers are selected",WaterStamps.done() and g.count("bait_prawn")==2 and WaterStamps.coupons()==0 and book.album_spot=="fish_reeds")
		await _close()
	check("leave fishing restores the bank marker and movement",main.ui.modal=="" and main.world.harvest.get_node("Fishing_marker_pond_west").visible and not g.input_locked())

func _aquaculture() -> void:
	var g:=GameState
	g.add_item("pond_shrimp",1,true)
	g.add_item("rice",6,true)
	g.add_item("radish",1,true)
	await probe.move_to(Vector3(-13.,0,-77.29))
	if not await _press("net_board"):return
	if not await _opened("pens"):return
	await _button("MixAtNets")
	await _button("Mix_rice_radish")
	await _button("BackMix")
	await _button("Toss_feed_mix")
	await _button("Wash")
	await probe.key(KEY_2)
	await _page("20_stock")
	await _button("Stock_pond_shrimp")
	await _button("Toss_rice")
	await _page("21_feeding")
	await _close()
	g.advance_day()
	await t.frames(4)
	await probe.move_to(Vector3(-13.,0,-77.32))
	await _view("22_nursery",Vector3(-8.2,4.7,-79.55),Vector3(-13,.2,-72.13),48.)
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _button("Wash")
	await _button("Toss_feed_mix")
	await probe.key(KEY_2)
	await _button("Toss_rice")
	await _close()
	g.advance_day()
	await t.frames(4)
	var hatchery:=main.world.harvest.get_node("Nursery") as PondNursery
	var net1:=PondNets.get_net(0)
	var many: bool=hatchery.schools[0].get_child_count()==3 and hatchery.schools[0].get_child(2).visible
	check("both full pens raise a pennant, only the intensively cared net shows three fish",int(net1.get("good",0))==2 and hatchery.pennants.all(func(n):return n.visible) and many and hatchery.schools[1].get_child_count()==3 and not hatchery.schools[1].get_child(2).visible)
	await _view("23_full_nets",Vector3(-13.3,4.02,-75.68),Vector3(-13,.15,-71.21),54.)
	await probe.move_to(Vector3(-13.,0,-77.32))
	await probe.key(KEY_G)
	if not await _opened("pens"):return
	await _page("24_net_ready")
	await _button("HarvestNet")
	await probe.key(KEY_2)
	await _button("HarvestNet")
	check("collect both without duplicating their world models",g.count("fish_tilapia")==3 and g.count("pond_shrimp")==2 and hatchery.schools.all(func(s):return s.get_child_count()==0))
	await _close()

func _coop() -> void:
	var g:=GameState
	g.add_item("rice",5,true)
	g.add_item("banana_leaf",1,true)
	await probe.move_to(CloudTrail.at(27.44,100.16))
	if not await _press("hen_board"):return
	if not await _opened("hens"):return
	await _page("25_hens")
	await _button("Feed_mix")
	await _button("Drink")
	await _button("Clean")
	await _button("Flock_chick")
	await _page("26_hen_cue")
	await _button("Care%d"%HillFlock.cue())
	await _button("BackHens")
	await _close()
	g.advance_day()
	await t.frames(3)
	await probe.move_to(CloudTrail.at(28.91,103.))
	await probe.key(KEY_G)
	if not await _opened("hens"):return
	await _button("Basket")
	await _button("CollectSoil")
	await _button("Feed_rice")
	await _button("Drink")
	await _button("Flock_ing_egg")
	await _page("27_nest")
	await _button("Nest0")
	await _close()
	var yard: VillageOrchard=main.world.harvest
	check("the egg nest, water trough and feed match actual care",yard.seed.visible and yard.nest.visible and yard.water_fill.visible and not yard.litter.visible and g.has("egg"))
	await _view("28_brood",CloudTrail.at(27.57,105.27,2.85),CloudTrail.at(32.10,101.95,.56),47.)
	g.advance_day()
	await t.frames(4)
	await probe.move_to(CloudTrail.at(28.92,103.))
	var chick: Node3D=yard.pullet
	check("the actual chick model appears after the first night",is_instance_valid(chick) and chick.visible and chick.scale.x<.75 and not yard.nest.visible)
	await _view("29_chick",CloudTrail.at(31.87,104.28,1.17),CloudTrail.at(32.22,102.40,.29),50.)
	await probe.key(KEY_G)
	if not await _opened("hens"):return
	await _button("Basket")
	await _button("Drink")
	await _button("Feed_rice")
	await _close()
	g.advance_day()
	await t.frames(4)
	await probe.move_to(CloudTrail.at(28.85,103.))
	check("grown fourth bird is animated and flagged as mature",is_instance_valid(chick) and chick.scale==Vector3.ONE and chick.visible and HillFlock.age()==2 and FieldJournal.progress("hatch")==1)
	if is_instance_valid(chick):
		var separation:=INF
		for i in 160:
			yard._process(.055)
			var pos:=Vector2(chick.position.x,chick.position.z)
			separation=minf(separation,pos.distance_to(Vector2(33.54,100.43))-1.62)
			for hen in yard.hens:separation=minf(separation,hen.position.distance_to(chick.position))
		check("the fourth bird's complete path clears the shed and all three original hens",separation>.43,separation)
	await _view("30_flock",CloudTrail.at(28.1,105.27,3.0),CloudTrail.at(32.04,101.47,.66),51.)
	await probe.key(KEY_G)
	if not await _opened("hens"):return
	await _page("31_harvest")
	await _button("Basket")
	await _button("Tab_tasks")
	await _page("32_rewards")
	check("animal care feeds the journal's real net, hatch and compost goals",FieldJournal.progress("hatch")==1 and FieldJournal.progress("net")==2 and FieldJournal.progress("earth")==1)
	await _close()

func _kitchen() -> void:
	var g:=GameState
	main._put_in_room(HouseBuilder.ORIGIN+Vector3(-5.46,.06,2.24))
	await t.frames(6)
	if await _press("house_stove"):
		await t.frames(5)
		var tab:=main.ui.root.find_child("FieldMenu",true,false) as Button
		if tab:tab.button_pressed=true
		await t.frames(5)
		var ids: Array=[]
		var make: Button
		for button: Button in main.ui.panels._list.find_children("*","Button",true,false):
			if button.get_meta("batches",0)!=1:continue
			ids.append(button.get_meta("recipe_id",""))
			if ids.back()=="garden_rice":make=button
		check("seven garden dishes share the kitchen with the original village page",tab!=null and ids.size()==7 and make and not make.disabled,ids)
		await probe.frame("33_kitchen")
		var eggs:=g.count("egg")
		var greens:=g.count("komatsuna")
		if make:make.pressed.emit()
		await t.frames(4)
		check("combine the cooked harvest with real garden greens and eggs",g.count("egg")==eggs-1 and g.count("komatsuna")==greens-1 and g.has("garden_rice"))
		await _close()
	await main.exit_room()

func _orders() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.minute=635.
	g.borrow_fishing_kit()
	VillageFood.gather("harvest_rice")
	var cast:=g.begin_fishing("pond_south",0.,.5)
	if cast.has("ticket"):g.land_fish(cast.ticket,.81)
	await probe.move_to(Vector3(14.16,0,-38.10))
	await _view("34_market",Vector3(9.63,2.94,-33.71),Vector3(14.06,1.07,-39.78),47.)
	if not await _press("field_crate"):return
	if not await _opened("market"):return
	await probe.key(KEY_2)
	var clear: bool=not main.ui.ambient_layer.visible
	for child in main.ui.root.get_children():
		if child is Celebration and child.visible:clear=false
	check("order modal keeps earlier reward art and toasts off the action buttons",clear)
	await _page("35_order")
	var pay:=FieldOrders.price(1)
	var coins:=g.coins
	await _button("Deliver")
	await _page("36_receipt")
	check("new delivery changes coins, inventory and the actual parcel in the stall",g.coins==coins+pay and g.count("rice")==2 and not g.has("fish_crucian") and main.world.harvest.delivery_crate.visible)
	await _button("Plans")
	await _page("37_plans")
	await _close()
	check("closing restores the ambient layer",main.ui.ambient_layer.visible)
	await _view("38_package",Vector3(11.56,2.14,-35.77),Vector3(14.07,1.18,-39.52),43.)
	var summary:=DaySummary.capture()
	var ledger:=DaySummary.new()
	main.add_child(ledger)
	ledger.setup(summary)
	await t.frames(22)
	await probe.frame("39_day")
	ledger.finish()
	await t.frames(3)

func _paddy() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.bag_cap=32
	g.weather="sunny"
	g.minute=549.
	VillageFood.gather("harvest_rice")
	g.borrow_fishing_kit()
	var cast:=g.begin_fishing("pond_south",0.,.51)
	if cast.has("ticket"):g.land_fish(cast.ticket,.95)
	await probe.move_to(Vector3(12.37,0,-61.54))
	var view: PaddyView=main.world.harvest.paddy
	await _view("40_paddy",Vector3(14.9,3.05,-63.9),Vector3(9.6,.27,-57.88),49.)
	if not await _press("paddy_board"):return
	if not await _opened("rice"):return
	await _page("41_plant")
	await _mouse("PlantRice")
	await _button("Depth1")
	await _button("Paddy_fish_crucian")
	await _page("42_rice")
	check("clicking the paddy transplants one tray and stocks a real pond catch",view.last_stage==0 and view.surface.visible and view.fish_id=="fish_crucian" and not g.has("fish_crucian") and g.count("rice")==2)
	await _button("WalkDuck")
	await _page("43_duck")
	await _button("DuckHint")
	await _page("44_hint")
	var steps:=RicePaddy.solution(RicePaddy.trail())
	if not steps.is_empty():
		var next:=RicePaddy.next_tile(RicePaddy.START,steps[0])
		var board:=book.find_child("DuckTrail",true,false) as PaddyRoute
		if is_instance_valid(board):
			var centre:=board.global_position+board.middle(next)
			for pressed in [true,false]:
				var click:=InputEventMouseButton.new()
				click.button_index=MOUSE_BUTTON_LEFT
				click.pressed=pressed
				click.position=centre
				main.get_viewport().push_input(click,true)
				await t.frames(2)
			check("one click moves the duck exactly one cell and keeps the water view synchronized",int(RicePaddy.trail().at)==next and view.target.distance_to(view.tile_position(next))<.02,[next,RicePaddy.trail()])
	await _close()
	await t.frames(18)
	await _view("45_seedlings",Vector3(13.2,3.4,-53.87),Vector3(9.,.23,-57.66),44.)
	var focus: Vector3=view.duck.global_position
	await _view("46_duckling",focus+Vector3(1.7,.76,1.17),focus+Vector3.UP*.19,37.)
	for i in 3:
		await probe.key(KEY_G)
		if not await _opened("rice"):return
		if i>0 and RicePaddy.depth()!=RicePaddy.WANTED[i]:await _button("Depth%d"%RicePaddy.WANTED[i])
		await _button("WalkDuck")
		if i==0:
			await _button("DuckAgain")
			check("the same route remains available later in the day",RicePaddy.solution(RicePaddy.trail())==steps)
		var order:=RicePaddy.solution(RicePaddy.trail())
		for d: int in order:
			var key: int=[KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT][d] if i==1 else [KEY_W,KEY_D,KEY_S,KEY_A][d]
			await probe.key(key)
		if i==0:await _page("47_patrol")
		check("finish patrol %d with keyboard, keeping the book open and duck in the nest"%(i+1),RicePaddy.patrolled() and view.resting and book.detail=="" and main.ui.modal=="fields")
		await _close()
		if not RicePaddy.patrolled():return
		g.advance_day()
		g.skip_to(617.)
		await t.frames(5)
		if i==1:await _view("48_head",Vector3(5.36,3.91,-60.79),Vector3(9.03,.26,-57.16),47.)
	await _view("49_reap",Vector3(13.87,3.34,-53.53),Vector3(9.,.32,-57.26),46.)
	check("a ripened paddy shows grain, eggs, live fish and a dry terrace",view.last_stage==3 and view.eggs.visible and view.clan[1].visible and view.fish_id=="fish_crucian" and not view.surface.visible)
	await probe.key(KEY_G)
	if not await _opened("rice"):return
	await _page("50_basket")
	await _mouse("Reap")
	await _page("51_after")
	check("reap all three products, empty the physical nest and reconcile ledger categories",g.count("rice")==9 and g.count("duck_egg")==2 and g.count("fish_crucian")==3 and view.last_stage==-1 and not view.eggs.visible and view.fish_id=="" and int(g.daily.get("raised",{}).get("duck_egg",0))==2)
	await _close()
	VillageFood.gather("harvest_grass")
	VillageFood.gather("harvest_leaf")
	VillageFood.gather("harvest_mint")
	var first:=g.craft("paddy_rice")
	var second:=g.craft("roast_egg")
	check("both kitchen recipes consume the paddy eggs and real gathered herbs",first=="" and second=="" and g.count("duck_egg")==0 and g.has("paddy_rice") and g.has("roast_egg"),[first,second,g.inventory])
	var ledger:=DaySummary.new()
	main.add_child(ledger)
	ledger.setup(DaySummary.capture())
	await t.frames(23)
	await probe.frame("52_paddy_day")
	ledger.finish()
	await t.frames(3)

func _planning() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	g.bag_cap=32
	g.weather="sunny"
	g.minute=567.
	g.add_item("seed_carrot",1,true)
	g.add_item("seed_komatsuna",1,true)
	await probe.move_to(TerraceGarden.position(0)+Vector3.BACK*1.32)
	await probe.key(KEY_G)
	if not await _opened("beds"):return
	await _button("NoKit")
	await _button("Sow_carrot")
	await _button("Water")
	await probe.key(KEY_2)
	await _button("Sow_komatsuna")
	check("own seeds can be sown in two beds without repeated kit prompts",g.plots.bed0.water and g.plots.bed1.crop=="komatsuna" and FieldJournal.progress("starter")==0)
	await _mouse("Today")
	await _page("53_today")
	await _button("TodayCrops")
	await _button("Plant_tomato")
	await _page("54_calendar")
	await _button("Plant_strawberry")
	var destination:=book.find_child("Route_toolshed",true,false)
	check("greenhouse seedlings route to the actual riverside seed shop",is_instance_valid(destination))
	await _button("SeedBack")
	await _button("TodayMenu")
	await _button("Dish_leaf_feast")
	await _mouse("WishDish")
	await _page("55_meal")
	await _button("BackToday")
	await _page("56_pinned")
	await _button("TodayMenu")
	await _button("Dish_roast_egg")
	await _page("57_roast")
	await _button("Gather_duck_egg")
	check("bookmark stays on the feast whilst the duck egg links to the paddy",main.ui.modal=="" and FieldPlanner.marked()=="leaf_feast" and main.ui.map_destination.get("id","")=="paddy_board")
	main.ui.map_destination={}
	if main.ui.modal!="":await _close()
