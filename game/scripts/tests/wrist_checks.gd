extends RefCounted
## Skeleton3D resets the pose after the modifier stack. Read the rendered
## elbow, wrist and middle knuckle inside modification_processed, not later.
var samples:=[0,0,0]
var bend:=0.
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
const GRIP_PHASES:=[.356,.44,.501,.61,.774]

func watch(move: FieldMotion,runner: Node) -> void:
	if tracked:return
	tracked=true
	move.modification_processed.connect(_measure.bind(move,runner))

func _measure(move: FieldMotion,runner: Node) -> void:
	var sk:=move.get_skeleton()
	var u:=move.phase
	samples[0 if u<.30 else (1 if u<.60 else 2)]+=1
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
		var degrees:=rad_to_deg((wrist-fore).angle_to(knuckle-wrist))
		if degrees>bend:
			bend=degrees
			worst_at=u
		if move is HarvestMotion:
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
	return (samples.min()>0 and bend<29. and rotation<50. and face_clearance>.132 and handle_flex>35.
		and ankle_angle<48. and sideways<sin(deg_to_rad(23.)) and slide<.005
		and sole_gap>-.004 and spade_clearance>.119)

func report() -> Dictionary:
	return {"phases":samples,"bend":snappedf(bend,.1),"wrist_rotation":snappedf(rotation,.1),
		"at":snappedf(worst_at,.01),"rind":radii,
		"head_distance":face_clearance if is_finite(face_clearance) else null,
		"handle_flex":handle_flex if is_finite(handle_flex) else null,
		"ankle":snappedf(ankle_angle,.1),"lateral":snappedf(rad_to_deg(asin(sideways)),.1),"slide":slide,
		"sole_gap":sole_gap if is_finite(sole_gap) else null,
		"spade_clearance":spade_clearance if is_finite(spade_clearance) else null}
