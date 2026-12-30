class_name Player
extends CharacterBody3D
## Camera-relative motion. Match the village rig to actual ground travel.

signal interact_requested(target: Interactable)
signal target_changed(target: Interactable)

const WALK := 1.8
const RUN := 3.7
const ACCEL := 13.5 # metres per second squared, independent of input direction
const BRAKE := 25.0
const PUSH_TIME := .34
const FIDGETS := ["look","stretch","look"]
const REST_TIMES := [6.2,11.4,8.8]
const GRAVITY := 22.0
const LIFT := .15
const TOUCH := .60
const IMPULSE := 4.8
var _jump_time:=-1.
var _in_air:=false
var _step_surface:=""
var stair: StaticBody3D
var _on_steps:=false
var _tread:=-100
var eave_height:=INF
var _brush_distance:=0.
var _next_brush:=.43

var rig: CameraRig
var model: Node3D
var model_root := Node3D.new()
var story: Node          # provides prompt_for(id) -> String
var target: Interactable
var seated := false
var seat_target: Interactable
var frozen := false
var auto_move := Vector3.ZERO   # autoplay: world-space direction, overrides keyboard input
var auto_run := false
var _walk_t := 0.0
var _speed_now := 0.0
var _notice_time:=0.
var _launch:=0.
var _jogging:=false
var _rest_time:=0.
var _rest_index:=0
var _rest_clip:=""
var _face_yaw := 0.0
var anim: CharAnim
var _in_own_move := false
var _skip_snap_next := false
var _physics_position := Vector3.INF
var ears: AudioListener3D


func _notification(what: int) -> void:
	# A teleport (any external write to our transform, e.g. warping the player into a
	# shop/house/farm) can leave floor-snap's probe brushing a nearby prop's edge and
	# shove the player a meter or more on the very next physics frame. Skip snapping for
	# just that one frame; move_and_slide() itself sets _in_own_move so it isn't caught here.
	if what == NOTIFICATION_TRANSFORM_CHANGED and not _in_own_move:
		# Transform notifications can arrive after move_and_slide has returned.
		# A completed physics move is not a teleport and must keep its snapshots.
		if global_position.is_equal_approx(_physics_position): return
		_skip_snap_next = true
		_reset_jump()
		_rest_time=0.
		_launch=0.
		_jogging=false
		if is_inside_tree(): reset_physics_interpolation()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	collision_layer = WorldBuilder.L_ACTORS
	collision_mask = WorldBuilder.L_GROUND | WorldBuilder.L_SOLID | WorldBuilder.L_ACTORS | WorldBuilder.L_PLACED | WorldBuilder.L_BLOCK
	floor_snap_length = 0.3
	floor_max_angle=deg_to_rad(46.)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	add_child(cs)
	add_child(model_root)
	ears=AudioListener3D.new();ears.name="PlayerEar";ears.position.y=1.5;add_child(ears);ears.make_current()
	set_meta("audit_model", "RV_sora")
	var ps := WorldBuilder.model_scene("RV_sora")
	if ps:
		model = ps.instantiate()
	else:
		model = _capsule_model(Color(0.55, 0.78, 0.66))
	model_root.add_child(model)
	anim = CharAnim.new(model)
	anim.enable_jump()
	anim.stepped.connect(func():
		if Audio.game_on and is_on_floor() and not _on_steps and _jump_time<0. and not seated:
			Audio.footstep(ground_sound(),-10. if _jogging else -13.))
	for mi in WorldBuilder.find_meshes(model):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_physics_position = global_position


static func _capsule_model(c: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.28
	cm.height = 1.6
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = m
	mi.position.y = 0.8
	n.add_child(mi)
	return n


func set_facing(yaw_rad: float) -> void:
	_face_yaw = yaw_rad
	model_root.rotation.y = yaw_rad


func face_towards(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		set_facing(atan2(d.x, d.z))


func ground_sound() -> String:
	if not _step_surface.is_empty():return _step_surface
	return Layout.surface_at(global_position,GameState.player_in_room)


func stair_phase() -> float:
	var profile: Vector4=stair.get_meta("treads")
	var up: Vector3=stair.get_meta("uphill")
	return (stair.to_local(global_position).dot(up)-profile.x)/profile.y


func _support() -> void:
	if is_on_floor() and get_slide_collision_count()==0:return
	if is_on_floor():eave_height=INF
	_step_surface=""
	_on_steps=false
	stair=null
	if not is_on_floor():return
	for i in get_slide_collision_count():
		var hit:=get_slide_collision(i)
		if hit.get_normal().y<.53:continue
		var body:=hit.get_collider()
		if body and body.has_meta("surface"):
			_step_surface=body.get_meta("surface")
			_on_steps=body.has_meta("treads")
			if _on_steps:
				stair=body
			var building:=body.get_parent() as Node3D
			if building and building.has_meta("eaves"):
				eave_height=building.to_global(Vector3.UP*float(building.get_meta("eaves"))).y
			return


func _reset_jump() -> void:
	if _jump_time>=0.:
		velocity.y=0.
		_jump_time=-1.
		_in_air=false
		if anim and anim.valid() and anim.ap.current_animation=="movement/jump":
			anim.set_idle(anim.idle_clip,true)
	_step_surface=""
	_on_steps=false
	stair=null
	_tread=-100
	_brush_distance=0.
	eave_height=INF


func request_jump() -> bool:
	if seated or frozen or GameState.input_locked() or _jump_time>=0. or not is_on_floor():return false
	if is_finite(eave_height) and eave_height-global_position.y<2.16:return false
	if not anim or not anim.valid() or anim.idle_clip!="idle" or (anim.busy() and _rest_clip.is_empty()):return false
	_rest_time=0.
	_rest_clip=""
	_launch=0.
	_jump_time=0.
	anim.jump()
	return true


func _jump_tick(delta: float) -> void:
	if _jump_time<0.:return
	if _jump_time<LIFT:
		if frozen or GameState.input_locked() or not is_on_floor():
			_reset_jump()
			return
		if _jump_time+delta>=LIFT-.00001:
			_jump_time=LIFT
			velocity.y=IMPULSE
			_in_air=true
			if Audio.game_on:Audio.fx("lift",-12.)
			return
	_jump_time+=delta
	if _in_air and _jump_time>=TOUCH-.015:
		anim.ap.speed_scale=0.
	elif not _in_air and _jump_time>.78:
		_jump_time=-1.


func _physics_process(delta: float) -> void:
	if rig!=null and is_instance_valid(rig.cam):ears.rotation.y=rig.cam.global_rotation.y
	if seated:
		if _jump_time>=0.:_reset_jump()
		velocity=Vector3.ZERO;_speed_now=0.0;_physics_position=global_position
		_animate(delta);_update_target();return
	if not global_position.is_equal_approx(_physics_position):
		_skip_snap_next = true
		reset_physics_interpolation()
		_reset_jump()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif _on_steps:
		velocity.y=0.
	_jump_tick(delta)
	var input := Vector2.ZERO
	var can_move := not frozen and not GameState.input_locked()
	if can_move:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, rig.forward_yaw() if rig else 0.0)
	var spd := RUN if (can_move and Input.is_action_pressed("sprint")) else WALK
	if auto_move != Vector3.ZERO and not frozen:
		dir = auto_move
		spd = RUN if auto_run else WALK
	# Keep a steady stride on a flight, even with Shift held.
	if _on_steps and not _in_air:
		var step: Vector4=stair.get_meta("treads")
		spd=minf(spd,Vector2(step.y,step.z).length()*(3.23 if spd==RUN else 2.57))
	var want := dir * spd
	# Take a first step while the pose gains weight. A single vector ramp
	# gives a diagonal start the same duration as a straight one.
	var travel:=Vector2(velocity.x,velocity.z)
	var desired:=Vector2(want.x,want.z)
	var accelerating:=desired.length_squared()>travel.length_squared() and travel.dot(desired)>=0.
	travel=travel.move_toward(desired,delta*(5.8 if _in_air else (ACCEL if accelerating else BRAKE)))
	velocity.x=travel.x
	velocity.z=travel.y
	_notice_time=maxf(0.,_notice_time-delta)
	var predicted:=global_position+velocity*delta
	if VillageTeam.crossing(global_position,predicted):
		velocity.z=0.
		if _notice_time<=0.:
			_notice_time=3.
			GameState.toast.emit(VillageTeam.locked(predicted))
	_in_own_move = true
	if _skip_snap_next:
		floor_snap_length = 0.0
	floor_constant_speed=_on_steps
	move_and_slide()
	if _skip_snap_next:
		floor_snap_length = 0.3
		_skip_snap_next = false
	_physics_position = global_position
	_in_own_move = false
	_support()
	if _in_air and is_on_floor():
		_in_air=false
		_jump_time=TOUCH
		anim.ap.speed_scale=1.
		anim.ap.seek(TOUCH,true)
		if Audio.game_on:
			Audio.footstep(ground_sound(),-8.)
			Audio.fx("land",-12.)
	var shift:=get_position_delta()
	var speed:=Vector2(shift.x,shift.z).length()/delta
	if _on_steps:
		speed=shift.length()/delta
		# One contact per tread, including the descent. Do not also play
		# the longer level-walk clip's heel strikes on these steps.
		var phase:=stair_phase()
		if _tread==-100:_tread=roundi(phase)
		elif absf(phase-_tread)>.58:
			_tread=roundi(phase)
			if Audio.game_on and _jump_time<0.:Audio.footstep(ground_sound(),-13.)
	else:_tread=-100
	if is_on_floor() and _jump_time<0. and speed>.18 and ground_sound()=="grass":
		_brush_distance+=shift.length()
		if _brush_distance>_next_brush:
			_next_brush=randf_range(1.35,2.12)
			_brush_distance=0.
			if Audio.game_on:Audio.fx("brush_%d"%randi_range(0,2),-15. if speed>2. else -19.)
	else:
		_brush_distance=0.
		_next_brush=.43
	var running:=not _on_steps and spd==RUN and desired.length()>WALK
	if running and _speed_now<.20 and speed>=.20:
		_launch=PUSH_TIME
	if not running or speed<.20:_launch=0.
	_jogging=running or (_jogging and desired.is_zero_approx() and speed>=.25)
	_speed_now=minf(speed,RUN)
	if dir.length() > 0.1:
		var t := atan2(dir.x, dir.z)
		_face_yaw = lerp_angle(_face_yaw, t, 1.0 - exp(-14.0 * delta))
		model_root.rotation.y = _face_yaw
	_animate(delta)
	_update_target()


func _animate(delta: float) -> void:
	if model == null:
		return
	if anim and anim.valid():
		if _jump_time>=0.:
			model.rotation.x=lerpf(model.rotation.x,0.,1.-exp(-24.*delta))
			return
		_rest_gesture(delta)
		anim.update(_speed_now,_jogging)
		# The first supporting leg accepts the weight before the stride settles.
		_launch=maxf(0.,_launch-delta)
		var push:=sin(PI*_launch/PUSH_TIME) if _speed_now>.2 else 0.
		var lean:=.028*smoothstep(WALK,RUN,_speed_now)+.068*push
		if _on_steps and velocity.length()>.1:lean=.10 if velocity.dot(get_floor_normal())<0. else .028
		model.rotation.x=lerpf(model.rotation.x,lean,1.-exp(-16.*delta))
		return
	if _speed_now > 0.2:
		_walk_t += delta * (6.0 + _speed_now * 1.4)
		model.position.y = absf(sin(_walk_t)) * 0.045 * clampf(_speed_now / WALK, 0.6, 1.5)
		model.rotation.z = sin(_walk_t) * 0.035
		model.rotation.x = 0.06 * clampf(_speed_now / RUN, 0.0, 1.0)
	else:
		_walk_t += delta * 2.0
		model.position.y = lerpf(model.position.y, 0.0, 1.0 - exp(-12.0 * delta))
		model.rotation.z = lerpf(model.rotation.z, 0.0, 1.0 - exp(-12.0 * delta))
		model.rotation.x = lerpf(model.rotation.x, 0.0, 1.0 - exp(-12.0 * delta))
		model.scale = Vector3(1, 1.0 + sin(_walk_t) * 0.006, 1)


func _rest_gesture(delta: float) -> void:
	# Only cancel a gesture we started. Story, tools, camera and seated poses
	# own their animations even if input was locked partway through a pause.
	var relaxed:=not frozen and not seated and GameState.time_running() and anim.idle_clip=="idle"
	if not relaxed or _speed_now>.1 or not auto_move.is_zero_approx():
		if not _rest_clip.is_empty() and anim.ap.current_animation==_rest_clip and anim.busy():
			anim.set_idle(anim.idle_clip,true)
		_rest_clip=""
		_rest_time=0.
		return
	if anim.busy():return
	_rest_clip=""
	_rest_time+=delta
	if _rest_time>=REST_TIMES[_rest_index]:
		_rest_clip=FIDGETS[_rest_index]
		anim.play_once(_rest_clip,.90)
		_rest_index=(_rest_index+1)%FIDGETS.size()
		_rest_time=0.


func _update_target() -> void:
	if seated:
		if target!=seat_target:target=seat_target;target_changed.emit(target)
		return
	var best: Interactable = null
	var best_score := INF
	if not frozen and _jump_time<0. and not GameState.input_locked():
		var fwd := Vector3(sin(_face_yaw), 0, cos(_face_yaw))
		var space := get_world_3d().direct_space_state
		for n in get_tree().get_nodes_in_group("interactables"):
			var it := n as Interactable
			if not it.is_visible_in_tree():
				continue
			var d := it.global_position - global_position
			var flat := Vector2(d.x, d.z).length()
			if it.id=="loft_door" and global_position.y<2.12:continue
			if it.id=="home_door" and (_on_steps or global_position.y>.38):continue
			if flat > it.radius or absf(d.y) > 3.0:
				continue
			if story and story.prompt_for(it.id) == "":
				continue
			var ang := 0.0
			if flat > 0.2:
				ang = acos(clampf(fwd.dot(Vector3(d.x, 0, d.z).normalized()), -1.0, 1.0))
			var score := flat + ang * 0.9
			if score >= best_score:
				continue
			# line of sight from chest to the target point (ignore own and target bodies)
			var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.1, 0), it.global_position, WorldBuilder.L_SOLID | WorldBuilder.L_PLACED)
			var ex: Array[RID] = [get_rid()]
			if it.body:
				ex.append(it.body.get_rid())
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit.position as Vector3).distance_to(it.global_position) > 0.6:
				continue
			best = it
			best_score = score
	if best != target:
		target = best
		target_changed.emit(target)


func _unhandled_input(event: InputEvent) -> void:
	if frozen or GameState.input_locked():
		return
	if event.is_action_pressed("jump") and not event.is_echo():
		if request_jump():get_viewport().set_input_as_handled()
		return
	if _jump_time>=0.:return
	if event.is_action_pressed("interact") and not event.is_echo() and target:
		get_viewport().set_input_as_handled()
		interact_requested.emit(target)
