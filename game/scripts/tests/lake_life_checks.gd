extends RefCounted
## Use the live materials, imported meshes and real fishing controls.
var t: Node
var main: Node

func _init(runner: Node) -> void:
	t = runner
	main = runner.main

func check(label: String, ok: bool, detail: Variant = "") -> void:
	t.check("LAKE_LIFE", label, ok, str(detail))

func run() -> void:
	var lake: Node3D = main.world.farm.lakeside
	var land := lake.get_node("Distant_grass_land") as MeshInstance3D
	check("distant land stays below the deep bed", land.position.y < -2.75, land.position.y)
	var edges := 0
	var paths := 0
	for strip: MeshInstance3D in lake.find_children("Shore_or_path_*", "MeshInstance3D", false, false):
		var mat := strip.material_override as ShaderMaterial
		if strip.get_meta("walkable_ribbon"):
			if mat.get_shader_parameter("shore") != true: paths += 1
		elif mat.get_shader_parameter("shore") == true: edges += 1
	check("only the three decorative beaches clip at the waterline", edges == 3 and paths == 3, [edges, paths])
	var water: ShaderMaterial = main.world.farm.water_mat
	check("production water reflects the current sky and scene", water.get_shader_parameter("sky_drift") != null and water.get_shader_parameter("scene_reflections") != null)
	var pier := lake.get_node_or_null("P_fishing_pier")
	check("dedicated pier has piles and a fishing apron", pier != null and pier.find_child("Piles*",true,false) != null and pier.find_child("Deck*",true,false) != null)
	var arrow_count := 0
	var signs := 0
	for post: Node3D in main.world.find_children("*", "Node3D", true, false):
		if str(post.get_meta("model_id","")) not in ["P_signpost","R09"]: continue
		signs += 1
		for arrow: MeshInstance3D in post.find_children("Arrow_*","MeshInstance3D",true,false):
			var ink := arrow.get_active_material(0) as ShaderMaterial
			if ink and ink.get_shader_parameter("letters") is Texture2D and arrow.mesh.get_faces().size() >= 132 and arrow.has_meta("engraved_text"):
				arrow_count += 1
	check("all direction boards have bevels and actual ink masks", signs == 4 and arrow_count == 13, [signs, arrow_count])
	_panel_skin()
	await _float_and_controls()
	_fish_reports()
	await _visits()

func _panel_skin() -> void:
	var board := (load("res://assets/models/P02.glb") as PackedScene).instantiate()
	var winding := Vector2.ZERO
	for part: MeshInstance3D in WorldBuilder.find_meshes(board):
		for surface: int in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for k: int in range(0, ix.size(), 3):
				var a := pos[ix[k]]
				var b := pos[ix[k+1]]
				var c := pos[ix[k+2]]
				var center := (a+b+c)/3.0
				if absf(center.z-.08) > .0005 or not Rect2(.07,.77,.58,.82).has_point(Vector2(center.x,center.y)): continue
				var area := absf((b-a).cross(c-a).z)*.5
				if (uv[ix[k+1]]-uv[ix[k]]).cross(uv[ix[k+2]]-uv[ix[k]]) > 0: winding.x += area
				else: winding.y += area
	board.free()
	check("bare P02 front has one continuous UV orientation", winding.x + winding.y > .40 and minf(winding.x,winding.y)<.001, winding)

func _float_and_controls() -> void:
	var view := FishingView.new()
	main.add_child(view)
	view.setup(main.player, FarmBuilder.ORIGIN + Vector3(94.5,LakesideLayout.WATER_Y,32.5))
	var panel := FishingPanel.new()
	main.add_child(panel)
	panel.setup("fish_pier",view)
	panel.set_process(false)
	panel._process(0.0)
	check("ready screen leaves the water clear", not panel.progress_bar.is_visible_in_tree() and not panel.tension_bar.is_visible_in_tree())
	panel.session.state = FishingSession.State.REEL
	panel.session.reel_progress = .80
	view._render_view(panel.session)
	check("line winds horizontally along the water", absf(view.bobber.global_position.y-LakesideLayout.WATER_Y)<.14, view.bobber.global_position)
	check("no floating result sticker in the world", view.find_children("*","Sprite3D",true,false).is_empty())
	panel._process(0.)
	check("reel alone displays both gauges and the moving target", panel.track.visible and panel.bars.visible)
	panel.session.state = FishingSession.State.LANDED
	panel.session.result = {"fish":"fish_carp","cm":35.4,"new_record":true,"sell":32}
	panel._process(0.)
	check("catch is in the bag, not a payment or a duplicate overlay", panel._result_icon.visible and not panel.track.visible and not panel.bars.visible and "已入包" in panel.detail_label.text and "可售" in panel.detail_label.text)
	panel.finish()
	panel.queue_free()
	await t.frames(2)

func _fish_reports() -> void:
	var G := GameState
	var before := G.fishing.duplicate(true)
	var morning := G.spot_fish_hint("fish_bend",10.,"sunny")
	var rain := G.spot_fish_hint("fish_bend",10.,"rain")
	var noon := G.spot_fish_hint("fish_bend",12.,"rain")
	check("the bend reports the actual trout window and rain weights", "虹鳟" in morning and "雨天" not in morning and "虹鳟（雨天活跃）" in rain and noon=="可能遇到香鱼",[morning,rain,noon])
	var exact := true
	for id: String in LakesideLayout.SPOTS:
		for hour: int in [7,10,12,17,21]:
			for weather: String in ["sunny","rain"]:
				var ids: Array = G.spot_fish_pool(id,hour,weather).map(func(f: Dictionary):return f.id)
				var words := G.spot_fish_hint(id,hour,weather)
				for species: String in G.fish_db:
					if (str(G.fish_db[species].name) in words) != ids.has(species): exact=false
	check("four spots at five hours in two weathers match the catch tables without a ticket",exact and G.fishing==before)
	var lake: LakesideBuilder = main.world.farm.lakeside
	lake.sync_fish_reports(600,"rain",true)
	var sites: PackedVector4Array = lake.water_mat.get_shader_parameter("fish_sites")
	lake.sync_fish_reports(720,"rain",false)
	var later: PackedVector4Array = lake.water_mat.get_shader_parameter("fish_sites")
	check("visible fish activity follows the casting target and expires",sites.size()==4 and Vector2(sites[1].x,sites[1].y)==LakesideLayout.SPOTS.fish_bend["float"] and sites[1].z>later[1].z,sites)
	var pond: ShaderMaterial=main.world.harvest.pond_water
	var pond_sites: PackedVector4Array=pond.get_shader_parameter("fish_sites")
	var aligned:=pond_sites.size()==4 and pond_sites[3].z==0.
	var spots:=VillageFood.all_spots()
	for i in spots.size():
		var id: String=spots.keys()[i]
		var active:=not G.spot_fish_pool(id,12.,"rain").is_empty()
		aligned=aligned and Vector2(pond_sites[i].x,pond_sites[i].y)==spots[id]["float"] and (pond_sites[i].z>0.)==active
	lake.sync_fish_reports(G.DAY_END,"rain",true)
	var quiet: PackedVector4Array=pond.get_shader_parameter("fish_sites")
	for slot in quiet:aligned=aligned and slot.z==0.
	check("pond ripples follow three actual floats and stop before closing",aligned,pond_sites)
	lake.sync_fish_reports(G.minute,G.weather,true)
	var profile := PerformanceMode.profile
	PerformanceMode.configure("eco")
	var simple: bool = lake.water_mat.get_shader_parameter("scene_reflections")==false and pond.get_shader_parameter("scene_reflections")==false
	PerformanceMode.configure("balanced")
	check("eco keeps the panorama while disabling scene reflections",simple and lake.water_mat.get_shader_parameter("scene_reflections")==true and pond.get_shader_parameter("scene_reflections")==true and lake.water_mat.get_shader_parameter("sky_day") is Texture2D)
	PerformanceMode.configure(profile)

func _visits() -> void:
	var G := GameState
	var saved := G.to_dict().duplicate(true)
	var old_region: String = main.world.region
	var old_at: Vector3 = main.player.global_position
	var choices: Array = main.ui.auto_choices.duplicate()
	G.new_game()
	G.clock_paused = true
	G.quests["Q00"] = {"state":"done","step":2}
	main.world.set_region("town")
	G.day = 3
	G.minute = 720
	G.weather = "sunny"
	main.update_npcs(true)
	DailyLife.track("card")
	var story: Story = main.story
	check("Ren working inside routes from the street to the bakery door",main.shopkeeper_present("bakery") and story.marker_target()==story._point("bakery") and "正门" in DailyLife.hint("card"))
	await main.enter_interior("bakery")
	check("the same tracking pin goes to the real indoor card",main.room_kind=="bakery" and story.marker_target()==story._point("life_bakery_card_in"))
	await main.exit_interior()
	G.minute = 1130
	check("closed bakery names the next opening","明天 07:00" in DailyLife.hint("card"),DailyLife.hint("card"))
	while G.weekday()!=6: G.day+=1
	G.minute = 750
	check("Sunday errand gives the actual return time","14:00" in DailyLife.hint("card"),DailyLife.hint("card"))
	G.day=3
	G.minute=600
	main.update_npcs(true)
	DailyLife.clear_tracking()
	DailyLife.begin("tea")
	DailyLife.finish_tea(1,false)
	check("memory records the chosen tea and rest", "常温" in DailyLife.memory("tea") and "歇" in DailyLife.memory("tea"))
	var table: StoryNeighbourMeals = story.neighbours
	table.view.sync_state()
	G.borrow_fishing_kit()
	var start := G.begin_fishing("fish_bend",.99,.5)
	var landed := G.land_fish(int(start.ticket),.7)
	check("morning at the bend produces a real cookable fish",landed.get("fish","")=="fish_trout" and G.count("fish_trout")==1,landed)
	var before := G.to_dict().duplicate(true)
	var sold := G.sell_produce("fish_trout",1,1.)
	var sale := G.to_dict().duplicate(true)
	G.from_dict(sale)
	check("selling records the actual receipt without a meal",sold>0 and G.fishing.get("last_sale",{}).get("coins",0)==sold and not DailyLife.state().has("shared_fish"))
	G.from_dict(before)
	G.clock_paused = true
	G.add_item("rice",1,true)
	G.add_item("soy_sauce",1,true)
	var at := G.minute
	var error := G.craft("trout_rice")
	check("trout rice uses one fish and thirty minutes",error.is_empty() and G.count("fish_trout")==0 and G.count("trout_rice")==1 and is_equal_approx(G.minute-at,30.),error)
	var cooked := G.to_dict().duplicate(true)
	DailyLife.eat_food("trout_rice")
	check("eating alone cannot make a resident remember it",G.count("trout_rice")==0 and not DailyLife.state().has("shared_fish") and DailyLife.state().get("last_fish_dish","")=="trout_rice")
	G.from_dict(cooked)
	G.clock_paused=true
	main.player.global_position=Vector3(14.2,.05,16.6)
	main.update_npcs(true)
	var haru: NPC=main.npcs.haru
	haru.set_home(true)
	var why := DailyLife.share_catch("trout_rice",table)
	check("absent neighbour cannot take a portion",not why.is_empty() and G.has("trout_rice") and not DailyLife.state().has("shared_fish"))
	haru.set_home(false)
	haru.place(Vector3(14.6,0,16.1),0)
	table.view.sync_state()
	main.ui.auto_choices=[0,1]
	await story.interact(t.point("life_tea"))
	check("declining at the real choice leaves the plate intact",G.count("trout_rice")==1 and not DailyLife.state().has("shared_fish") and main.ui.auto_choices.is_empty())
	main.ui.auto_choices=[0,0]
	await story.interact(t.point("life_tea"))
	check("a finished table action consumes one dish and remembers only Haru",G.count("trout_rice")==0 and DailyLife.state().get("shared_fish",{}).get("who","")=="haru" and DailyLife.recollection("haru").is_empty(),DailyLife.state().get("shared_fish",{}))
	G.add_item("trout_rice",1,true)
	check("a repeated finish cannot take another portion",not DailyLife.share_catch("trout_rice",table).is_empty() and G.count("trout_rice")==1)
	G.save_game()
	G.flags.erase("daily_life")
	G.load_game()
	G.clock_paused=true
	G.day+=1
	check("only the actual taster recalls the dish after save and a new day","虹鳟炊饭" in DailyLife.recollection("haru") and DailyLife.recollection("ren").is_empty() and "虹鳟炊饭" in DailyLife.memory("tea"))
	await story.daily.recall_meal()
	main.ui.dialogue_end()
	check("the next-day conversation is consumed once",DailyLife.recollection("haru").is_empty() and DailyLife.state().get("shared_fish",{}).get("recalled",false))
	G.from_dict(saved)
	G.clock_paused=true
	main.ui.auto_choices=choices
	main.world.set_region(old_region)
	main.player.global_position=old_at
	main.update_npcs(true)
	await t.frames(3)
