extends RefCounted
## Check the assembled models and the two different notes in real game state.
var t: Node
var main: Node

func _init(runner: Node) -> void:
	t = runner
	main = runner.main

func check(label: String, ok: bool, details := "") -> void:
	t.check("RONGWAN",label,ok,details)

func run() -> void:
	var old: Dictionary = GameState.to_dict().duplicate(true)
	var world: WorldBuilder = main.world
	var original_clock := GameState.clock_paused
	var room: Dictionary = {"inside":main.in_room, "kind":main.room_kind, "region":world.region,
		"indoor":world.indoor, "public":world.public_interior_kind}
	# A new state clears the placement list, but only rebuilding removes the
	# previously loaded slot's furniture and its bodies from the physics world.
	GameState.new_game()
	GameState.clock_paused = true
	GameState.minute = 600
	main.in_room = false
	main.room_kind = ""
	main.placement.rebuild()
	world.set_region("town")
	world.set_indoor_look(false)
	world.update_time(GameState.minute,"sunny",true)
	var home := world.get_node("Y03_stilt_home") as Node3D
	var post := world.get_node("Y04_postbox") as Node3D
	var letter := post.get_node("GrandmasEnvelope") as MeshInstance3D
	var tree := world.get_node("T05_old_shade_tree/Y01_banyan") as Node3D
	var plant := world.get_node("BananaGardens/Banana_00_0") as Node3D
	var leaf := WorldBuilder.find_meshes(plant)[0].get_active_material(0) as ShaderMaterial
	check("the three support columns, aerial roots, spreading limbs and moving canopy coexist",tree.find_children("Buttress_*","MeshInstance3D",true,false).size()==3 and tree.has_node("Fig_AerialRoots") and tree.has_node("Fig_Limbs") and tree.has_node("Fig_Basal") and tree.get_node("Foliage_RainCrown").get_active_material(0) is ShaderMaterial)
	await verify_ground(world,tree)
	await layout_view(tree.get_parent())
	var roots_ok := true
	for root: MeshInstance3D in tree.find_children("Buttress_*","MeshInstance3D",true,false):
		var bounds := root.get_aabb()
		var surface := root.get_active_material(0) as StandardMaterial3D
		roots_ok = roots_ok and bounds.position.y < 0 and bounds.end.y > 4.0 and surface != null and surface.albedo_texture != null and not surface.emission_enabled
	check("all buttresses meet the ground and retain their lit original texture",roots_ok)
	check("banana gardens retain the diffuse image when wind is active",world.get_node("BananaGardens").get_child_count() >= 30 and leaf != null and leaf.get_shader_parameter("albedo_tex") != null and leaf.get_shader_parameter("albedo_color").g > .5)
	check("the family house has open framing, real stair geometry and three wind-animated yarn colours",home.has_node("Footings_and_frame") and home.has_node("Hipped_tile_roof") and home.has_node("Veranda_and_steps") and home.get_meta("summer_cloth_surfaces",0) >= 3)
	var mat := world.house.get_node_or_null("TeaMat") as MeshInstance3D
	check("living room uses a woven tea area with wood floor around it",mat!=null and mat.material_override is ShaderMaterial and HouseBuilder.surface_at(HouseBuilder.ORIGIN+Vector3(2.4,0,-1.25))=="tatami" and HouseBuilder.surface_at(HouseBuilder.ORIGIN+Vector3(5.5,0,-1.25))=="wood")
	var green := false
	var box := post.get_node("Green_gate_box") as MeshInstance3D
	for surface in box.mesh.get_surface_count():
		var paint := box.get_active_material(surface) as StandardMaterial3D
		if paint and paint.resource_name == "Jade enamel":
			green = paint.albedo_color.g > paint.albedo_color.r + .15
	check("a single green gate mailbox shows the arrival envelope",green and letter.visible and not world.has_node("H07"))
	for id: String in ["S01","S05","S06"]:
		var building := world.get_node(id)
		var nameplate := building.get_node("RongwanName") as Label3D
		var current: bool = nameplate.visible and nameplate.text == {"S01":"榕湾小卖部","S05":"榕湾邮局","S06":"村活动室"}[id]
		for original in building.find_children("Lettering_*","MeshInstance3D",true,false):
			if "__display" not in str(original.name): current = current and not original.visible
		check(id+" has one current, supported nameplate",current and nameplate.position.z>3.0,nameplate.text)
	var shelter := world.farm.get_node("Y05_shelter") as Node3D
	check("the riverside sun plaques are inside the shelter and within reach",shelter.has_node("Painted_suns") and shelter.position.distance_to(Vector3(-6.6,0,25.3)) < 1.6)
	var market: Node3D = world.fest_nodes.natsumatsuri
	var hanging := 0
	for piece in market.get_children():
		if piece.has_meta("sunflower"): hanging+=1
	check("the new stage and three hanging cloth charms are in the market lifecycle",market.has_node("Y06_market_stage/Night_market_weaving") and hanging == 3,str(hanging))
	for who: String in ["mio","sora","ren","haru","kazuko","tanaka","aoi"]:
		var model: Node3D = main.player.model if who=="sora" else main.npcs[who].model
		var meshes := WorldBuilder.find_meshes(model)
		var part: MeshInstance3D = meshes[0]
		var sk := model.find_child("Skeleton3D",true,false) as Skeleton3D
		var skin_format: int = Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS
		var painted := part.get_active_material(0) as StandardMaterial3D
		var good := meshes.size()==1 and part.mesh.get_surface_count()==1 and part.skin != null and part.skin.get_bind_count()==52 and sk.get_bone_count()==52
		good = good and part.mesh.surface_get_format(0)&skin_format == skin_format and painted != null and painted.albedo_texture != null
		check(who+" has one textured, weighted Agentic body",good and model.get_meta("rongwan_wardrobe","")==who and model.has_meta("village_rig"))
		if who=="mio": verify_flower(part,sk)
	if OS.get_cmdline_user_args().has("--only=rongwan"):
		var fixture := preload("res://scripts/tests/wardrobe_fixture.gd").new()
		fixture.mount(main,["mio"])
		await skirt_sweep()
		fixture.restore()
	await main.story._i_mailbox()
	check("the letter from Yuxiang disappears when the key is collected, before the closet opens",not letter.visible and GameState.at_step("Q00","enter_home") and GameState.count("house_key")==1 and not Progress.found("col_letter"))
	GameState.advance("Q00","enter_home")
	await main.story.lore._zelkova()
	check("seeing the tree unlocks only its own memory and leaves the reply pending",StoryKnowledge.presented("tree") and not StoryKnowledge.presented("promise") and not GameState.flags.has("banyan_reply"))
	main.story.lore._unlock_box()
	main.ui.auto_choices = [0]
	await main.story.lore._closet()
	await main.story.lore._zelkova()
	check("returning after the unsent letter answers the question about aerial roots",Progress.found("col_letter") and GameState.flags.get("banyan_reply",false) and main.ui.dlg_text.text.contains("挨着了"))
	var reloaded: bool = GameState.load_game()
	await main.story.lore._zelkova()
	check("the reply persists and cannot displace ordinary tree dialogue twice",reloaded and GameState.flags.get("banyan_reply",false) and not main.ui.dlg_text.text.contains("挨着了"))
	GameState.from_dict(old)
	GameState.clock_paused = original_clock
	main.in_room = room.inside
	main.room_kind = room.kind
	main.placement.rebuild()
	world.set_region(room.region)
	world.set_indoor_look(room.indoor,room.public)
	world.update_time(GameState.minute,GameState.weather,true)
	await t.frames(3)

func verify_flower(part: MeshInstance3D, sk: Skeleton3D) -> void:
	# The new flower belongs to the actual head surface. Check the golden
	# centre and the off-white petals on the player's left temple in bind space.
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/models/RV_mio_Dai_mio.png"))
	var surface := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
	var head := LivingPose.bone(sk,"head")
	var coloured := 0
	var petals := 0
	var joint := -1
	for k in part.skin.get_bind_count():
		if sk.find_bone(part.skin.get_bind_name(k))==head or part.skin.get_bind_bone(k)==head: joint = k
	if not image.is_empty():
		for i in points.size():
			var v := points[i]
			if v.x < .07 or v.y < 1.43 or v.y > 1.49 or v.z < .04: continue
			var tone := image.get_pixelv(Vector2i(uv[i]*Vector2(image.get_size())))
			var weight := 0.
			for j in 4:
				if bones[4*i+j]==joint: weight+=weights[4*i+j]
			if weight<.94: continue
			if tone.r8>185 and tone.g8>135 and tone.b8<tone.g8-.23*tone.r8: coloured+=1
			if tone.r8>220 and tone.g8>195 and tone.b8>165: petals+=1
	check("the flower centre and petals are textured on the moving head",joint>=0 and coloured>80 and petals>40,"%d gold, %d ivory"%[coloured,petals])

func skirt_sweep() -> void:
	var actor: NPC = main.npcs.mio
	actor.set_process(false)
	actor.set_home(false)
	actor.global_position = Vector3(-8,.010,-10)
	actor.set_yaw(0)
	var skeleton := actor.model.find_child("Skeleton3D",true,false) as Skeleton3D
	var probe: SkeletonModifier3D = load("res://scripts/tools/garment_qa_pose_probe.gd").new()
	skeleton.add_child(probe)
	probe.call("prepare",actor.model)
	var sampler: RefCounted = load("res://scripts/tests/garment_local_checks.gd").new(t)
	for phase: float in [.125,.115,.135,.105,.145]:
		var result: Dictionary = await sampler.sample(actor,probe,"dance",phase)
		var depth := float(result.get("max_penetration_m",INF))
		check("skirt, dance phase %.3f" % phase,result.get("fresh",false) and result.covered_body_vertices>500 and depth<=.005,"%.6fm" % depth)
	# Repeat the original problem frame from the authored rig, with every
	# production modifier disabled. Reuse the independent final-pose probe.
	var active: Dictionary = {}
	for child in skeleton.get_children():
		if child is SkeletonModifier3D and child != probe:
			active[child] = child.active
			child.active = false
	var raw: Dictionary = await sampler.sample(actor,probe,"dance",.125)
	check("authored dance hem clears the forward thigh with helpers off",raw.get("fresh",false) and raw.covered_body_vertices>500 and raw.max_penetration_m<=.005,str(raw.get("max_penetration_m")))
	for modifier in active: modifier.active = active[modifier]
	probe.queue_free()

func verify_ground(world: WorldBuilder, tree: Node3D) -> void:
	var bed := tree.get_node_or_null("Rain_garden") as MeshInstance3D
	# Fallen leaves extend beyond the soil. Only the actual earthen rim
	# should be compared to the bench footprint and paving height.
	var planted := false
	var rim := AABB()
	if bed:
		for i in bed.mesh.get_surface_count():
			if bed.get_active_material(i).resource_name!="Wet soil": continue
			var vertices: PackedVector3Array = bed.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p in vertices: rim = rim.expand(p)
			planted = rim.size.x>4.0 and rim.position.y<0. and rim.end.y>0.
			for seat: Node3D in world.find_children("OldTreeSeat_*","Node3D",false,false):
				var bench := seat.global_transform*WorldBuilder.local_aabb(seat)
				for p in vertices:
					if bench.grow(.015).has_point(bed.to_global(p)): planted = false
	var clear := true
	var samples := 0
	for column: MeshInstance3D in tree.find_children("Buttress_*","MeshInstance3D",true,false):
		var shape := tree.get_node_or_null("RootGuards/"+str(column.name)) as CollisionShape3D
		if not shape or not shape.shape is CylinderShape3D:
			clear = false
			continue
		var guard := shape.shape as CylinderShape3D
		var vertices: PackedVector3Array = column.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var local_point := shape.to_local(column.to_global(vertex))
			if absf(local_point.y)>.725: continue
			samples += 1
			clear = clear and Vector2(local_point.x,local_point.z).length() <= guard.radius+.005
		clear = clear and guard.radius<.53 and (shape.get_parent() as StaticBody3D).collision_layer==WorldBuilder.L_SOLID
	check("root bed meets the paving without covering either bench",planted and rim.size.x<5.5,str(rim))
	check("all three pillars block walking through their trunks at body height",clear and samples>100,str(samples))
	await t.frames(3)
	var space := tree.get_world_3d().direct_space_state
	var blocked: Array[String] = []
	var capsule: CapsuleShape3D
	for node in main.player.get_children():
		if node is CollisionShape3D and node.shape is CapsuleShape3D:
			capsule = node.shape
			break
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = WorldBuilder.L_SOLID | WorldBuilder.L_PLACED | WorldBuilder.L_BLOCK
	for target: Vector3 in [Vector3(4,.865,4.6),Vector3(1.6,.865,8.1),Vector3(6.4,.865,8.1)]:
		for i in 11:
			query.transform = Transform3D(Basis.IDENTITY,Vector3(target.x,.865,3.95).lerp(target,i*.1))
			for hit in space.intersect_shape(query,1):
				blocked.append("%s %s"%[query.transform.origin,hit.collider.get_path()])
	check("avatar can approach the letter reply and both shaded seats",blocked.is_empty(),str(blocked))
	var lamps: Array = world.garden_lamp_cores
	world.update_time(600,"sunny",true)
	var daylight: Array[float] = []
	var evening: Array[float] = []
	for core in lamps: daylight.append(core.emission_energy_multiplier)
	world.update_time(1250,"sunny",true)
	for core in lamps: evening.append(core.emission_energy_multiplier)
	world.update_time(600,"sunny",true)
	check("three path lamps and all seventeen lantern pairs including eight in the north turn on at dusk",lamps.size()==3+(9+8)*2 and daylight.max()<.02 and evening.min()>.3,"day=%s evening=%s"%[daylight,evening])

func layout_view(tree: Node3D) -> void:
	var layout: PlacementSystem = main.placement
	var old := GameState.to_dict().duplicate(true)
	var follow := main.get_viewport().get_camera_3d() as Camera3D
	var canopy := tree.get_node("Y01_banyan/Foliage_RainCrown") as MeshInstance3D
	var before := canopy.global_transform
	GameState.add_item("picnic_table",1,true)
	GameState.add_item("bench",1,true)
	layout.enter()
	await t.frames(3)
	var camera := layout.cam
	var obscuring: Array[String] = []
	for part: MeshInstance3D in WorldBuilder.find_meshes(tree):
		if not part.is_visible_in_tree() or (part.layers & camera.cull_mask)==0: continue
		var bounds := part.global_transform * part.get_aabb()
		if bounds.end.y>2.0: obscuring.append(str(part.name))
	check("overhead layout can see the opening table and bench through the tall tree",layout.active and camera.current and obscuring.is_empty(),str(obscuring))
	var symbol := layout.overlay.get_node_or_null("BanyanMapSymbol") as Node3D
	var largest := 0.0
	var real_crown := false
	if symbol:
		for part: MeshInstance3D in WorldBuilder.find_meshes(symbol):
			real_crown = real_crown or (part.mesh==canopy.mesh and part.is_visible_in_tree() and (part.layers & camera.cull_mask)!=0)
			for i in 8:
				var p := part.to_global(part.get_aabb().get_endpoint(i))
				var ray := p-camera.global_position
				var ground := camera.global_position-ray*(camera.global_position.y/ray.y)
				largest = maxf(largest, Vector2(ground.x,ground.z).distance_to(Layout.NOGO_CIRCLES[0][0]))
	check("the map tree projects entirely inside its actual no-build circle",real_crown and largest>1.0 and largest<=float(Layout.NOGO_CIRCLES[0][1]),str(largest))
	var reached := true
	for entry: Array in [["picnic_table",7.0,4.0],["bench",2.5,10.5]]:
		layout._select(entry[0])
		layout._mouse = camera.unproject_position(Vector3(entry[1],0,entry[2]))
		layout._update()
		reached = reached and layout.try_place()
	await t.frames(2)
	check("the last borrowed seat clears the old green placement prompt",reached and layout.item_id=="" and not layout.foot.visible and not main.ui.place_msg.text.contains("可以放在这里"),main.ui.place_msg.text)
	layout.exit()
	await t.frames(2)
	check("leaving the grid immediately restores the full crown and removes the miniature",follow.current and canopy.is_visible_in_tree() and (canopy.layers & follow.cull_mask)!=0 and canopy.global_transform==before and not layout.overlay.has_node("BanyanMapSymbol"))
	layout.enter("space")
	await t.frames(2)
	var area := Rect2(SummerSpace.AREA[0],SummerSpace.AREA[1],SummerSpace.AREA[2]-SummerSpace.AREA[0],SummerSpace.AREA[3]-SummerSpace.AREA[1])
	var blocked: Array[String] = []
	for plant: Node3D in main.world.get_node("BananaGardens").get_children():
		for leaf: MeshInstance3D in WorldBuilder.find_meshes(plant):
			for vertex: Vector3 in leaf.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var p := leaf.to_global(vertex)
				var ray := p-camera.global_position
				var hit := camera.global_position-ray*(camera.global_position.y/ray.y)
				if area.has_point(Vector2(hit.x,hit.z)):
					blocked.append(str(plant.name))
					break
	check("southern festival grid stays clear of foreground bananas and shows the tree landmark",layout.active and layout.overlay.has_node("BanyanMapSymbol") and blocked.is_empty(),str(blocked))
	layout.exit()
	GameState.from_dict(old)
	main.placement.rebuild()
	await t.frames(2)
