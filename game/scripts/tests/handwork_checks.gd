extends "res://scripts/tests/field_play_checks.gd"
## Follow the actual E / G routes. Sample the player rig and world props during
## the interaction, and check what survives returning to the journal.
func exercise(runner: Node) -> void:
	var old:=GameState.to_dict().duplicate(true)
	var paused:=GameState.clock_paused
	var controls: RefCounted=load("res://scripts/tests/mountain_checks.gd").new(runner)
	await run(runner,controls)
	GameState.from_dict(old)
	GameState.clock_paused=paused
	await runner.frames(4)

func check(label: String,ok: bool,why: Variant="") -> void:
	t.check("HANDWORK",label,ok,str(why))

func _watch(action: FieldAction,expected: String) -> void:
	if not action:return
	var wrists:=preload("res://scripts/tests/wrist_checks.gd").new()
	var motion: FieldMotion
	var main_cam: Camera3D=action.previous
	var planted: Vector3=Vector3.INF
	var shifted:=0.
	var spare:=INF
	var reach:=INF
	var complete:=false
	var photos:=0
	var stable:=true
	var nozzle:=0.
	var tilt:=0.
	var rim:=INF
	var lifted:=0.
	var stem_gap:=0.
	var before_lift:=INF
	var moving_plant: MeshInstance3D
	var place_error:=0.
	var on_rail:=true
	var approach_frames:=0
	var grasp_error:=INF
	var contact:=INF
	var count:=0
	var low:=INF
	var phase:=0.
	var on_ground:=true
	for frame in 660:
		if not is_instance_valid(action) or action.done:break
		motion=action.worker
		if motion:wrists.watch(motion,t)
		if expected=="collect" and (not motion or motion.phase<.38):
			if not motion or motion.updates==0:approach_frames+=1
			var held:=action.tool
			on_rail=on_rail and held!=null and held==action.yard.eggs and held.is_visible_in_tree()
			if held:
				place_error=maxf(place_error,held.to_global(Vector3(0,.707,0)).distance_to(action.goal))
				on_rail=on_rail and held.global_basis.x.normalized().dot(Vector3.FORWARD)>.999
				var seen:=0
				for egg in held.get_children():
					if egg.is_visible_in_tree():seen+=1
				on_rail=on_rail and seen==2
		if motion and motion.updates>0:
			phase=motion.phase
			if planted==Vector3.INF:planted=main.player.global_position
			shifted=maxf(shifted,main.player.global_position.distance_to(planted))
			on_ground=on_ground and main.player.is_on_floor()
			if action.bed:
				var distance:=absf((planted-action.bed.global_position).dot(action.facing))
				spare=minf(spare,distance-.816-motion.knee_front)
			if expected=="pick" and phase>.394 and phase<.465 and is_instance_valid(action.greens):
				before_lift=minf(before_lift,motion.palm_world.L.distance_to(action.greens.global_position+Vector3.UP*.046))
			if expected=="pick" and phase>.58 and phase<.86:
				moving_plant=action.greens
				if is_instance_valid(moving_plant) and moving_plant.get_parent()==action and moving_plant.get_meta("model_id","")=="HW_greens":
					var root: Vector3=moving_plant.to_global(Vector3(0,moving_plant.get_aabb().position.y,0))
					lifted=maxf(lifted,root.y-action.goal.y)
					var up:=moving_plant.global_basis.y.normalized()
					stem_gap=maxf(stem_gap,(moving_plant.global_position+up*.046).distance_to(motion.palm_world.L))
			if expected=="collect":
				if phase>=.38 and phase<.415:grasp_error=minf(grasp_error,motion.palm_world.R.distance_to(action.goal))
			if phase>(.389 if expected=="collect" else .32) and phase<.73:
				photos+=1
				stable=stable and action.lens.current and motion.tool.mesh is ArrayMesh and motion.tool.visible and motion.palm_world.size()==2 and motion.foot_error<.008 and motion.hand_error<.008
				if expected in ["drink","water"]:
					var local:=motion.tool.to_local(motion.palm_world.L)
					rim=minf(rim,-local.y)
					tilt=maxf(tilt,1.-motion.tool.global_basis.y.normalized().dot(Vector3.UP))
					nozzle=maxf(nozzle,motion.outlet.distance_to(motion.tool.to_global(FieldProps.ROSE)))
				low=minf(low,motion.shoulder_height)
				reach=minf(reach,motion.outlet.distance_to(action.goal))
				if action.stream:count=maxi(count,action.stream.launched)
				elif action.bed:contact=minf(contact,motion.outlet.y-action.goal.y)
			complete=complete or action.applied
		await t.frames(1)
	await t.frames(3)
	var report: Array=[photos,low,shifted,reach,contact if contact!=INF else 0.,count,phase,wrists.report()]
	var screen:=Rect2(Vector2.ZERO,main.ui.root.size).grow(.5)
	check(expected+" restores a centred panel",screen.encloses(book.pane.get_global_rect()),book.pane.get_global_rect())
	check(expected+" holds the imported handle with aligned wrists and planted feet",wrists.aligned() and stable and on_ground and shifted<.013 and photos>1,report)
	check(expected+" returns to the same journal camera",phase>.85 and complete and book.pane.visible and main_cam.current and GameState.input_locked() and main.player.auto_move.is_zero_approx(),report)
	if expected in ["drink","water"]:check(expected+" left hand braces below the base and the stream starts at the moving rose",nozzle<.004 and tilt>.24 and rim>.84,[nozzle,rim,tilt])
	if expected in ["sow","pick"]:check(expected+" keeps both knees clear of the planted row",spare>.079,spare)
	if expected=="collect":
		check("the same basket stays visible and upright through the approach and turn",on_rail and approach_frames>0,[on_rail,approach_frames])
		check("the basket rests on the rail until fingers close around the handle",place_error<.005 and grasp_error<.043,[place_error,grasp_error])
	if expected=="pick":
		check("fingers make contact with the stem before it moves",before_lift<.045,before_lift)
		check("hand lifts the same plant by its stem with the roots trailing below",lifted>.31 and stem_gap<.006,[lifted,stem_gap])
	if expected=="sow":check("blade reaches tilled soil on the downstroke",low<.98 and reach<.082 and contact<.038 and contact>-.082,report)
	if expected in ["drink","water","feed","bait"]:check(expected+" travels from the tool to the target",count>=10,report)

func _click(id: String) -> FieldAction:
	await _mouse(id,false)
	var action:=main.ui.modal_layer.get_node_or_null("FieldAction") as FieldAction
	check(id+" shows the actual worker with the journal out of the way",action!=null and not book.pane.visible and not main.ui.dim.visible and GameState.input_locked())
	return action

func _egg_support(yard: VillageOrchard) -> void:
	# Samples on the curved basket floor and on the two raised woven leaves.
	# Cast up from below the shell and down from above the lining. Using the
	# egg origin or its rotated bounding box hides gaps under a tilted egg.
	var spots: Array[Vector2]=[Vector2(-.05656,.03944),Vector2(.06408,.0724),Vector2(-.05304,-.038),Vector2(.03976,-.03544)]
	var gaps: Array[float]=[]
	var basket:=yard.eggs
	var floor_triangles:=basket.mesh.get_faces()
	for i in spots.size():
		var shell:=basket.get_child(i) as MeshInstance3D
		var at:=basket.global_position+Vector3(spots[i].x,-.05,spots[i].y)
		var base:=_height(basket,floor_triangles,at,Vector3.DOWN)
		var underside:=_height(shell,shell.mesh.get_faces(),at+Vector3.DOWN*.12,Vector3.UP)
		gaps.append(absf(base-underside))
	check("all four tilted eggs touch the weave inside the real basket",gaps.max()<.002,gaps)

func _height(part: MeshInstance3D,faces: PackedVector3Array,origin: Vector3,ray: Vector3) -> float:
	var inv:=part.global_transform.affine_inverse()
	var start:=inv*origin
	var dir:=(inv.basis*ray).normalized()
	var distance:=INF
	for j in range(0,faces.size(),3):
		var hit: Variant=Geometry3D.ray_intersects_triangle(start,dir,faces[j],faces[j+1],faces[j+2])
		if hit!=null:
			distance=minf(distance,origin.distance_to(part.global_transform*(hit as Vector3)))
	return origin.y+ray.y*distance

func _scenarios() -> void:
	GameState.open_plots(TerraceGarden.BEDS,true) # expanded garden fixture
	var yard: VillageOrchard=main.world.harvest
	await probe.move_to(TerraceGarden.position(3)+Vector3.BACK*1.29)
	if await _press("plot_bed3") and await _opened("beds"):
		await _button("Starter")
		var first:=await _click("Sow_komatsuna")
		await _watch(first,"sow")
		check("soil and seed count change once",not yard.beds[3].awaiting_contact and yard.beds[3].crops.get_child_count()==4 and GameState.count("seed_komatsuna")==1)
		var water:=await _click("Water")
		await _watch(water,"water")
		var minute:=GameState.minute
		book._work("water")
		check("repeated care has no cutaway or second time cost",GameState.plots.bed3.water and not yard.beds[3].awaiting_contact and minute==GameState.minute and not main.ui.modal_layer.has_node("FieldAction"))
		await _button("Bed4")
		var across:=await _click("Sow_carrot")
		if across:await probe.key(KEY_SPACE)
		check("skipping a walk keeps the completed job and cancels all motion",GameState.plots.bed4.crop=="carrot" and GameState.count("seed_carrot")==1 and not yard.beds[4].awaiting_contact and book.pane.visible and main.player.auto_move.is_zero_approx())
		await _close()
	check("pond has textured living lotus groups",yard.find_children("PondBloom*","Node3D",true,false).size()>=4)
	await probe.move_to(Vector3(-13.,0,-48.2))
	if await _press("pond_south"):
		var view:=main.get_node_or_null("Fishing_view") as FishingView
		check("tackle comes from imported meshes",view!=null and view.rod.mesh is ArrayMesh and view.bobber.mesh is ArrayMesh)
		var panel: FishingPanel=main.ui.fishing_panel
		if view and panel:
			await _rod(panel,view)
		await _close()
		check("closing fishing clears tackle and the portrait lens",not main.has_node("Fishing_view") and main.rig.cam.current and not GameState.input_locked())
	GameState.add_item("feed_mix",1,true)
	await probe.move_to(CloudTrail.at(28.81,102.85))
	await probe.key(KEY_G)
	if await _opened("hens"):
		var feed:=await _click("Feed_mix")
		await _watch(feed,"feed")
		check("fresh grain attracts actual birds to the basin",yard.seed.visible and yard.feeding>0. and not GameState.has("feed_mix"))
		var water:=await _click("Drink")
		await _watch(water,"drink")
		await _close()
	check("food and water are both visible after closing",yard.water_fill.visible and yard.seed.visible and not GameState.input_locked())
	check("feed and eggs have the original textured surfaces",WorldBuilder.find_meshes(yard.seed).size()>0 and WorldBuilder.find_meshes(yard.eggs).size()>0 and WorldBuilder.find_meshes(yard.seed)[0].mesh is ArrayMesh and WorldBuilder.find_meshes(yard.eggs)[0].mesh is ArrayMesh)
	GameState.advance_day()
	GameState.clock_paused=true
	await probe.move_to(CloudTrail.at(28.44,101.8))
	await probe.key(KEY_G)
	if await _opened("hens"):
		_egg_support(yard)
		var expected:=int(HillFlock.basket().egg)
		var n:=GameState.count("egg")
		var rest:=yard.eggs.global_transform
		var lift:=await _click("Basket")
		await _watch(lift,"collect")
		check("the cradled eggs match the award and clear only the basket",GameState.count("egg")==n+expected and expected==2 and not yard.eggs.visible and not yard.collecting and yard.eggs.global_transform.is_equal_approx(rest))
		await _close()
	await probe.move_to(TerraceGarden.position(3)+Vector3.BACK*1.26)
	if await _press("plot_bed3") and await _opened("beds"):
		check("distinct tender leaves emerge from the soil",yard.beds[3].crops.get_child(0).get_meta("model_id","")=="HW_seedling")
		if not GameState.plots.bed3.water:await _button("Water")
		await _close()
	GameState.advance_day()
	GameState.clock_paused=true
	await t.frames(4)
	if await _press("plot_bed3") and await _opened("beds"):
		var original:=yard.beds[3].crops.get_child(0)
		check("the bed bears mature greens",GameState.plot_state("bed3")=="ripe" and original.get_meta("model_id","")=="HW_greens")
		var lift:=await _click("Pick")
		await _watch(lift,"pick")
		check("no duplicate harvest or plant left behind",GameState.count("komatsuna")==2 and yard.beds[3].crops.get_child_count()==0 and not is_instance_valid(original))
		await _close()
	GameState.add_item("rice",2,true)
	await probe.move_to(Vector3(-13,0,-77.27))
	if await _press("net_board") and await _opened("pens"):
		await _button("Stock_fish_crucian")
		var toss:=await _click("Toss_rice")
		await _watch(toss,"bait")
		check("one serving at the selected cage",PondNets.fed(PondNets.get_net(0)) and not PondNets.fed(PondNets.get_net(1)))
		await _close()

func _rod(panel: FishingPanel,view: FishingView) -> void:
	var count:=GameState.count("fish_crucian")
	panel.set_process(false)
	await t.frames(3)
	var wrists:=preload("res://scripts/tests/wrist_checks.gd")
	var readings: Array[float]=[]
	var sample:=func() -> void:
		if view.rod.visible:
			readings.append(wrists.handle_error(view.pose.get_skeleton(),view.pose.pole_transform.basis.y))
	view.pose.modification_processed.connect(sample)
	var resting:=view.rod.to_global(FieldProps.TIP)
	await probe.key(KEY_E)
	panel._process(.10)
	panel._process(.052)
	await t.frames(4)
	var lifted:=view.rod.to_global(FieldProps.TIP)
	var cork:=view.rod.to_global(FieldProps.CORK)
	var error: float=cork.distance_to(view.pose.palm_world.R)
	var left_error: float=view.wheel.to_global(FieldProps.KNOB).distance_to(view.pose.palm_world.L)
	view.pose.modification_processed.disconnect(sample)
	var shaft_angle: float=readings.max() if not readings.is_empty() else 180.
	check("a real backswing lifts the tip and keeps both grips attached",lifted.y>resting.y+.57 and error<.005 and left_error<.045 and shaft_angle<24. and not view.ring.visible,[resting,lifted,error,left_error,shaft_angle])
	var caught:=await _land(panel)
	for j in 7:panel._process(.1)
	await t.frames(5)
	var fish:=view.catch_model
	var held: bool=is_instance_valid(fish) and fish.visible and fish.species=="fish_crucian" and not view.rod.visible and not view.wheel.visible and not view.cord.visible
	check("landing shows the actual catch once",caught and held and GameState.count("fish_crucian")==count+1 and not main.rig.cam.current)
	if held:
		var span:=fish.scale.z*float(FieldAnimal.LENGTHS[fish.species])
		var middle: Vector3=(view.pose.palm_world.R+view.pose.palm_world.L)*.5
		check("both palms support a fish of the recorded length",fish.global_position.distance_to(middle)<.043 and absf(span-float(panel.session.result.cm)*.01)<.001,[span,middle,fish.global_position])
	panel.set_process(true)
