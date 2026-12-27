extends RefCounted

var t: Node
var main: Node
var probe: RefCounted

func check(label: String, ok: bool, info: Variant="") -> void:
	t.check("HARVEST",label,ok,str(info))

func run(runner: Node) -> void:
	t=runner
	main=t.main
	probe=load("res://scripts/tests/mountain_checks.gd").new(t)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--food-shots="):probe.capture=arg.get_slice("=",1)
	var old:=GameState.to_dict().duplicate(true)
	var rig_before: Array=[main.rig.dist,main.rig.fixed,main.rig.collide]
	var prior: Array=[main.player.global_transform,main.in_room,main.room_kind,main.world.region,main.player.frozen,main.ui.instant,main.rig.yaw,main.rig.pitch,main.ui.map_destination,GameState.clock_paused,main.world.indoor,main.world.public_interior_kind]
	main.ui.instant=false
	main.in_room=false
	main.room_kind=""
	main.player.frozen=false
	main.world.set_region("town")
	main.world.set_indoor_look(false)
	GameState.new_game()
	GameState.clock_paused=true
	GameState.minute=615.
	VillageTeam.card().stage=3
	await t.frames(4)
	t.check("HARVEST","double the village footprint",LakesideLayout.TOWN_BOUNDS.get_area()>=94.9*110.4*2-.01)
	t.check("HARVEST","fivefold summit with walkable ground beyond the old fence",CloudTrail.BOUNDS.end.y-187>=5*17)
	var landing: CollisionShape3D=t.main.world.mountain.find_child("TerraceStairs",true,false).get_child(0)
	var floor_box:=AABB()
	for v: Vector3 in (landing.shape as ConcavePolygonShape3D).get_faces():
		if is_equal_approx(v.y,1.314):floor_box=floor_box.expand(v)
	t.check("HARVEST","fivefold actual floor collision",floor_box.size.x*floor_box.size.z>=5*10.04*8.99,str(floor_box))
	t.check("HARVEST","pond, herbs and fire recipes",GameState.fish_db.has("pond_shrimp") and GameState.items_db.has("mint") and GameState.recipes_db.has("leaf_feast"))
	await t.frames(1)

	_check_ceiling()
	await _roads()
	await _spots()
	await _grill()
	await _kitchen()
	await _feed()
	await _meals()
	GameState.from_dict(old)
	main.player.global_transform=prior[0]
	main.player.reset_physics_interpolation()
	main.in_room=prior[1]
	main.room_kind=prior[2]
	main.world.set_region(prior[3])
	main.player.frozen=prior[4]
	main.ui.instant=prior[5]
	main.rig.yaw=prior[6]
	main.rig.pitch=prior[7]
	main.rig.dist=rig_before[0]
	main.rig.fixed=rig_before[1]
	main.rig.collide=rig_before[2]
	main.ui.map_destination=prior[8]
	GameState.clock_paused=prior[9]
	main.world.set_indoor_look(prior[10],prior[11])
	main.rig.snap()
	await t.frames(5)

func _check_ceiling() -> void:
	# The imported roof has curved eaves. Its overall bounds can hide daylight
	# above the wall panels. Check the actual soffit at each panel and capital.
	var hill: Mountain=main.world.mountain
	var ceiling:=hill.find_child("CedarCeiling",true,false) as MeshInstance3D
	var wood:=AABB()
	if ceiling and ceiling.is_visible_in_tree():wood=ceiling.global_transform*ceiling.get_aabb()
	var joined:=0
	for member: Node3D in hill.find_children("*","Node3D",true,false):
		if member.get_meta("model_id","") not in ["CC_panel","CC_pillar"]:continue
		var span: AABB=member.global_transform*WorldBuilder.local_aabb(member)
		var top:=span.get_center()
		top.y=span.end.y
		if wood.has_point(top):joined+=1
	check("all 29 wall bays and 44 capitals meet a continuous cedar ceiling",joined==73 and wood.size.y<.36,joined)

func _roads() -> void:
	var bad: Array=[]
	var space: PhysicsDirectSpaceState3D=main.world.get_world_3d().direct_space_state
	for road: Array in VillageFood.ROADS:
		var a:=Vector2(road[0],road[1])
		var b:=Vector2(road[2],road[3])
		for i in ceili(a.distance_to(b))+1:
			var p:=a.lerp(b,float(i)/ceili(a.distance_to(b)))
			var pos:=Vector3(p.x,0,p.y)
			var ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.55,pos-Vector3.UP*.08,WorldBuilder.L_GROUND|WorldBuilder.L_BLOCK|WorldBuilder.L_SOLID)
			var hit:=space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y)>.06:bad.append(p)
	check("sample every metre of all new roads and both openings",bad.is_empty(),bad)
	if OS.get_cmdline_user_args().has("--walk-north"):
		await probe.move_to(Vector3(19.7,0,-11))
		await _walk([Vector2(19.7,-36),Vector2(-13,-36),Vector2(-13,-47.9),Vector2(-13,-36),Vector2(-44,-36),Vector2(-44,-114),Vector2(19.7,-114),Vector2(19.7,-11)])
		await probe.move_to(CloudTrail.at(15,190))
		await _walk([Vector2(30.3,190),Vector2(30.3,221),Vector2(18,221),Vector2(18,232),Vector2(9,232),Vector2(9,251),Vector2(18,251),Vector2(18,266),Vector2(27,266),Vector2(27,221),Vector2(.7,221),Vector2(.7,190)])
	for id: String in ["trail_tower","trail_vista"]:
		var pos: Vector3=t.point(id).global_position
		await probe.move_to(CloudTrail.at(pos.x,pos.z-1.2))
		await _press(id)
		var visit:=main.story.get_node_or_null("TrailVisit") as TrailVisit
		check(id+" opens its own view",visit!=null and visit.page==(6 if id=="trail_tower" else 7))
		if visit:await probe.key(KEY_ESCAPE)
	await probe.move_to(Vector3(19.7,0,-36))
	main.ui.open_world_map()
	await t.frames(4)
	var canvas: WorldMapCanvas=main.ui.map_panel.canvas
	canvas.configure_view()
	var all:=MapPlaces.places("town")
	var mapped: bool=all.all(func(place):return canvas.unproject(canvas.project(place.at)).distance_to(place.at)<.001)
	check("north fishing and gathering stops can be selected on the map",mapped and all.filter(func(place):return place.id in VillageFood.SPOTS or place.id in VillageFood.TITLE).size()==6)
	await probe.frame("01_map")
	main.ui.close_modal()
	await t.frames(3)

func _walk(route: Array) -> void:
	var player: Player=main.player
	player.auto_run=true
	var missed: Array=[]
	for point: Vector2 in route:
		var position:=Vector2(player.global_position.x,player.global_position.z)
		var n:=ceili(position.distance_to(point)*60./Player.RUN)+140
		for i in n:
			var delta:=point-Vector2(player.global_position.x,player.global_position.z)
			if delta.length()<.32:break
			player.auto_move=Vector3(delta.x,0,delta.y).normalized()
			await t.frames(1)
		if Vector2(player.global_position.x,player.global_position.z).distance_to(point)>.49:
			missed.append([player.global_position,point])
			break
	player.auto_move=Vector3.ZERO
	player.auto_run=false
	await t.frames(9)
	check("actual capsule follows a continuous circuit",missed.is_empty() and player.is_on_floor(),[route[0],missed])

func _press(id: String) -> bool:
	var player: Player=main.player
	player.face_towards(t.point(id).global_position)
	player._update_target()
	var actual:=player.target
	check("target "+id,actual!=null and actual.id==id,[player.global_position,actual.id if actual else ""])
	if not actual or actual.id!=id:return false
	await probe.key(KEY_E)
	if main.ui.modal_layer.has_node("FieldAction"):await probe.key(KEY_SPACE)
	return true

func _spots() -> void:
	var g:=GameState
	var empty:=g.inventory.duplicate(true)
	g.inventory={"washi":g.STACK_MAX*g.bag_cap}
	check("full bag leaves the mint tips for later","背包" in VillageFood.gather("harvest_mint") and not VillageFood.spent("harvest_mint"))
	g.inventory=empty
	for id: String in VillageFood.PATCHES:
		var site: Array=VillageFood.PATCHES[id]
		var p: Vector2=site[1]
		var here:=Vector3(p.x,0.,p.y)
		here+=Vector3.LEFT*1.14 if id in ["harvest_rice","harvest_grass","harvest_mint"] else Vector3.BACK*1.19
		if id=="harvest_lime":here.z-=2.42
		await probe.move_to(here)
		var before:=g.count(site[0])
		await _press(id)
		var repeat:=VillageFood.gather(id)
		check(id+" grants exactly a day's harvest and updates the plant",g.count(site[0])==before+site[2] and "明早" in repeat and not main.world.harvest.harvests[id].visible)
	for id: String in VillageFood.SPOTS:
		var spot: Dictionary=VillageFood.SPOTS[id]
		var stand: Vector2=spot.stand
		await probe.move_to(Vector3(stand.x,0,stand.y))
		if not await _press(id):continue
		var panel: FishingPanel=main.ui.fishing_panel
		check(id+" opens the real angling HUD",is_instance_valid(panel) and panel.session.spot==id)
		if not is_instance_valid(panel):continue
		panel.set_process(false)
		var line:=panel.session
		var minute:=g.minute
		var bait:=g.count("fishing_bait")
		await probe.key(KEY_SPACE)
		line.wait_seconds=.01
		for j in 18:panel._process(.05)
		await probe.key(KEY_E)
		for j in 400:
			if line.state!=FishingSession.State.REEL:break
			panel._held=line.suggested_hold()
			panel._process(.05)
		check(id+" lands an identified catch for one bait and twelve minutes",line.state==FishingSession.State.LANDED and line.result.fish==spot.species[0] and g.count("fishing_bait")==bait-1 and is_equal_approx(g.minute-minute,12.) and panel._result_icon.texture!=null,line.message)
		await probe.frame("02_"+id)
		await probe.key(KEY_ESCAPE)
		check("put away the line after "+id,not g.input_locked() and not main.story.busy and main.world.harvest.get_node("Fishing_marker_"+id).visible)

func _grill() -> void:
	var g:=GameState
	var before:=g.coins
	var page: TrailVisit=await probe.visit("fire",24.64,95.5)
	if not page:return
	await probe.key(KEY_D)
	await probe.frame("03_grill")
	for i in range(2,VillageFood.FIRE.size()):
		await probe.key(KEY_D)
		var rid: String=VillageFood.FIRE[i]
		check(rid+" has a physical preview on the cart",is_instance_valid(page.cooking) and page.cooking.get_child_count()>0 and page.dish_index==i)
		await probe.frame("03_"+rid)
	await probe.key(KEY_D)
	await probe.key(KEY_D)
	await probe.key(KEY_E)
	probe.tick(page,10.)
	check("bad timing returns all the food and pays no wages",page.state=="result" and g.count("fish_crucian")==1 and g.count("grass_fish")==0 and g.coins==before)
	await probe.key(KEY_E)
	await probe.key(KEY_E)
	for i in 4:
		var duration:=2.25-.19*i
		probe.tick(page,duration*.5)
		await probe.key(KEY_SPACE)
		probe.tick(page,duration*.5+.001)
	check("four flips cook exactly one fish without claiming the daily shift",page.points==4 and g.count("grass_fish")==1 and g.count("lemongrass")==1 and g.count("fish_crucian")==0 and g.coins==before and not TrailLedger.book().has("grill_day"),page.detail.text)
	await probe.frame("04_result")
	await probe.key(KEY_ESCAPE)
	check("leave the cart with the original skewers visible",main.world.mountain.skewers.all(func(item: Node3D):return item.visible))

func _kitchen() -> void:
	main._put_in_room(HouseBuilder.ORIGIN+Vector3(-5.46,.06,2.24))
	await t.frames(6)
	await _press("house_stove")
	await t.frames(5)
	var tab:=main.ui.root.find_child("VillageMenu",true,false) as Button
	check("kitchen has a local menu",tab!=null)
	if tab:
		tab.button_pressed=true
		await t.frames(5)
		var ids: Array=[]
		var make: Button
		for button: Button in main.ui.panels._list.find_children("*","Button",true,false):
			if button.get_meta("batches",0)!=1:continue
			ids.append(button.get_meta("recipe_id",""))
			if ids.back()=="bamboo_rice":make=button
		check("all eight recipes on a dedicated kitchen page",ids.size()==8 and make and not make.disabled,ids)
		await probe.frame("05_menu")
		if make:make.pressed.emit()
		await t.frames(4)
		check("kitchen button mills exactly one meal from a bamboo tube and rice",GameState.count("bamboo_rice")==1 and GameState.count("bamboo_tube")==1)
	main.ui.close_modal()
	await t.frames(4)
	await main.exit_room()

func _feed() -> void:
	var g:=GameState
	var place:=CloudTrail.at(28.92,103.)
	await probe.move_to(place)
	var yard: VillageOrchard=main.world.harvest
	var first: Vector3=yard.hens[0].position
	var clear:=[100.,100.,100.,100.]
	var moved:=0.
	for tick in 96:
		yard._process(TAU/(96.*.72))
		moved=maxf(moved,first.distance_to(yard.hens[0].position))
		for i in yard.hens.size():
			var at: Vector3=yard.hens[i].position
			var xz:=Vector2(at.x,at.z)
			clear[0]=minf(clear[0],xz.distance_to(Vector2(33.54,100.43)))
			clear[1]=minf(clear[1],xz.distance_to(Vector2(30.1,103)))
			clear[2]=minf(clear[2],minf(minf(at.x-29.6,35-at.x),minf(at.z-98.73,103.75-at.z)))
			for j in i:clear[3]=minf(clear[3],at.distance_to(yard.hens[j].position))
	check("three moving hens clear the hut, feed bowl, fence and one another",moved>.70 and clear[0]>2.05 and clear[1]>.86 and clear[2]>.56 and clear[3]>.99,[moved,clear])
	var n:=g.count("rice")
	await _press("harvest_coop")
	VillageFood.gather("harvest_coop")
	check("one feed per day and visible feed",g.count("rice")==n-1 and main.world.harvest.seed.visible)
	var saved:=g.save_game()
	g.new_game()
	var restored:=g.load_game()
	g.clock_paused=true
	check("same day SQLite reload prevents duplicate harvest and feed",saved and restored and VillageFood.spent("harvest_mint") and int(VillageFood.coop().get("fed",-1))==g.day)
	var slept:=g.advance_day()
	await t.frames(4)
	check("sleep regrows herbs and fills the chicken basket",slept and not VillageFood.spent("harvest_mint") and main.world.harvest.harvests.harvest_mint.visible and main.world.harvest.eggs.visible)
	await probe.move_to(place)
	await _press("harvest_coop")
	check("first morning yields one egg",g.count("egg")==1 and not VillageFood.ready())
	await _press("harvest_coop")
	g.advance_day()
	await t.frames(3)
	var bag:=g.inventory.duplicate(true)
	g.inventory={"washi":g.STACK_MAX*(g.bag_cap-1)}
	var text:=VillageFood.gather("harvest_coop")
	check("a two-item harvest is atomic with one slot free","放不下" in text and not g.has("egg") and VillageFood.ready(),text)
	g.inventory=bag
	await probe.move_to(place)
	await _press("harvest_coop")
	check("second tending yields an egg and a chicken portion",g.count("egg")==2 and g.count("hill_chicken")==1 and not VillageFood.ready())
	var made:=g.craft("lime_chicken")=="" and g.craft("leaf_feast")==""
	check("combine real gathered chicken, herbs, bamboo rice and leaf into two meals",made and g.count("leaf_feast")==2 and not g.has("bamboo_rice") and not g.has("lime_chicken"))
	check("eat one portion, give one to a neighbour",DailyLife.eat_food("leaf_feast")=="" and g.give_gift("haru","leaf_feast")>=2 and g.count("leaf_feast")==0)

func _meals() -> void:
	var g:=GameState
	g.new_game()
	g.clock_paused=true
	var missing: Array=[]
	for id: String in FishArt.VILLAGE:
		var art:=UITheme.icon_texture(id)
		if not art or not g.items_db.has(id):missing.append(id)
		if not g.item(id).has("dish"):continue
		var recipe:=g.recipe(id)
		for item: String in recipe.inputs:g.add_item(item,recipe.inputs[item],true)
		var made:=g.craft(id)
		if made!="" or not MealModels.can_display(id) or not DailyLife.edible(id) or g.unit_price(id,1.)<=0:missing.append([id,made])
		g.inventory.clear()
	check("all local ingredients have art and all dishes can be plated, eaten or sold",missing.is_empty() and g.zukan.dishes.size()==8,missing)
	await t.frames(1)
