class_name CameraRig
extends Node3D
## Third-person high camera: limited pitch, free yaw (mouse drag / , .), wheel zoom,
## spring-arm collision so walls never come between camera and player.

const PITCH_MIN := -64.0
const PITCH_MAX := 58.0
const DIST_MIN := 3.5
const DIST_MAX := 10.0

var target: Node3D
var yaw := 0.0
var pitch := 35.0
var dist := 6.5
var fixed := false          # house mode: fixed yaw diorama view that still follows the player
var collide := true:        # the spring arm is off indoors (cut-away walls must not pull it in)
	set(v):
		collide = v
		arm.collision_mask = (WorldBuilder.L_SOLID | WorldBuilder.L_CAMERA) if v else 0
var _drag := false
var _eave_limit:=INF
var yaw_node := Node3D.new()
var pitch_node := Node3D.new()
var arm := SpringArm3D.new()
var cam := Camera3D.new()
var _fade_model: Node = null
var _fade_meshes: Array[MeshInstance3D] = []
var _fade_amount := -1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	top_level = true
	add_child(yaw_node)
	yaw_node.add_child(pitch_node)
	pitch_node.add_child(arm)
	arm.add_child(cam)
	arm.collision_mask = WorldBuilder.L_SOLID | WorldBuilder.L_CAMERA
	var sh := SphereShape3D.new()
	sh.radius = 0.25
	arm.shape = sh
	arm.margin = 0.1
	cam.fov = 50.0
	cam.near = 0.1
	cam.far = LandscapeCoverage.FAR
	cam.current = true


func exclude(body: CollisionObject3D) -> void:
	arm.add_excluded_object(body.get_rid())


func snap() -> void:
	if target:
		global_position = target.global_position + Vector3(0, 1.25, 0)
	_eave_limit=target.eave_height if target is Player else INF
	_apply()
	if target: target.reset_physics_interpolation()
	reset_physics_interpolation()
	_update_body_fade()


func _apply() -> void:
	yaw_node.rotation.y = deg_to_rad(yaw)
	# Ease under the mountain hall's lintel without overwriting the user's zoom.
	var shelter:=0.
	if target and not fixed:
		var p:=target.global_position
		if p.y>25. and p.z<203.:
			shelter=smoothstep(187.9,193.8,p.z)*(1.-smoothstep(4.45,6.,absf(p.x-15.)))
	# Tilt the lens independently once the boom nears ankle height.
	# Dolly towards the shoulder in a continuous arc, preserving the user's zoom.
	var angle:=deg_to_rad(lerpf(pitch,minf(pitch,10.),shelter))
	var sky:=smoothstep(0.,48.,-pitch)
	var length:=lerpf(dist,minf(dist,3.17),shelter)
	arm.spring_length=lerpf(length,minf(length,1.92),sky)
	# Below a raised roof bring the boom level, rather than retracting it
	# all the way into the player's back. Keep yaw and movement aligned.
	if is_finite(_eave_limit) and not fixed:
		var rise:=clampf(_eave_limit-global_position.y-.78,.10,arm.spring_length)
		angle=minf(angle,asin(rise/arm.spring_length))
	var boom:=maxf(angle,-asin(.73/arm.spring_length))
	pitch_node.rotation.x=-boom
	cam.rotation.x=boom-angle
	if collide:
		arm.collision_mask=WorldBuilder.L_SOLID | WorldBuilder.L_CAMERA | (WorldBuilder.L_GROUND if pitch<0. else 0)


func _unhandled_input(event: InputEvent) -> void:
	if fixed or GameState.input_locked():
		_drag = false
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_drag = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = clampf(dist - 0.5, DIST_MIN, DIST_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = clampf(dist + 0.5, DIST_MIN, DIST_MAX)
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		var s := 0.25 * float(GameState.settings.get("mouse_sens", 1.0))
		yaw -= mm.relative.x * s
		var inv := -1.0 if GameState.settings.get("invert_y", false) else 1.0
		pitch = clampf(pitch + mm.relative.y * s * inv, PITCH_MIN, PITCH_MAX)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	# Character and camera share physics snapshots; interpolation supplies the
	# rendered positions between ticks without making the avatar drift on screen.
	var want := target.global_position + Vector3(0, 1.25, 0)
	global_position = global_position.lerp(want, 1.0 - exp(-10.0 * delta))
	if not fixed and not GameState.input_locked():
		var k := Input.get_axis("cam_left", "cam_right")
		yaw -= k * 90.0 * delta
	if target is Player and not fixed and is_finite(target.eave_height):
		_eave_limit=target.eave_height
	elif is_finite(_eave_limit):
		_eave_limit+=delta*7.
		if _eave_limit>global_position.y+dist:_eave_limit=INF
	_apply()


func _process(_delta: float) -> void:
	if target == null: return
	_update_body_fade()

func _update_body_fade() -> void:
	# Retraction under a roof can put the follow camera inside the avatar.
	# Change only this instance's rendering; its collision stays in place.
	if not target is Player:return
	var model: Node=(target as Player).model
	if not is_instance_valid(model):return
	if model!=_fade_model:
		_fade_model=model
		_fade_meshes.clear()
		for mesh: MeshInstance3D in WorldBuilder.find_meshes(model):_fade_meshes.append(mesh)
		_fade_amount=-1.0
	var amount: float=0.0
	if get_viewport().get_camera_3d()==cam:
		var focus: Vector3=target.get_global_transform_interpolated().origin+Vector3.UP*1.25
		var camera_position: Vector3=cam.get_global_transform_interpolated().origin
		amount=clampf((1.8-camera_position.distance_to(focus))/.8,0.0,1.0)
	if amount==_fade_amount:return
	_fade_amount=amount
	for mesh: MeshInstance3D in _fade_meshes:mesh.transparency=amount


func forward_yaw() -> float:
	return deg_to_rad(yaw)
