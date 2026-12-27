extends RefCounted
## Enter via the street interaction; use real key events and the runtime
## state machine with a deterministic clock, including a missed drum cue.
const Album := preload("res://scripts/ui/festival_album.gd")
var t: Node
var main: Node

func _init(runner: Node) -> void:
	t=runner
	main=t.main

func check(label: String, ok: bool, detail: Variant="") -> void:
	t.check("VILLAGE",label,ok,str(detail))

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		# A slow frame can cover multiple physics ticks. Let the UI process
		# each event before releasing the key or testing the chosen page.
		await t.get_tree().process_frame
		await t.frames(2)

func start(page: int) -> Album:
	main.ui.auto_choices=[page]
	main.player._update_target()
	var target: Interactable=main.player.target
	await key(KEY_E)
	var album := main.story.get_node_or_null("VillageAlbum") as Album
	for i in 8:
		if album!=null: break
		await t.get_tree().process_frame
		album=main.story.get_node_or_null("VillageAlbum") as Album
	check("page %d opened from the hall on E"%page,album!=null and main.story.busy and GameState.input_locked() and main.player.frozen,[target.id if target else "",main.story.busy,GameState.input_locked(),main.player.frozen])
	if album!=null: album.frozen=true
	return album

func advance(page: Album, dt: float) -> void:
	while dt>.0001:
		var tick := minf(dt,.05)
		page.advance(tick)
		dt-=tick
	await t.frames(1)


func correct_view(mesh: MeshInstance3D, picture: String) -> bool:
	var mat := mesh.get_active_material(0) as ShaderMaterial
	if not mat: return false
	var tex := mat.get_shader_parameter("view_tex") as Texture2D
	var scale_uv: Variant = mat.get_shader_parameter("uv_scale")
	var offset_uv: Variant = mat.get_shader_parameter("uv_offset")
	if not tex or tex.resource_path.get_file()!=picture or not scale_uv is Vector2 or not offset_uv is Vector2: return false
	var visible: Vector2=tex.get_size()*scale_uv
	var end: Vector2=offset_uv+scale_uv
	var pane := mesh.mesh as QuadMesh
	return pane!=null and visible.y>0 and absf(visible.x/visible.y-pane.size.x/pane.size.y)<.001 and offset_uv.x>=0 and offset_uv.y>=0 and end.x<=1.0001 and end.y<=1.0001

func indoor_details() -> void:
	for room_id: String in ["store","bakery","workroom"]:
		var shop: Node3D=main.world.interiors[room_id]
		var blind := shop.get_node_or_null("BambooBlind") as Node3D
		var ok:=false
		if blind:
			var roll:=blind.get_node_or_null("ReedRoll") as MeshInstance3D
			var trim:=blind.get_node_or_null("WovenBand") as MeshInstance3D
			if roll and trim and roll.mesh is CylinderMesh and trim.mesh is QuadMesh and trim.material_override is ShaderMaterial:
				var bounds:=roll.transform*roll.get_aabb()
				ok=bounds.position.y>=1.92 and bounds.size.x>=1.10 and (trim.material_override as ShaderMaterial).shader==preload("res://shaders/house_rug.gdshader") and blind.find_children("Binding_*","MeshInstance3D",false,false).size()==2 and blind.find_children("Pull_*","MeshInstance3D",false,false).size()==2 and blind.find_children("*","CollisionObject3D",true,false).is_empty()
		check(room_id+" bamboo roll hangs from a woven band above head height",ok)
	var panel:=main.world.interiors.home_haru.get_node("Floor_living") as MeshInstance3D
	var braid:=panel.material_override as ShaderMaterial
	check("Haru has a single woven mat sized for the full living area",braid!=null and braid.shader==preload("res://shaders/house_rug.gdshader") and braid.get_shader_parameter("size")==(panel.mesh as PlaneMesh).size and panel.position.y<.003)
	var windows:=0
	var mismatches: Array[String]=[]
	for id: String in main.world.interiors:
		var room: Node3D=main.world.interiors[id]
		var panes:=room.find_children("SummerView","MeshInstance3D",true,false)
		if panes.is_empty():mismatches.append(id)
		for view: MeshInstance3D in panes:
			windows+=1
			if not correct_view(view,"rongwan_view.png"): mismatches.append(id+"/"+str(view.name))
	check("every shop and resident window crops the courtyard image to the actual opening",mismatches.is_empty() and windows>=20,[windows,mismatches])
	var loft: Array[Node]=main.world.house.find_children("HomeWindowView","MeshInstance3D",true,false)
	check("both home windows have an upper-floor view above the eaves",loft.size()==2 and loft.all(func(view: MeshInstance3D)->bool: return correct_view(view,"rongwan_upper.png")))

func run() -> void:
	indoor_details()
	var old:=GameState.to_dict().duplicate(true)
	var paused:=GameState.clock_paused
	var room: Array=[main.in_room,main.room_kind,main.world.region,main.world.indoor,main.world.public_interior_kind]
	var at: Transform3D=main.player.global_transform
	var facing: float=main.player._face_yaw
	var frozen: bool=main.player.frozen
	GameState.new_game()
	GameState.clock_paused=true
	main.in_room=false
	main.room_kind=""
	main.world.set_region("town")
	main.world.set_indoor_look(false)
	main.player.frozen=false
	main.player.global_position=Vector3(-27.48,.03,-7.27)
	main.player.face_towards(t.point("festival_album").global_position)
	main.player.reset_physics_interpolation()
	await t.frames(5)
	main.player._update_target()
	var actual: Interactable=main.player.target
	check("a new arrival can reach the album from the street",actual!=null and actual.id=="festival_album" and main.world.has_node("S06/AlbumOak/AlbumPage"),actual.id if actual else "")
	var camera: Camera3D=main.get_viewport().get_camera_3d()
	var hour:=GameState.minute
	var outside: Vector3=main.player.global_position
	var address_count:=0
	for lot in Layout.BUILDINGS:
		var found:=false
		for building in main.world.get_children():
			if building.get_meta("model_id","")!=lot[0]: continue
			if building is Node3D and building.position.distance_to(Vector3(lot[1],0,lot[2]))<.1:
				found=building.get_meta("street_address","")==Layout.ADDRESS.get(lot[0],lot[0])
		if found: address_count+=1
	check("all twenty active lots use the village files at their actual entrances",address_count==20,address_count)
	var crossing := main.world.get_node_or_null("StreetWeaving") as Node3D
	var old_lines := 0
	for mesh: MeshInstance3D in WorldBuilder.find_meshes(main.world):
		if mesh.mesh is PlaneMesh and (mesh.mesh as PlaneMesh).size.is_equal_approx(Vector2(2.6, .14)) and absf(mesh.global_position.z-Layout.STREET_Z)<.01:
			old_lines+=1
	check("the old road dashes are gone", old_lines==0,old_lines)
	var hanging := 0
	if crossing:
		for cloth: MeshInstance3D in crossing.get_children():
			var span := cloth.global_transform * cloth.get_aabb()
			if span.position.y > 3.15 and span.position.z < -14.6 and span.end.z > -6.3:
				hanging+=1
	check("three woven strings span the road above the bus roof", hanging==3,hanging)
	for who: String in Album.Clearing.IDS:
		var model: Node3D=main.player.model if who=="sora" else main.npcs[who].model
		var player: AnimationPlayer=model.find_child("AnimationPlayer",true,false)
		var ready:=player!=null and model.scene_file_path=="res://assets/models/RV_"+who+".glb"
		for move: String in ["scoop","sprinkle","splash","beat","circle","sit","dance","run"]:
			ready=ready and player.has_animation(move) and player.get_animation(move).get_track_count()>=52
		check(who+" loaded a complete village motion set",ready,model.scene_file_path)
	main.ui.auto_choices=[Story.COMMUNITY_OPTIONS.find("节日相册 · 泼水和围舞"),2]
	await main.story.interact(t.point("center_door"))
	check("closing the album menu from the workshop returns to the street",main.ui.auto_choices.is_empty() and not main.story.busy and not main.player.frozen and not GameState.input_locked() and not GameState.flags.has("village_album"))
	main.player.face_towards(t.point("festival_album").global_position)
	await t.frames(3)
	var page := await start(0)
	if page!=null:
		var scene := page.clearing
		check("the album has an independent camera and seven live skeletons",scene.players.size()==7 and scene.camera.current and page.view.world_3d!=main.get_world_3d() and main.get_viewport().get_camera_3d()==camera)
		await key(KEY_D)
		check("the guest selection and active model agree",page.selected==1 and scene.poses.aoi.clip=="wave")
		await key(KEY_E)
		await advance(page,.82)
		var palm: Vector3=(scene.hand("sora",true)+scene.hand("sora",false))*.5
		check("scooping reaches the surface inside the actual water bowl",page.state=="scoop" and palm.distance_to(scene.dishes.sora.surface.position)<.21,palm-scene.dishes.sora.surface.position)
		await key(KEY_ESCAPE)
		check("exit during a scoop releases control with no journal change",not main.story.busy and not GameState.input_locked() and not main.player.frozen and not GameState.flags.has("village_album"))
	page=await start(0)
	if page!=null:
		for i in 3:
			var who: String=Album.Clearing.PARTNERS[page.selected]
			await key(KEY_E)
			await advance(page,1.43)
			check("scoop before sharing water with "+who,page.state=="ready",page.state)
			await key(KEY_E if i==0 else KEY_SPACE)
			await advance(page,1.20)
			var visible:=0
			for drop in page.clearing.spray:
				if drop.visible: visible+=1
			check("real arm movement launches the water towards "+who,visible>18 and page.clearing.source.x<-.8 and page.clearing.receiver.x>.6 and page.clearing.poses.sora.clip==("sprinkle" if i==0 else "splash"),visible)
			await advance(page,1.10)
			check(who+" sends water back",page.state=="return" and page.clearing.source.x>.25 and page.clearing.receiver.x<-.8,page.state)
			await advance(page,2.37)
		check("three different neighbours fill one album page",page.state=="done" and page.points==3 and GameState.flags.get("village_album",{}).get("water",{}).get("greeted",[]).size()==3,page.met)
		await key(KEY_E)
		check("leaving water day restores both the street camera and the original game time",main.get_viewport().get_camera_3d()==camera and is_equal_approx(GameState.minute,hour) and main.player.global_position.distance_to(outside)<.15 and not GameState.input_locked())
	GameState.day=GameState.VILLAGE_FIRE_DAY
	GameState.minute=1170.
	check("July 19 evening invitation leaves all six previous festivals available",GameState.date_of(GameState.day)==Vector2i(7,19) and main.story.prompt_for("festival_album").begins_with("今晚") and GameState.festival_on(GameState.day)=="" and GameState.festivals_db.size()==6)
	page=await start(1)
	if page!=null:
		var clearing:=page.clearing
		check("the animated fire is ringed with live guests and a real elephant foot drum",clearing.has_node("ElephantFootDrum") and clearing.flames.get_surface_count()==1 and clearing.glow.light_energy>0. and clearing.players.size()==7)
		await key(KEY_SPACE)
		check("an early wrong step cannot advance the pattern",page.points==0 and page.misses==1)
		await key(KEY_A)
		check("slow mode enlarges the timing window",page.slow and page.pulse>2.)
		for i in Album.STEPS.size():
			var step: String=Album.STEPS[i]
			var centre := (floorf(page.rhythm/page.pulse)+1.5)*page.pulse
			await advance(page,centre-page.rhythm)
			await key(KEY_E if step=="beat" else KEY_SPACE)
			check("beat %d moves the player with the right gesture"%(i+1),page.points==i+1 and clearing.poses.sora.clip==(step if i<5 else "dance"),[page.points,clearing.poses.sora.clip])
			await key(KEY_E)
			check("each beat counts once, including repeated keys",page.points==i+1)
		await advance(page,3.10)
		check("an encore records the best six strikes",page.state=="done" and page.perfect==6 and GameState.flags.get("village_album",{}).get("bonfire",{}).get("best",0)==6,page.result)
		await key(KEY_R)
		check("replay starts a fresh round",page.points==0 and page.state=="rhythm")
		await key(KEY_ESCAPE)
		check("leaving the circle restores input and the clock",not main.story.busy and not GameState.input_locked() and GameState.clock_paused and not main.player.frozen and main.get_viewport().get_camera_3d()==camera)
	var written:=GameState.save_game()
	GameState.flags.erase("village_album")
	var loaded:=GameState.load_game()
	var book: Dictionary=GameState.flags.get("village_album",{})
	check("both pages survive the real database save and reload",written and loaded and book.get("water",{}).get("visits",0)==1 and book.get("bonfire",{}).get("best",0)==6,book)
	GameState.from_dict(old)
	GameState.clock_paused=paused
	main.in_room=room[0]
	main.room_kind=room[1]
	main.world.set_region(room[2])
	main.world.set_indoor_look(room[3],room[4])
	main.player.global_transform=at
	main.player.set_facing(facing)
	main.player.frozen=frozen
	main.player.reset_physics_interpolation()
	main.world.update_time(GameState.minute,GameState.weather,true)
	await t.frames(3)
