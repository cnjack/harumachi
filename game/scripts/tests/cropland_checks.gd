extends "res://scripts/tests/field_play_checks.gd"

func exercise(runner: Node) -> void:
	var state:=GameState.to_dict().duplicate(true)
	var paused:=GameState.clock_paused
	await run(runner,load("res://scripts/tests/mountain_checks.gd").new(runner))
	GameState.from_dict(state)
	GameState.clock_paused=paused
	await runner.frames(4)

func check(label: String,ok: bool,why: Variant="") -> void:
	t.check("CROPLAND",label,ok,str(why))

func _scenarios() -> void:
	var g:=GameState
	var garden:=main.world.harvest.beds[3] as PlotView
	check("beds use the bare Rodin tilled soil without an invisible rim",garden.bed.get_meta("model_id","")=="CL_soil" and garden.bed.find_children("*","CollisionShape3D",true,false).is_empty())
	check("north extends beyond the old bamboo line",LakesideLayout.TOWN_BOUNDS.has_point(Vector2(18,-184)))
	check("village team desk can be visited in person",main.get_node_or_null("P_team_desk")!=null)
	check("new farms have more than the original 29 plots",g.plots.size()>=53)
	check("new families start with only the six shared beds",g.plots.values().filter(func(x):return x.open).size()==6 and VillageTeam.stage()==0)
	var checked_berry:=false
	var start:=g.coins
	g.farm_xp=int(g.LEVELS[2])
	g.coins=800
	check("cash alone cannot buy a copper can",g.buy_item("can_copper")!="" and g.can_level==0 and g.coins==800)
	g.coins=start
	for cid: String in g.crops_db:
		if cid=="komatsuna":continue
		var bed: PlotView=main.world.farm.plot_views.gh0 if cid=="strawberry" else garden
		g.plots[bed.pid]={"open":true,"tilled":true,"crop":cid,"days":15,"water":true,"fert":false,"regrown":false,"boost":false}
		bed.refresh(true)
		await t.frames(2)
		var found:=false
		for part in WorldBuilder.find_meshes(bed.crops):
			if part.get_meta("model_id","")=="CL_bush":
				var collar:=part.to_global(Vector3(0,-.81,0))
				var soil:=WorldBuilder.surface_height(bed.bed,Vector2(collar.x,collar.z))
				check(cid+" covers the spreading roots with soil",is_finite(soil) and collar.y<soil and soil-collar.y<.035,[collar.y,soil])
			if part.get_meta("model_id","")=="CL_"+cid and part.has_meta("grip"):
				found=true
				if cid=="strawberry" and not checked_berry:
					checked_berry=true
					_check_berry(part)
		check(cid+" has a removable crop with a physical grip",found)


	await _routes()
	await _at_counter()
	await _contacts()

func _check_berry(part: MeshInstance3D) -> void:
	# Measure the actual cross-section grasped, even if the mesh changes.
	# Tracking a grip perfectly can still leave the berry inside the fist.
	var grip: Vector3=part.get_meta("grip")
	var furthest:=0.
	var samples:=0
	var points: PackedVector3Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v: Vector3 in points:
		if absf(v.y-grip.y)>.045:continue
		samples+=1
		var radial:=Vector3(v.x-grip.x,0,v.z-grip.z)
		furthest=maxf(furthest,(part.global_basis*radial).length())
	var reach:=(part.global_basis*Vector3.UP*(grip.y-part.get_aabb().position.y)).length()
	check("strawberry fingers catch the thin stalk above the entire fruit",samples>=5 and furthest<.004 and reach>.088,[samples,furthest,reach])

func _routes() -> void:
	var g:=GameState
	var who: Player=main.player
	for limit: Array in VillageTeam.LIMITS:
		var z: float=limit[0]
		var sign_z:=signf(z)
		var a:=Vector3(19.7,0,z-sign_z*.45)
		var b:=Vector3(19.7,0,z+sign_z*.45)
		VillageTeam.card().stage=limit[1]-1
		check("gate %d stops outward travel but always permits a return"%limit[1],VillageTeam.crossing(a,b) and not VillageTeam.crossing(b,a))
		VillageTeam.card().stage=limit[1]
		check("route %d opens with its signature"%limit[1],not VillageTeam.crossing(a,b))
	g.new_game()
	g.clock_paused=true
	g.minute=600.
	await probe.move_to(Vector3(19.7,0,-79.75))
	who.auto_move=Vector3.FORWARD
	await t.frames(24)
	who.auto_move=Vector3.ZERO
	check("the player capsule stops at the first locked turn",who.global_position.z>=-80. and who.global_position.z< -79.78,who.global_position)
	await probe.key(KEY_G)
	if await _opened("team"):
		await _page("TeamRoadblock")
		await _close()
	var old:=g.to_dict().duplicate(true)
	old.flags.erase("village_team")
	for i in 24:old.plots.erase("team%d"%i)
	g.from_dict(old)
	check("pre-expansion saves keep old routes without claiming new land",VillageTeam.stage()==3 and not g.plots.team0.open and VillageTeam.locked(Vector3(14,23,206))=="")
	g.new_game()
	g.minute=600.
	g.clock_paused=true
	g.bag_cap=40

func _at_counter() -> void:
	var g:=GameState
	var desk:=Vector3(12.4,0,-33.15)
	var ranch:=Vector3(17.6,0,-177.64)
	await probe.move_to(desk)
	var coins:=g.coins
	VillageTeam.sign_card(desk,0)
	check("a locked order pays nothing before a harvest",g.coins==coins and VillageTeam.stage()==0)
	g.plots.bed0.crop="radish"
	g.plots.bed0.days=5
	g.harvest("bed0")
	VillageTeam.sign_card(ranch,0)
	check("reading the card from afar cannot pay it out",g.coins==coins)
	if await _press("team_desk") and await _opened("team"):
		await _page("Team")
		await _button("TeamSign")
		await _page("TeamSigned")
		await _button("TeamTab_seeds")
		await _button("TeamBuy_seed_carrot")
		check("the village team sells a real seed",g.count("seed_carrot")==1)
		g.coins+=200
		var money:=g.coins
		await _button("TeamPack_seed_carrot")
		check("five seed packets cost five times the posted price",g.count("seed_carrot")==6 and g.coins==money-int(g.item("seed_carrot").price)*5)
		await _button("TeamTab_tools")
		await _page("TeamTools")
		await _close()
	check("first crop turns into north access",VillageTeam.stage()==1,VillageTeam.stage())
	var once:=g.coins
	VillageTeam.sign_card(desk,0)
	check("old signatures cannot be claimed twice",g.coins==once)
	g.add_item("rice",3,true)
	VillageTeam.sign_card(desk,1)
	check("missing bamboo keeps rice and balance",g.count("rice")==3 and g.coins==once and VillageTeam.stage()==1)
	for key in ["bamboo_tube","banana_leaf","egg","raw_latex"]:g.add_item(key,9,true)
	for i in range(1,4):VillageTeam.sign_card(desk,i)
	check("the signed work card really opens six tiles and loans tools",VillageTeam.stage()==4 and VillageTeam.rows_owned()==1 and g.has("hoe") and g.has("farm_can") and not g.plots.team6.open)
	g.coins=9000
	g.farm_xp=int(g.LEVELS[6])
	VillageTeam.order(desk,"land")
	VillageTeam.order(desk,"hoe1")
	VillageTeam.order(desk,"can_copper")
	check("counter upgrades require money and consume both materials",g.coins==8145 and g.count("bamboo_tube")==4 and g.count("banana_leaf")==6 and g.can_level==1 and VillageTeam.hoe_level()==1,[g.coins,g.inventory])
	for approach in [Vector2(1.56,0),Vector2(-1.54,0),Vector2(0,1.55)]:
		var pos: Vector2=VillageTeam.PUMP+approach
		g.can_water=0
		await probe.move_to(Vector3(pos.x,0,pos.y))
		if await _press("team_pump"):
			check("E fills the can from the road or the furrows",g.can_water==g.can_cap(),pos)
	await probe.move_to(desk)
	g.till("team1")
	check("a copper hoe turns a three-wide strip without crossing rows",g.plots.team0.tilled and g.plots.team2.tilled and not g.plots.team3.tilled and not g.plots.team6.tilled)
	g.add_item("seed_radish",3,true)
	for i in 3:g.sow("team%d"%i,"seed_radish")
	var water:=g.can_water
	g.water_plot("team1")
	check("one charge waters all three planted tiles",g.can_water==water-1 and g.plots.team0.water and g.plots.team2.water)
	VillageTeam.order(desk,"can_gold")
	VillageTeam.order(desk,"hoe2")
	check("no materials no tier two hoe",VillageTeam.hoe_level()==1 and g.can_level==2 and g.count("raw_latex")==7)
	g.add_item("bamboo_tube",1,true)
	VillageTeam.order(desk,"hoe2")
	g.till("team8")
	check("long hoe extends to five purchased tiles",g.plots.team6.tilled and g.plots.team10.tilled and not g.plots.team11.tilled)
	VillageTeam.sign_card(desk,4)
	check("pasture waits for a harvest on the new land",VillageTeam.stage()==4)
	g.plots.team1.days=4
	g.plots_changed.emit()
	await probe.move_to(VillageTeam.at(1)+Vector3.BACK*1.04)
	if await _press("plot_team1"):
		await t.frames(4)
		var action:=main.ui.modal_layer.get_node_or_null("FieldAction") as FieldAction
		check("direct E on the new strip launches the radish pull",action!=null and action.crop_id=="radish")
		await _skip_action()
		await t.frames(7)
	VillageTeam.sign_card(desk,4)
	check("first harvest brings the pasture into play",VillageTeam.stage()==5 and g.count("rice")==1 and not main.world.harvest.north.beds.team1.awaiting_contact)
	VillageTeam.order(desk,"hen")
	VillageTeam.order(desk,"duck")
	VillageTeam.order(desk,"feed")
	VillageTeam.order(desk,"feed")
	if VillageTeam.birds().size()!=2:
		check("young birds are delivered",false)
		return
	await probe.move_to(ranch)
	if await _press("team_pen") and await _opened("team"):
		await _page("TeamPen")
		await _button("TeamWater")
		await _button("FeedBird0")
		await _button("PetBird0")
		await _close()
	VillageTeam.tend(ranch,"feed",0)
	check("once a day feed and affection",g.count("feed_mix")==9 and VillageTeam.birds()[0].trust==1)
	g.advance_day()
	check("the unfed bird waits safely",VillageTeam.birds()[0].age==1 and VillageTeam.birds()[1].age==0)
	for i in 3:
		VillageTeam.tend(ranch,"water")
		for k in 2:
			VillageTeam.tend(ranch,"feed",k)
			VillageTeam.tend(ranch,"pet",k)
		g.advance_day()
	var save:=g.save_game()
	g.new_game()
	var loaded:=g.load_game()
	var basket:=VillageTeam.basket()
	check("land, tool tiers and mature, fed birds survive SQLite",save and loaded and VillageTeam.rows_owned()==2 and VillageTeam.hoe_level()==2 and g.can_level==2 and basket=={"egg":4,"duck_egg":1},basket)
	check("a grown hen and duck replace their young models",main.world.harvest.north.flocks[0].species.begins_with("hen_") and main.world.harvest.north.flocks[1].species=="duck")
	var before:=g.count("egg")
	VillageTeam.tend(ranch,"eggs")
	VillageTeam.tend(ranch,"eggs")
	check("one basket is collected only once",VillageTeam.basket().is_empty() and g.count("egg")==before+4 and g.count("duck_egg")==1)


func _contacts() -> void:
	var g:=GameState
	var row: PlotView=main.world.harvest.north.beds.team2
	var seen: Dictionary={}
	g.clock_paused=true
	g.bag_cap=80
	for crop: String in CropPlant.PARTS:
		var view: PlotView=main.world.farm.plot_views.gh0 if crop=="strawberry" else row
		main.world.set_region("farm" if view!=row else "town")
		var pid:=view.pid
		g.plots[pid]={"open":true,"tilled":true,"crop":crop,"days":15,"water":true,"fert":false,"regrown":false,"boost":false}
		view.refresh(true)
		await probe.move_to(view.global_position+Vector3.BACK*1.11)
		var held:=g.count(crop)
		if not await _press("plot_"+pid):continue
		var action:=main.ui.modal_layer.get_node_or_null("FieldAction") as FieldAction
		if not action:
			check(crop+" E starts harvest",false)
			continue
		var wrists:=preload("res://scripts/tests/wrist_checks.gd").new()
		var fruit:=action.picked
		var fingers:=0.
		var feet:=0.
		var pin:=0.
		var assist:=0.
		var path:=0.
		var cutting:=INF
		var grasp:=0
		var lift:=0
		var sound:=false
		for i in 540:
			if not is_instance_valid(action) or action.done:break
			var move:=action.worker as HarvestMotion
			if move:wrists.watch(move,t)
			if move and move.phase>=.367 and move.phase<.822:
				if move.carried:lift+=1
				else:grasp+=1
				sound=sound or action.applied
				fingers=maxf(fingers,move.hand_error)
				feet=maxf(feet,move.foot_error)
				pin=maxf(pin,move.pin_error)
				assist=maxf(assist,move.support_error)
				path=maxf(path,move.travel)
				cutting=minf(cutting,move.blade_gap)
				if move.tool==fruit and move.kind==crop and move.palm_world.size()==2:seen[crop]=true
			await t.frames(1)
		await t.frames(6)
		var report:=[grasp,lift,fingers,assist,pin,feet,path,cutting if is_finite(cutting) else 0.,wrists.report()]
		check(crop+" reaches the original crop before detaching with aligned wrists and planted feet",
			wrists.aligned() and (crop!="cucumber" or wrists.touches_rind()) and seen.has(crop) and grasp>1 and lift>1 and fingers<.008 and assist<.012 and feet<.005 and pin<.003 and path>.085,report)
		if crop in CropPlant.CUT or crop=="potato":
			check(crop+" blade passes through the cut",cutting<.026,cutting)
		check(crop+" returns control with one real harvest",sound and not view.awaiting_contact and g.count(crop)>held and g.plot_state(pid)!="ripe" and not g.input_locked())
	check("all bespoke holds used the selected physical crop",seen.size()==14)
