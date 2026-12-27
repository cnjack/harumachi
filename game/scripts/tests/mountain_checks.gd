extends RefCounted
## Real keyboard entry and exit, deterministic cue clock, database roundtrip,
## optional continuous climb with movement keys and native review frames.
var t: Node
var main: Node
var hill: Mountain
var capture:=""
var climb:=false
var original_camera: Camera3D


func _init(runner: Node) -> void:
	t=runner
	main=t.main
	hill=main.world.mountain
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--trail-shots="):capture=arg.trim_prefix("--trail-shots=")
		if arg=="--climb":climb=true


func check(label: String, ok: bool, detail: Variant="") -> void:
	t.check("MOUNTAIN",label,ok,str(detail))


func frame(label: String) -> void:
	if capture=="":return
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image:=main.get_viewport().get_texture().get_image() as Image
	image.save_png(capture.path_join(label+".png"))
	print("MOUNTAIN_VIEW ",label," ",Engine.get_frames_drawn())


func input(code: Key, down: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)


func key(code: Key) -> void:
	for down in [true,false]:
		input(code,down)
		await t.get_tree().process_frame
		await t.frames(2)


func move_to(p: Vector3) -> void:
	main.player.global_position=p+Vector3.UP*.045
	main.player.velocity=Vector3.ZERO
	main.player.reset_physics_interpolation()
	main.rig.snap()
	await t.frames(7)


func visit(id: String,x: float,z: float) -> TrailVisit:
	await move_to(CloudTrail.at(x,z,1.314 if id=="hall" else 0.))
	var marker: Interactable=t.point("trail_"+id)
	main.player.face_towards(marker.global_position)
	main.player._update_target()
	var actual: Interactable=main.player.target
	var ok:=actual!=null and actual.id==marker.id
	check("reachable interaction "+id,ok,[actual.id if actual else "",main.player.global_position])
	if not ok:return null
	await key(KEY_E)
	var page:=main.story.get_node_or_null("TrailVisit") as TrailVisit
	check("E opens "+id+" at the real prop",page!=null and page.active and page.camera.current and main.story.busy and GameState.input_locked() and main.player.frozen and not main.player.visible)
	if page:page.set_process(false)
	return page


func leave(id: String) -> void:
	await key(KEY_ESCAPE)
	check(id+" restores character, input and camera",not main.story.busy and not GameState.input_locked() and main.player.visible and original_camera.current and main.ui.visible and not main.player.frozen)


func tick(page: TrailVisit, dt: float) -> void:
	while dt>.0001:
		var step:=minf(dt,.038)
		page._process(step)
		dt-=step


func track() -> void:
	var missing: Array=[]
	for kind: String in ["palm","coconut","ironwood","bamboo","baobab","plumeria","rubber","parashorea",
			"tea","orchid","barrel","opuntia","sedum","echeveria","jade","zebra"]:
		if hill.forest.counts.get(kind,0)<1:missing.append(kind)
	check("sixteen distinct planted meshes across four terraces",missing.is_empty(),hill.forest.counts)
	check("three collector assemblies and an eight-skewer charcoal tray",hill.taps.size()==3 and hill.skewers.size()==8 and hill.counts.crock==8 and hill.taps.all(func(tap: Dictionary):return tap.cup!=null and tap.cup.get_meta("model_id")=="CC_crock"))
	for i in hill.wildlife.size():
		var animal: Dictionary=hill.wildlife[i]
		var sk:=animal.body.find_child("Skeleton3D",true,false) as Skeleton3D
		var initial:=sk.get_bone_global_pose(sk.get_bone_count()-1)
		hill.seconds+=.41
		hill._animals(.41)
		var delta:=sk.get_bone_global_pose(sk.get_bone_count()-1)
		check("rigged "+Mountain.WILDLIFE[i][0],sk.get_bone_count()==33 and animal.anim.get_animation_list().size()>=5 and (not delta.is_equal_approx(initial) or animal.anim.current_animation_position>0),animal.anim.get_animation_list())
	var wrong: Array=[]
	var max_slope:=0.
	for z in range(85,192):
		var x:=CloudTrail.lane(z+.5)
		var at:=CloudTrail.at(x,z+.5)
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.8,at-Vector3.UP,WorldBuilder.L_GROUND|WorldBuilder.L_SOLID|WorldBuilder.L_BLOCK)
		var result:=hill.get_world_3d().direct_space_state.intersect_ray(ray)
		if result.is_empty() or absf(result.position.y-at.y)>.054 or result.normal.y<.82:
			wrong.append([z,result.get("position","void")])
		else:max_slope=maxf(max_slope,rad_to_deg(acos(result.normal.y)))
	check("each uphill metre has unobstructed floor at walking height",wrong.is_empty(),wrong if wrong else max_slope)
	await move_to(Vector3(19.7,0,81.9))
	main.ui.open_world_map()
	await t.frames(2)
	var panel: WorldMapPanel=main.ui.map_panel
	panel.set_region("mountain")
	var all:=MapPlaces.places("mountain")
	var invertible:=true
	panel.canvas.configure_view()
	for stop: Dictionary in all:
		if panel.canvas.unproject(panel.canvas.project(stop.at)).distance_to(stop.at)>.001:invertible=false
	check("guide projection preserves every map coordinate",invertible)
	var broken: Array=[]
	for edge: float in [-1.,1.]:
		for n: int in WorldMapCanvas.RIDGE_FILLS:
			var band:=panel.canvas.ridge_band(edge,n)
			var valid:=Geometry2D.triangulate_polygon(band).size()==(band.size()-2)*3
			for k in band.size()-2:
				if band[k].x<=0. or band[k].x>=panel.canvas.size.x:valid=false
			if not valid:broken.append([edge,n])
	check("each shaded ridge closes at the map edge and triangulates",broken.is_empty(),broken)
	var summit: Dictionary=all.back()
	panel.select_place(summit)
	await frame("01-map")
	check("the third tab routes the village player to the open pass",panel.canvas.map_region()=="mountain" and all.size()==10 and MapPlaces.next_target(main).id=="mountain_exit")
	main.ui.close_modal()
	main.world.set_region("farm")
	check("the farm reaches the mountain via town",MapPlaces.next_target(main).id=="town_exit" and not hill.visible)
	main.world.set_region("town")
	if climb:await walk()
	else:await move_to(CloudTrail.at(15,189))
	check("the selected destination survives crossing onto the trail",MapPlaces.region_for(main)=="mountain" and MapPlaces.next_target(main).id=="trail_temple" and MapPlaces.world_position(summit).y>26.)
	main.ui.map_destination=MapPlaces.TOWN[2].duplicate()
	main.ui.map_destination.region="town"
	check("town destinations point downhill",MapPlaces.next_target(main).id=="trail_back")
	main.ui.map_destination.clear()
	main.photo.toggle()
	await t.frames(4)
	check("photo mode starts above the summit",main.photo.active and main.photo.camera.global_position.y>26.55 and main.photo.camera.global_position.z>175,main.photo.camera.global_position)
	if main.photo.active:
		var lens: Camera3D=main.photo.camera
		var within:=true
		for altitude: float in [-30.,90.]:
			lens.global_position=Vector3(15.,altitude,189.)
			main.photo._process(0.)
			var expected:=26.55+(.55 if altitude<0 else 24.)
			within=within and absf(lens.global_position.y-expected)<.001
		check("summit camera height limits follow the raised forecourt",within)
		main.photo.finish()
	if climb:
		await climb_steps()
		await descend()


func _stride(z: float, reverse: bool) -> bool:
	var elapsed:=0
	var stuck:=0
	var last: Vector3=main.player.global_position
	var slip:=0.
	var sections: Array=[]
	var x: float=last.x
	while (last.z-z if reverse else z-last.z)>.22 and elapsed<2900:
		var waypoint:=last.z+(-1.7 if reverse else 1.7)
		x=CloudTrail.lane(waypoint)
		var aim:=Vector3(x-last.x,0,waypoint-last.z)
		main.rig.yaw=rad_to_deg(atan2(-aim.x,-aim.z))
		await t.frames(2)
		elapsed+=2
		var pos: Vector3=main.player.global_position
		slip=maxf(slip,absf(pos.y-CloudTrail.height_at(pos.x,pos.z)))
		stuck=stuck+2 if pos.distance_to(last)<.009 else 0
		if elapsed%200==0:sections.append([snappedf(pos.z,.1),snappedf(pos.y,.1)])
		last=pos
		if stuck>48:break
	print("MOUNTAIN_WALK ",[reverse,elapsed,stuck,last,slip,sections])
	return absf(last.z-z)<.5 and slip<.28


func walk() -> void:
	main.rig.yaw=180.
	main.rig.pitch=19.
	main.rig.snap()
	input(KEY_SHIFT,true)
	input(KEY_W,true)
	var up:=await _stride(189.5,false)
	input(KEY_W,false)
	input(KEY_SHIFT,false)
	await t.frames(9)
	check("walked from the residential lane to the stone forecourt on W and Shift",up,main.player.global_position)


func climb_steps() -> void:
	main.rig.yaw=180.
	input(KEY_W,true)
	for i in 740:
		await t.frames(1)
		if main.player.global_position.z>210.81:break
	input(KEY_W,false)
	await t.frames(6)
	check("five stone risers lead to a supported landing",main.player.global_position.y>27.79 and main.player.global_position.z>193.91,main.player.global_position)
	check("walk through the open portal and reach the altar",main.player.global_position.z>210.78 and absf(main.player.global_position.y-27.864)<.05,main.player.global_position)
	main.rig.yaw=0.
	input(KEY_W,true)
	for i in 720:
		await t.frames(1)
		if main.player.global_position.z<189.54:break
	input(KEY_W,false)
	await t.frames(5)
	check("stone steps can be descended to the same path",absf(main.player.global_position.y-26.55)<.08,main.player.global_position)


func descend() -> void:
	main.rig.yaw=0.
	main.rig.snap()
	input(KEY_SHIFT,true)
	input(KEY_W,true)
	var down:=await _stride(82.,true)
	input(KEY_W,false)
	input(KEY_SHIFT,false)
	await t.frames(9)
	check("returned downhill through the same gate on W and Shift",down,main.player.global_position)


func foods() -> void:
	var page:=await visit("fire",24.64,95.5)
	if page:
		var before:=GameState.coins
		var card: Button=page.keys[KEY_E]
		var style:=card.get_theme_stylebox("normal") as StyleBoxTexture
		check("play buttons have visible paper backgrounds",card.is_visible_in_tree() and style and style.modulate_color.a>.84)
		await frame("02-stall")
		await key(KEY_E)
		for i in 4:
			var duration:=2.25-.19*i
			var press:=.11 if i==0 else .5
			tick(page,duration*press)
			await key(KEY_SPACE)
			tick(page,.115)
			if i==1:await frame("03-turn")
			tick(page,duration*(1.-press)-.114)
		check("a mistimed turn and three good turns pay for one shift",page.state=="result" and page.points==3 and GameState.coins==before+TrailLedger.REWARD,[page.state,page.points,GameState.coins])
		await key(KEY_E)
		for i in 4:
			var duration:=2.25-.19*i
			tick(page,duration*.5)
			await key(KEY_SPACE)
			tick(page,duration*.5+.001)
		check("second perfect shift improves the record without repeat pay",page.points==4 and GameState.coins==before+TrailLedger.REWARD and TrailLedger.book().fire_best==4)
		await leave("barbecue")
	page=await visit("garden",16.92,101.38)
	if page:
		for i in TrailVisit.GUIDE.size():
			if capture!="":await frame("04-guide-%02d"%i)
			await key(KEY_D)
		check("garden guide cycles through all ten local viewpoints",page.page==0 and TrailLedger.book().seen.size()==10)
		await leave("garden")


func collect() -> void:
	var page:=await visit("tap_0",14.42,122.)
	if not page:return
	await key(KEY_E)
	check("start a real collection without a free item",TrailLedger.stage(0)=="filling" and GameState.count("raw_latex")==0)
	GameState.play_time+=4.
	page._process(.05)
	await frame("05-drip")
	await leave("tree")
	check("another tree can be tapped while the first one is filling",TrailLedger.tap(1)=="started" and TrailLedger.tap(0)=="filling")
	var old_pos: Vector3=main.player.global_position
	var saved:=GameState.save_game()
	GameState.new_game()
	var loaded:=GameState.load_game()
	main._restore()
	GameState.clock_paused=true
	await t.frames(6)
	check("database restores both partially filled cups and real elevation",saved and loaded and TrailLedger.stage(1)=="filling" and TrailLedger.fill(0)>TrailLedger.fill(1) and main.player.global_position.distance_to(old_pos)<.14,[old_pos,main.player.global_position])
	GameState.play_time+=13.
	page=await visit("tap_0",14.4,122.)
	if not page:return
	hill.update_cups()
	var bag:=GameState.bag_cap
	GameState.bag_cap=GameState.slots_used()
	await key(KEY_E)
	check("full bag leaves all latex in the ceramic cup",TrailLedger.stage(0)=="ready" and hill.taps[0].milk.visible and GameState.count("raw_latex")==0)
	GameState.bag_cap=bag
	await frame("06-full")
	await key(KEY_E)
	await key(KEY_E)
	check("full bowl collected exactly once",GameState.count("raw_latex")==1 and TrailLedger.stage(0)=="spent" and not hill.taps[0].milk.visible)
	await leave("harvest")
	GameState.day+=1
	check("new day unlocks tapped tree and preserves the other full cup",TrailLedger.stage(0)=="empty" and TrailLedger.stage(1)=="ready" and TrailLedger.tap(1)=="taken")
	page=await visit("depot",14.4,115.84)
	if page:
		var cash:=GameState.coins
		await frame("07-depot")
		await key(KEY_E)
		await key(KEY_E)
		check("two bowls trade for the displayed price exactly once",GameState.coins==cash+2*TrailLedger.PRICE and GameState.count("raw_latex")==0)
		await leave("depot")


func visit_top() -> void:
	var page:=await visit("watch",24.45,133.)
	if page:
		for i in 3:
			await frame("08-observe-%d"%i)
			await key(KEY_D)
		check("three animals added to field notes",TrailLedger.book().seen.has_all(["watch0","watch1","watch2"]))
		await leave("observation")
	page=await visit("dance",24.47,157.)
	if page:
		var stage:=hill.dance
		await frame("09-ayan")
		await key(KEY_R)
		tick(page,.23)
		await key(KEY_D)
		check("wrong side in practice does not award a step",page.points==0 and page.slow and stage.partner.visible)
		await leave("practice")
		check("quitting early restores the terrace",not stage.active and not stage.partner.visible and not TrailLedger.book().has("dance_plays"))
	page=await visit("dance",24.47,157.)
	if page:
		var stage:=hill.dance
		await key(KEY_E)
		for i in 8:
			tick(page,.185)
			await key(KEY_A if TrailVisit.STEPS[i]==-1 else KEY_D)
			if i==2:
				var sk:=stage.partner.find_child("Skeleton3D",true,false) as Skeleton3D
				var l:=sk.get_bone_global_pose(LivingPose.bone(sk,"hand.L")).origin
				var r:=sk.get_bone_global_pose(LivingPose.bone(sk,"hand.R")).origin
				check("dance beat engages the actual arm bones",l.distance_to(r)>.87,l.distance_to(r))
				await frame("10-open")
			tick(page,.335)
			if i==3:await frame("10-jump")
			tick(page,.276)
			if i==1:
				await frame("11-dance")
				check("partner and guide land inside the moving pair",stage.spacing>.399 and absf(stage.partner.position.z-BambooCircle.GAP)<.001 and absf(stage.leader.position.z-stage.partner.position.z)<.001)
			tick(page,.843)
			if i==1:check("feet return to centre before both poles clap",stage.spacing<.055 and absf(stage.partner.position.z)<.001)
			tick(page,.052)
		await frame("12-result")
		check("eight alternating keyboard steps complete a round",page.state=="result" and page.points==8 and TrailLedger.book().dance_best==8,[page.state,page.points])
		await leave("dance")
	page=await visit("temple",15.,191.24)
	if page:
		for i in 8:
			await frame("13-temple-%d"%i)
			await key(KEY_RIGHT)
		await leave("mountaintop")
	page=await visit("hall",15.,210.60)
	if page:
		check("the interior interaction opens at the statue",page.page==2 and page.camera.global_position.z>195.)
		await key(KEY_D)
		check("an altar close-up remains in front of the censer",page.page==3 and page.camera.global_position.z>210.18 and page.camera.global_position.z<211.68)
		await leave("inner hall")
	var written:=GameState.save_game()
	GameState.new_game()
	var loaded:=GameState.load_game()
	var book:=TrailLedger.book()
	check("all mountain records survive a fresh load",written and loaded and book.get("dance_best")==8 and book.get("fire_best")==4 and book.get("delivered")==2 and book.get("seen",{}).size()==21 and range(8).all(func(i):return book.seen.has("temple"+str(i))),book)


func run() -> void:
	var old:=GameState.to_dict().duplicate(true)
	var room: Array=[main.in_room,main.room_kind,main.world.region,main.world.indoor,main.world.public_interior_kind]
	var at: Transform3D=main.player.global_transform
	var prev: Array=[main.player.frozen,main.player._face_yaw,main.rig.yaw,main.rig.pitch,main.rig.dist,GameState.clock_paused,main.ui.map_destination.duplicate(),main.ui.visible]
	original_camera=main.get_viewport().get_camera_3d()
	GameState.new_game()
	GameState.clock_paused=true
	GameState.minute=626.
	VillageTeam.card().stage=3 # Test the whole reopened climb. Fresh locks are exercised in cropland_checks.
	main.in_room=false
	main.room_kind=""
	main.world.set_region("town")
	main.world.set_indoor_look(false)
	main.player.frozen=false
	main.ui.show()
	await t.frames(4)
	preload("res://scripts/tests/cloud_craft_checks.gd").verify(t)
	await track()
	await foods()
	await collect()
	await visit_top()
	GameState.from_dict(old)
	main.in_room=room[0]
	main.room_kind=room[1]
	main.world.set_region(room[2])
	main.world.set_indoor_look(room[3],room[4])
	main.player.global_transform=at
	main.player.frozen=prev[0]
	main.player.set_facing(prev[1])
	main.player.reset_physics_interpolation()
	main.rig.yaw=prev[2]
	main.rig.pitch=prev[3]
	main.rig.dist=prev[4]
	main.rig.snap()
	GameState.clock_paused=prev[5]
	main.ui.map_destination=prev[6]
	main.ui.visible=prev[7]
	main.world.update_time(GameState.minute,GameState.weather,true)
	await t.frames(3)
