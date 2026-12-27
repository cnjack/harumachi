class_name FishingView
extends Node3D
## Small rod, line, float and rings stay in the actual landscape while fishing.
var player: Player
var hook := Vector3.ZERO
var rod: MeshInstance3D
var bobber: MeshInstance3D
var ring: MeshInstance3D
var cord := MeshInstance3D.new()
var _line_material: StandardMaterial3D
var _clock := 0.0
var _skeleton: Skeleton3D
var _hand_bone := -1
var pose: FishingPose
var _droplets: Array[MeshInstance3D] = []
var _session: FishingSession
var wheel: MeshInstance3D
var catch_model: FieldAnimal
var world: WorldBuilder
var bank_camera: Camera3D
var _portrait: Camera3D
var _shore:=Vector3.ZERO

func setup(who: Player,water: Vector3) -> void:
	player=who;hook=water
	if player.model:
		var skeletons:=player.model.find_children("*","Skeleton3D",true,false)
		if not skeletons.is_empty():
			_skeleton=skeletons[0] as Skeleton3D
			_hand_bone=LivingPose.bone(_skeleton,"hand.R")
			pose=FishingPose.new();_skeleton.add_child(pose)
			pose.prepare(player,hook)
	rod=FieldProps.item(self,"pole")
	wheel=FieldProps.item(self,"reel")
	bobber=FieldProps.float_at(self,water)
	bobber.hide()
	rod.hide()
	wheel.hide()
	ring=MeshInstance3D.new()
	var ripple := TorusMesh.new()
	ripple.inner_radius=.28;ripple.outer_radius=.30;ripple.rings=32;ripple.ring_segments=6
	ring.mesh=ripple
	var white := StandardMaterial3D.new()
	white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color=Color(.83,.95,.91,.66);white.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override=white;add_child(ring)
	_line_material=StandardMaterial3D.new();_line_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.albedo_color=Color(.84,.87,.76)
	add_child(cord)
	# Reuse a small set of droplets for the single splash at the instant of a bite.
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius=.018
	drop_mesh.height=.066
	drop_mesh.radial_segments=6
	drop_mesh.rings=3
	for index: int in 8:
		var drop := MeshInstance3D.new()
		drop.name = "Spray_%d"%index
		drop.mesh=drop_mesh
		drop.material_override=white
		drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.hide()
		add_child(drop)
		_droplets.append(drop)
	if is_instance_valid(pose):pose.modification_processed.connect(_sync_from_pose)

func update_view(session: FishingSession,delta: float,holding:=true) -> void:
	_session=session
	_clock+=delta
	var species:=str(session.result.get("fish",""))
	var carrying: bool=session.state==FishingSession.State.LANDED and not session.assigned and session.derby==null and not session.aiming and world!=null and FieldAnimal.LENGTHS.has(species)
	if is_instance_valid(pose):
		pose.session=session
		pose.phase=_clock
		pose.length_m=0.
		if session.state==FishingSession.State.REEL:
			pose.spool+=delta*(7.2 if holding else -.72*session.tension)
		if carrying:
			if not is_instance_valid(catch_model):
				catch_model=FieldAnimal.new()
				add_child(catch_model)
			catch_model.dress(world,species)
			pose.length_m=float(session.result.cm)*.01
			catch_model.scale=Vector3.ONE*pose.length_m/float(FieldAnimal.LENGTHS[species])
			catch_model.tail(_clock*13.)
	if is_instance_valid(catch_model):catch_model.visible=carrying
	if is_instance_valid(_portrait) and not carrying:_restore_camera()
	if not is_instance_valid(pose):_render_view(session)

func _restore_camera() -> void:
	if _portrait.current and is_instance_valid(bank_camera):bank_camera.make_current()
	_portrait.queue_free()
	_portrait=null

func _show_catch() -> void:
	if not is_instance_valid(catch_model) or not catch_model.visible:return
	var advance:=smoothstep(0.,.492,_session.timer)
	var from:=_shore if not _shore.is_zero_approx() else hook
	catch_model.global_position=from.lerp(pose.held_fish,advance)+Vector3.UP*sin(PI*advance)*.51
	catch_model.rotation=Vector3(-.14+.32*(1.-advance),player._face_yaw+PI*.5,.04*sin(_clock*5.))
	if advance>=.98 and not is_instance_valid(_portrait) and is_instance_valid(bank_camera) and bank_camera.current:
		_portrait=Camera3D.new()
		add_child(_portrait)
		var ahead:=Vector3.BACK.rotated(Vector3.UP,player._face_yaw)
		_portrait.global_position=player.global_position+ahead*1.992-ahead.cross(Vector3.UP)*.679+Vector3.UP*1.42
		_portrait.look_at(player.global_position+ahead*.133+Vector3.UP*1.011)
		_portrait.fov=37.
		_portrait.make_current()

func _sync_from_pose() -> void:
	# Read while the modifier is applied: Skeleton3D restores its base poses later.
	if _session != null and is_instance_valid(rod):_render_view(_session)

func _render_view(session: FishingSession) -> void:
	# Offset the existing float, splash and line together. The centre of
	# each fishing spot remains the neutral landing point for regular casts.
	var bank:=hook-player.global_position
	bank.y=0.
	bank=bank.normalized()
	var landing:=hook+bank.cross(Vector3.UP)*session.splash.x*2.2-bank*session.splash.y*1.4
	var bite := session.state == FishingSession.State.BITE
	var age := session.timer
	for i: int in _droplets.size():
		var drop := _droplets[i]
		var speed := 2.0 + .28 * float(i%4)
		var y := speed*age - 4.9*age*age
		drop.visible = bite and y>0.
		if drop.visible:
			drop.global_position = landing + Vector3.UP*y + Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*age*(.62+.25*float(i%3))
	var active := session.state in [FishingSession.State.CAST,FishingSession.State.WAIT,FishingSession.State.BITE,FishingSession.State.REEL]
	bobber.visible=active;ring.visible=active;cord.visible=active
	var forward := landing-player.global_position
	forward.y=0;forward=forward.normalized()
	rod.visible=active or session.state==FishingSession.State.READY
	wheel.visible=rod.visible
	if not rod.visible:
		_show_catch()
		return
	if is_instance_valid(pose):
		rod.global_transform=pose.pole_transform
		wheel.global_transform=pose.wheel_transform
	var tip:=rod.to_global(FieldProps.TIP)
	var float_pos := landing+Vector3(sin(_clock*1.1)*.04,.052+sin(_clock*2.5)*.018,0)
	if bite:float_pos.y-=.111+.052*sin(age*14.)
	if session.state==FishingSession.State.REEL:
		var near_water := player.global_position+forward*.7
		near_water.y = hook.y
		float_pos = landing.lerp(near_water,session.reel_progress*.75)
		float_pos.y += .065 + .017*sin(_clock*4.)
		_shore=float_pos
	if session.state==FishingSession.State.CAST:
		var flight:=smoothstep(.24,1.,session.timer/FishDerby.FLIGHT)
		float_pos=(tip-Vector3.UP*.36).lerp(landing+Vector3.UP*.046,flight)+Vector3.UP*sin(flight*PI)*.84
		bobber.rotation.x=.84*sin(flight*PI)
	else:
		bobber.rotation.x=.065*sin(_clock*2.14)
	bobber.global_position=float_pos
	ring.global_position=Vector3(float_pos.x,hook.y+.018,float_pos.z)
	ring.visible=active and session.state!=FishingSession.State.CAST
	var wave := .52+fmod(age*2.8,2.2) if bite else .48+fmod(_clock*.46,1.02)
	ring.scale=Vector3(wave,1,wave)
	var line := ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,_line_material)
	for i in 17:
		var t := float(i)/16.0
		line.surface_add_vertex(tip.lerp(bobber.to_global(FieldProps.ANTENNA),t)-Vector3(0,sin(t*PI)*(.10 if session.state==FishingSession.State.REEL else .3),0))
	line.surface_end();cord.mesh=line

func _exit_tree() -> void:
	if is_instance_valid(_portrait):_restore_camera()
	if is_instance_valid(pose):
		pose.active=false
		pose.queue_free()
