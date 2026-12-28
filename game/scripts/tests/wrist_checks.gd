extends RefCounted
## Skeleton3D resets the pose after the modifier stack. Read the rendered
## elbow, wrist and knuckles inside modification_processed, not later.
var samples:=[0,0,0]
var bend:=0.
var open_bend:=0.
var can_clearance:=INF
var trunk_clearance:=INF
var carry_tilt:=0.
var rotation:=0.
var worst_at:=0.
var tracked:=false
var face_clearance:=INF
var handle_flex:=INF
var radii: Array[float]=[]
var shoes: Dictionary={}
var ankle_angle:=0.
var sideways:=0.
var slide:=0.
var sole_gap:=INF
var spade_clearance:=INF
var stance_width:=0.
var knee_width:=0.
var tool_error:=0.
var barrel: Array[float]=[]
var grip_ok:=true
var brace_gap:=0.
var support_gap:=0.
var support_clear:=true
var cut_pose_ok:=true
var harvest:=false
var entry_outside:=INF
var entry_drop:=INF
var exit_outside:=INF
const GRIP_PHASES:=[.356,.44,.501,.61,.774]

func watch(move: FieldMotion,runner: Node) -> void:
	if tracked:return
	tracked=true
	harvest=move is HarvestMotion
	move.modification_processed.connect(_measure.bind(move,runner))

func _measure(move: FieldMotion,runner: Node) -> void:
	var sk:=move.get_skeleton()
	var u:=move.phase
	samples[0 if u<.30 else (1 if u<.60 else 2)]+=1
	if u>=.30 and u<=.70 and move.task in ["pick","sow","till","fert"]:
		stance_width=maxf(stance_width,absf(move.pose_of("foot.L").origin.x-move.pose_of("foot.R").origin.x))
		knee_width=maxf(knee_width,absf(move.pose_of("shin.L").origin.x-move.pose_of("shin.R").origin.x))
	if move.task in ["sow","till","fert"] and u>=.4 and u<=.56:
		var knuckle:=sk.get_bone_global_pose(LivingPose.bone(sk,"LeftHandMiddle1")).origin
		brace_gap=maxf(brace_gap,knuckle.distance_to(move.pose_of("shin.L").origin))
	if move is HarvestMotion and move.braced and u>=.625 and u<=.80:
		# Check the lift itself. The elbows can match at both ends while
		# taking opposite arcs around the sides of the fruit.
		carry_tilt=maxf(carry_tilt,absf(move.pose_of("fore.L").origin.y-move.pose_of("fore.R").origin.y))
	if move is HarvestMotion and move.kind in CropPlant.CUT and u>.704 and u<.86:
		# After the cut, the free elbow used to fold across the chest
		# while the elbow on the blade side rose above the shoulder.
		var left:=move.pose_of("fore.L").origin-move.pose_of("upper.L").origin
		var right:=move.pose_of("fore.R").origin-move.pose_of("upper.R").origin
		if left.x<-.02 or maxf(left.y,right.y)>-.065:cut_pose_ok=false
	if u>.1 and u<.90 and move.task in ["collect","water","drink"]:
		_check_support(move,u)
	if u>=.4 and u<=.81:
		var prop: MeshInstance3D=move.blade if move is HarvestMotion else move.tool
		if prop:
			var id: String=prop.get_meta("model_id","")
			var axis: Vector3=prop.global_basis.y
			if id in ["HW_basket","HW_can"]:axis=prop.global_basis.x
			elif id=="HW_scoop":axis=prop.global_basis.z
			tool_error=maxf(tool_error,handle_error(sk,axis))
			if barrel.is_empty() and u>=.485:
				_check_handle(move,axis,id,runner)
	for side: String in ["R","L"]:
		var prefix:="Right" if side=="R" else "Left"
		if move.task in ["pick","sow","till","fert"] and u>=.11 and u<=.86:
			_check_stance(sk,side,u)
		var fore:=sk.get_bone_global_pose(LivingPose.bone(sk,"fore."+side)).origin
		var hand:=LivingPose.bone(sk,"hand."+side)
		var wrist:=sk.get_bone_global_pose(hand).origin
		if u<.16 and move.task in ["sow","till","pick","fert"]:
			_check_step(sk,side)
		if side=="R" and move.task=="pick" and not (move is HarvestMotion) and u>.18 and u<.77:
			# Approximate the trouser leg and forearm as two capsules.
			var thigh:=move.pose_of("thigh.R").origin
			var knee:=move.pose_of("shin.R").origin
			var closest:=Geometry3D.get_closest_points_between_segments(thigh,knee,fore,wrist)
			spade_clearance=minf(spade_clearance,closest[0].distance_to(closest[1]))
		var knuckle:=sk.get_bone_global_pose(LivingPose.bone(sk,prefix+"HandMiddle1")).origin
		# The middle knuckle sits off the palm axis. Include both edges of
		# the hand before it closes on a crop, even while blending from walk.
		if u>=.025 and u<=.145 and (side=="L" or (move is HarvestMotion and not move.left_load)):
			var row:=knuckle
			for digit: String in ["Index","Ring","Pinky"]:
				row+=sk.get_bone_global_pose(LivingPose.bone(sk,prefix+"Hand"+digit+"1")).origin
			open_bend=maxf(open_bend,rad_to_deg((wrist-fore).angle_to(row*.25-wrist)))
		if side=="L" and move.task in ["water","drink"] and (u<.25 or u>.68):
			var thigh:=move.pose_of("thigh.L").origin
			var knee:=move.pose_of("shin.L").origin
			var nearest:=Geometry3D.get_closest_points_between_segments(thigh,knee,fore,knuckle)
			can_clearance=minf(can_clearance,nearest[0].distance_to(nearest[1]))
		# An aligned wrist can still travel straight through the shirt on
		# release. Check the forearm segment against the rising torso.
		if u>=.67 and u<=.945:
			var hip:=move.pose_of("hips").origin
			var chest:=move.pose_of("chest").origin
			var points:=Geometry3D.get_closest_points_between_segments(hip,chest,fore,wrist)
			trunk_clearance=minf(trunk_clearance,points[0].distance_to(points[1]))
		var degrees:=rad_to_deg((wrist-fore).angle_to(knuckle-wrist))
		if degrees>bend:
			bend=degrees
			worst_at=u
		if move is HarvestMotion:
			# Measure in the worker's frame, including the standing approach
			# before the tool appears. The two arms have opposite outward axes.
			var upper:=fore-move.pose_of("upper."+side).origin
			var outside:=upper.x if side=="L" else -upper.x
			if u>=.024 and u<=.10:
				entry_outside=minf(entry_outside,outside)
				entry_drop=minf(entry_drop,-upper.y)
			if u>=.94:exit_outside=minf(exit_outside,outside)
			# Approximate the centre of Sora's head from the bind mesh. Include
			# the supporting hand, especially on tall stems and the trowel.
			var head:=sk.get_bone_global_pose(LivingPose.bone(sk,"head"))*Vector3(0,.108,.04)
			for suffix: String in ["","Index1","Index3","Middle1","Middle3","Thumb1","Thumb2","Thumb3"]:
				var finger:=sk.get_bone_global_pose(LivingPose.bone(sk,prefix+"Hand"+suffix))
				face_clearance=minf(face_clearance,finger.origin.distance_to(head))
			if side=="R" and move.left_load and u>=.15 and u<=.25:
				# Before touching the plant the blade must already be held.
				var middle:=sk.get_bone_global_pose(LivingPose.bone(sk,"RightHandMiddle2")).origin
				handle_flex=minf(handle_flex,rad_to_deg((knuckle-wrist).angle_to(middle-knuckle)))
		var neutral:=sk.get_bone_rest(hand).basis.get_rotation_quaternion()
		rotation=maxf(rotation,rad_to_deg(neutral.angle_to(sk.get_bone_pose_rotation(hand))))

	if move is HarvestMotion and move.kind=="cucumber" and radii.size()<GRIP_PHASES.size() and u>=GRIP_PHASES[radii.size()]:
		_check_rind(move,runner)

# A hand can be close to the weave or the metal on the wrong side.
# Track the outer envelope in the tool's local units, including the
# approach and release. Only require contact while carrying the load.
func _check_support(move: FieldMotion,u: float) -> void:
	var sk:=move.get_skeleton()
	var local:=move.tool.global_transform.affine_inverse()*sk.global_transform
	var basket:=move.task=="collect"
	var gap:=INF
	for finger: String in ["Thumb","Index","Middle","Ring","Pinky"]:
		var joint:=LivingPose.bone(sk,"LeftHand"+finger+"3")
		var tip:=local*sk.get_bone_global_pose(joint).origin
		if basket:
			var radius:=Vector2(tip.x,tip.z).length()
			if tip.y<0. and radius<.86:support_clear=false
			if tip.y<0.:gap=minf(gap,absf(radius-.92))
		elif Vector2(tip.x,tip.z+.18).length()<.47:
			if tip.y>-.95:support_clear=false
			gap=minf(gap,absf(tip.y+.95))
	if (basket and u>=.68 and u<=.8) or (not basket and u>=.41 and u<=.65):
		support_gap=maxf(support_gap,gap*move.tool.global_basis.x.length())

# Check the actual shaft against the line across the knuckles. The index
# and little finger must both wrap it. A centred prop pivot alone can pass
# even when the tool runs through the fist along the forearm.
static func handle_error(sk: Skeleton3D,axis: Vector3) -> float:
	var wrist:=sk.get_bone_global_pose(LivingPose.bone(sk,"RightHand")).origin
	var middle:=sk.get_bone_global_pose(LivingPose.bone(sk,"RightHandMiddle1")).origin
	var index:=sk.get_bone_global_pose(LivingPose.bone(sk,"RightHandIndex1")).origin
	var pinky:=sk.get_bone_global_pose(LivingPose.bone(sk,"RightHandPinky1")).origin
	var across:=(index-pinky).slide((middle-wrist).normalized()).normalized()
	var alignment:=absf(across.dot((sk.global_basis.inverse()*axis).normalized()))
	return rad_to_deg(acos(clampf(alignment,.0,1.)))

# Three slices through the closed hand, in skeleton metres. The tool
# radii are measured on the GLBs. Include taper and the curved basket bow.
func _check_handle(move: FieldMotion,axis: Vector3,id: String,runner: Node) -> void:
	var sk:=move.get_skeleton()
	var line:=(sk.global_basis.inverse()*axis).normalized()
	var centre:=sk.to_local(move.palm_world.R)
	var radius: float={"HW_trowel":.020,"CL_sickle":.018,"HW_can":.017,
		"HW_scoop":.019,"HW_basket":.011}.get(id,.018)
	barrel=[INF,INF,INF]
	for mesh: MeshInstance3D in WorldBuilder.find_meshes(sk):
		if not mesh.skin:continue
		var points: PackedVector3Array=runner._skinned(mesh,sk)[0]
		for vertex in points:
			var point:=vertex-centre
			var along:=point.dot(line)
			if absf(along)>=.045:continue
			var slice:=clampi(floori((along+.045)/.03),0,2)
			barrel[slice]=minf(barrel[slice],point.slide(line).length())
	grip_ok=barrel.min()>radius-.006 and barrel.max()<radius+.008

# Use the final sampled sole, including the toe roll at the end of a walk.
func _check_step(sk: Skeleton3D,side: String) -> void:
	var support:=sk.get_node_or_null("CharacterFootSupport")
	if not support:return
	var ankle:=sk.get_bone_global_pose(LivingPose.bone(sk,"foot."+side))
	var hit: Dictionary=support.call("floor_below",sk.to_global(ankle.origin))
	if hit.is_empty():return
	for pt: Vector3 in support.call("points",sk,side):
		var top: float=support.call("visible_town_height",Vector2(pt.x,pt.z))
		sole_gap=minf(sole_gap,pt.y-maxf(top,hit.position.y))

# A planted ankle can still twist if the knee swings away from the toe.
# Include both steps in the angular check. Test the two fixed contacts
# only while both feet are down, using the actual poses in world space.
func _check_stance(sk: Skeleton3D,side: String,u: float) -> void:
	var foot:=LivingPose.bone(sk,"foot."+side)
	var rest:=sk.get_bone_rest(foot).basis.get_rotation_quaternion()
	ankle_angle=maxf(ankle_angle,rad_to_deg(rest.angle_to(sk.get_bone_pose_rotation(foot))))
	if u<.30 or u>.70:return
	var ankle:=sk.get_bone_global_pose(foot).origin
	var knee:=sk.get_bone_global_pose(LivingPose.bone(sk,"shin."+side)).origin
	var toe:=sk.get_bone_global_pose(LivingPose.bone(sk,"toe."+side)).origin
	var lateral:=Vector3.UP.cross(toe-ankle).normalized()
	sideways=maxf(sideways,absf(lateral.dot((knee-ankle).normalized())))
	var heel_world:=sk.to_global(ankle)
	var toe_world:=sk.to_global(toe)
	if not shoes.has(side):shoes[side]=[heel_world,toe_world]
	slide=maxf(slide,maxf(heel_world.distance_to(shoes[side][0]),toe_world.distance_to(shoes[side][1])))

# The middle section of CL_cucumber is about 36 mm in radius. Sample the
# real deformed mesh in crop space to catch both a hollow grip and fingers
# going through the rind. Only the test runner skins full vertices.
func _check_rind(move: HarvestMotion,runner: Node) -> void:
	var sk:=move.get_skeleton()
	var to_crop:=move.tool.global_transform.affine_inverse()*sk.global_transform
	var nearest:=INF
	for mesh: MeshInstance3D in WorldBuilder.find_meshes(sk):
		if not mesh.skin:continue
		var points: PackedVector3Array=runner._skinned(mesh,sk)[0]
		for vertex in points:
			var p:=to_crop*vertex
			if absf(p.y)<.57:nearest=minf(nearest,p.x*p.x+p.z*p.z)
	radii.append(sqrt(nearest)*move.tool.global_basis.x.length())

func touches_rind() -> bool:
	return radii.size()==GRIP_PHASES.size() and radii.min()>.028 and radii.max()<.050

func aligned() -> bool:
	if harvest and (not is_finite(entry_outside) or not is_finite(exit_outside)):return false
	return (samples.min()>0 and bend<29. and open_bend<11. and can_clearance>.103
		and is_finite(trunk_clearance) and trunk_clearance>.136 and carry_tilt<.055
		and rotation<50. and face_clearance>.132 and handle_flex>35.
		and ankle_angle<48. and sideways<sin(deg_to_rad(23.)) and slide<.005
		and stance_width<.37 and knee_width<.56 and tool_error<24. and grip_ok and brace_gap<.105
		and entry_outside>.01 and entry_drop>.115 and exit_outside>-.005
		and cut_pose_ok and support_clear and support_gap<.032 and sole_gap>-.004 and spade_clearance>.119)

func report() -> Dictionary:
	return {"phases":samples,"bend":snappedf(bend,.1),"wrist_rotation":snappedf(rotation,.1),
		"at":snappedf(worst_at,.01),"rind":radii,"open_bend":snappedf(open_bend,.1),
		"elbow_height_gap":carry_tilt,
		"trunk_clearance":trunk_clearance if is_finite(trunk_clearance) else null,
		"can_clearance":can_clearance if is_finite(can_clearance) else null,
		"head_distance":face_clearance if is_finite(face_clearance) else null,
		"handle_flex":handle_flex if is_finite(handle_flex) else null,
		"entry_outside":entry_outside if is_finite(entry_outside) else null,
		"entry_drop":entry_drop if is_finite(entry_drop) else null,
		"exit_outside":exit_outside if is_finite(exit_outside) else null,
		"cut_pose_ok":cut_pose_ok,"support_clear":support_clear,"support_gap":support_gap if is_finite(support_gap) else null,
		"brace":brace_gap,"stance":stance_width,"knees":knee_width,"shaft_angle":tool_error,"handle_radii":barrel,
		"ankle":snappedf(ankle_angle,.1),"lateral":snappedf(rad_to_deg(asin(sideways)),.1),"slide":slide,
		"sole_gap":sole_gap if is_finite(sole_gap) else null,
		"spade_clearance":spade_clearance if is_finite(spade_clearance) else null}
