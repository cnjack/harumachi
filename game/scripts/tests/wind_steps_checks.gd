extends RefCounted

const PATHS:={
	"Y03_stilt_home":[Vector2(-3.33,3.76),Vector2(1.94,3.76),Vector2(1.94,2.81),Vector2(-.7,2.81),2.415],
	"RV_rental":[Vector2(.55,2.08),Vector2(5.06,2.08),Vector2(5.06,1.23),Vector2(2.2,1.23),2.96],
	"RV_stilt":[Vector2(-1.22,2.8),Vector2(-1.22,-.48),Vector2(.48,-.48),1.86],
	"RV_granary":[Vector2(1.39,1.99),Vector2(1.39,-.79),1.48],
	"RV_hall":[Vector2(0,6.14),Vector2(0,3.45),.38],
}

func run(t: Node) -> void:
	var p: Player=t.main.player
	var rig: CameraRig=p.rig
	var before:=p.global_transform
	var facing:=p.model_root.rotation.y
	var locked:=p.frozen
	var vel:=p.velocity
	var old_pitch:=rig.pitch
	var was:=Audio.game_on
	var region: String=t.main.world.region
	var indoor: bool=t.main.world.indoor
	var was_auto:=p.auto_move
	var was_run:=p.auto_run
	var was_physics:=p.is_physics_processing()
	var was_fixed:=rig.fixed
	var was_seated:=p.seated
	var was_idle:=p.anim.idle_clip
	t.main.world.set_region("town")
	t.main.world.set_indoor_look(false)
	p.auto_run=false
	p.seated=false
	p.anim.set_idle("idle",true)
	rig.fixed=false
	Audio.game_on=false
	p.frozen=false
	p.set_physics_process(false)
	await t.get_tree().physics_frame
	# Exercise real move_and_slide contacts in the populated world, including scaled
	# and rotated copies. Physics delta stays fixed throughout these input samples.
	var counts:={}
	var paths_ok:=true
	var houses:=p.get_tree().get_nodes_in_group("walkable_houses")
	for house: Node3D in houses:
		if not house.is_visible_in_tree():continue
		var id: String=house.get_meta("model_id")
		var path: Array=PATHS[id]
		counts[id]=counts.get(id,0)+1
		var home: Vector2=path[0]
		p.global_position=house.to_global(Vector3(home.x,.06,home.y))
		p.velocity=Vector3.ZERO
		p.auto_move=Vector3.ZERO
		for i in 12:p._physics_process(1./60)
		var ok:=true
		var hi:=0.
		var floor_sound:=""
		var last:=path.size()-2
		for j in range(1,last*2+1):
			var to: Vector2=path[last-absi(j-last)]
			for f in 480:
				var here:=house.to_local(p.global_position)
				hi=maxf(hi,here.y)
				if hi>.2 and p._on_steps:floor_sound=p.ground_sound()
				var diff:=to-Vector2(here.x,here.z)
				if diff.length()<.058:break
				p.auto_move=(house.global_basis*Vector3(diff.x,0,diff.y)).normalized()
				p._physics_process(1./60)
				if f==479:
					print("STUCK ",id," ",house.global_position," step ",j," ",here," to ",to," hits ",_hits(p))
					ok=false
			if not ok:break
			p.auto_move=Vector3.ZERO
			for i in 7:p._physics_process(1./60)
			if j==last and absf(house.to_local(p.global_position).y-float(path.back()))>.11:ok=false;break
		var end:=house.to_local(p.global_position)
		ok=ok and absf(end.y)<.11 and absf(hi-float(path.back()))<.16 and floor_sound==("stone" if id=="RV_hall" else "wood")
		if not ok:print("ROUTE ",id," ",house.global_position," ",hi," ",floor_sound," ",end)
		paths_ok=paths_ok and ok
	print("STAIRS ",counts)
	t.check("WIND","all five stair designs are present in town",counts.size()==5,str(counts))
	t.check("WIND","every outdoor flight reaches the deck, turns and returns to ground with matching footsteps",paths_ok)
	p.auto_move=Vector3.ZERO
	p.velocity=Vector3.ZERO
	p.global_position=Vector3(18.,.06,5.)
	for i in 12:p._physics_process(1./60)
	var ev:=InputEventKey.new()
	ev.keycode=KEY_SPACE
	ev.physical_keycode=KEY_SPACE
	ev.pressed=true
	t.check("WIND","space is separate from interact",ev.is_action_pressed("jump") and not ev.is_action_pressed("interact"))
	GameState.lock_input("jump-test")
	t.check("WIND","modal inputs cannot launch a jump",not p.request_jump())
	GameState.unlock_input("jump-test")
	var base:=p.global_position.y
	var started:=p.request_jump()
	var apex:=base
	var again:=false
	for i in 60:
		p._physics_process(1./60)
		apex=maxf(apex,p.global_position.y)
		if i==21:again=p.request_jump()
	t.check("WIND","jump, tuck and recover once with floor contact",started and not again and apex-base>.43 and apex-base<.6 and p.is_on_floor() and absf(p.global_position.y-base)<.04 and p._jump_time<0.,str([started,again,apex,base,p.global_position]))
	rig.pitch=rig.PITCH_MIN
	rig.snap()
	t.check("WIND","look up past 60 degrees, with the boom above ground",(-rig.cam.global_basis.z).y>.86 and rig.arm.spring_length*sin(rig.pitch_node.rotation.x)<.9)
	var audio_ok:=true
	for surface: String in Audio.SURFACES:
		var a:=Audio.step_stream(surface)
		var b:=Audio.step_stream(surface)
		audio_ok=audio_ok and a!=null and b!=null and a!=b
	for fx: String in ["door_open","door_close","lift","land","brush_0","brush_1","brush_2"]:
		var clip:=Audio.stream("sfx/fx_"+fx+".wav")
		audio_ok=audio_ok and clip!=null and clip.get_length()>.18
	t.check("WIND","footfalls vary and door, jump and grass clips load",audio_ok)
	var tune:=Audio.stream(Audio._next_song("day")) as AudioStreamOggVorbis
	t.check("WIND","original instrumental cue crossfades with the local track",tune and tune.get_length()>80. and not tune.loop and Audio._next_song("day",true)=="music/day.ogg")
	var life:=t.main.get_node("EnvironmentLife") as Node
	p.global_position=Vector3(-13.,0.,-48.5)
	life.tick(.1)
	var near_water: float=life.river_gain
	p.global_position=Vector3(19.,0.,5.)
	life.tick(.1)
	t.check("WIND","the lotus bank has a quieter current that falls away on the street",near_water>.2 and near_water<.4 and life.river_gain==0.)
	t.check("WIND","the garden path sounds different from the surrounding grass",Layout.surface_at(Vector3(-13,0,-46),false)=="gravel" and Layout.surface_at(Vector3(-16,0,-46),false)=="grass")
	var banner:=t.main.world.find_child("Hyper3D_pennant",true,false) as MeshInstance3D
	t.check("WIND","the combined pennant keeps a physical pole anchor",banner and banner.get_active_material(0) is ShaderMaterial and banner.get_active_material(0).get_shader_parameter("pennant"))
	p.global_position=Vector3(23.98,2.47,5.43)
	p.velocity=Vector3.ZERO
	p.set_facing(PI*.5)
	for i in 12:p._physics_process(1./60)
	t.check("WIND","upper door is reachable under the eaves and guards against head strikes",p.target!=null and p.target.id=="loft_door" and is_finite(p.eave_height) and not p.request_jump(),str([p.target,p.global_position,p.eave_height]))
	t.main.world.set_region(region)
	t.main.world.set_indoor_look(indoor)
	p.global_transform=before
	p.velocity=vel
	p.set_facing(facing)
	p.frozen=locked
	p.set_physics_process(was_physics)
	p.seated=was_seated
	p.auto_move=was_auto
	p.auto_run=was_run
	p.anim.set_idle(was_idle,true)
	rig.fixed=was_fixed
	rig.pitch=old_pitch
	rig.snap()
	Audio.game_on=was

func _hits(p: Player) -> Array:
	var hits: Array=[]
	for i in p.get_slide_collision_count():
		var hit:=p.get_slide_collision(i)
		hits.append([hit.get_collider().get_path(),hit.get_normal()])
	return hits
