class_name FieldHands
extends SkeletonModifier3D
## Contacts shared by fishing and fieldwork. All targets use the worker's
## skeleton frame (+Z forward). Preserve limb lengths, including under load.
const FRONT:=Vector3.BACK
const RIGHT:=Vector3.LEFT
var palm_world: Dictionary={}
var _ids: Dictionary={}
var _rest: Dictionary={}
var _handles: Dictionary={}
var _digits: Dictionary={}

func bind_hands() -> void:
	var sk:=get_skeleton()
	for side: String in ["R","L"]:
		var prefix:=("Right" if side=="R" else "Left")+"Hand"
		var finger_list: Array=[]
		for name: String in ["Index","Middle","Ring","Pinky","Thumb"]:
			var chain:=PackedInt32Array()
			for n in range(1,4):
				var idx:=LivingPose.bone(sk,prefix+name+str(n))
				if idx>=0:chain.append(idx)
			if chain.size()==3:finger_list.append(chain)
		if finger_list.size()!=5:continue
		var hand:=joint("hand."+side)
		if hand<0:continue
		_digits[side]=finger_list
		var wrist:=sk.get_bone_global_rest(hand)
		var along:=sk.get_bone_global_rest(finger_list[1][0]).origin-wrist.origin
		var across:=sk.get_bone_global_rest(finger_list[0][0]).origin-sk.get_bone_global_rest(finger_list[3][0]).origin
		var base:=_frame(along,across)
		_rest[side]=base.inverse()*wrist.basis
		# The cylinder sits behind the knuckles, towards the palm surface.
		var middle:=Vector3(along.length()*.83,0,-.033 if side=="R" else .033)
		_handles[side]=(_rest[side] as Basis).inverse()*middle

func joint(key: String) -> int:
	if not _ids.has(key):_ids[key]=LivingPose.bone(get_skeleton(),key)
	return _ids[key]

static func _frame(along: Vector3,across: Vector3) -> Basis:
	var a:=across.normalized()
	var normal:=along.cross(a).normalized()
	return Basis(a.cross(normal),a,normal)

func pose_of(key: String) -> Transform3D:
	return get_skeleton().get_bone_global_pose(joint(key))

func rotate_joint(key: String,axis: Vector3,angle: float) -> void:
	var part:=pose_of(key)
	part.basis=part.basis.rotated(axis,angle)
	get_skeleton().set_bone_global_pose(joint(key),part)

func _aim(start: int,end: int,direction: Vector3,weight:=1.) -> void:
	var sk:=get_skeleton()
	var origin:=sk.get_bone_global_pose(start)
	var old:=sk.get_bone_global_pose(end).origin-origin.origin
	if old.length_squared()<.000001 or direction.length_squared()<.000001:return
	var turn:=Quaternion(old.normalized(),direction.normalized())
	origin.basis=Basis(Quaternion.IDENTITY.slerp(turn,weight))*origin.basis
	sk.set_bone_global_pose(start,origin)

func limb(start: String,bend: String,end: String,target: Vector3,pole: Vector3) -> void:
	var a:=pose_of(start).origin
	var b:=pose_of(bend).origin
	var c:=pose_of(end).origin
	var upper:=b.distance_to(a)
	var lower:=c.distance_to(b)
	var direction:=(target-a).normalized()
	var reach:=clampf(target.distance_to(a),absf(upper-lower)+.001,upper+lower-.0004)
	var offset:=(upper*upper-lower*lower+reach*reach)/(2.*reach)
	var radius:=sqrt(maxf(upper*upper-offset*offset,0.))
	var toward:=pole.slide(direction).normalized()
	_aim(joint(start),joint(bend),direction*offset+toward*radius)
	_aim(joint(bend),joint(end),a+direction*reach-pose_of(bend).origin)

func grip(side: String,point: Vector3,axis: Vector3,along: Vector3,weight:=1.,curl:=1.) -> Vector3:
	if not _rest.has(side):return point
	var sk:=get_skeleton()
	var sign_x: float=-1. if side=="R" else 1.
	var frame:=_frame(along,axis)
	var aim: Basis=frame*_rest[side]
	var hand:="hand."+side
	var saved:=pose_of(hand)
	var wrist:=point-aim*(_handles[side] as Vector3)
	var outside:=Vector3(.77*sign_x,-1.,-.64)
	limb("upper."+side,"fore."+side,hand,saved.origin.lerp(wrist,weight),outside)
	var result:=pose_of(hand)
	result.basis=saved.basis.slerp(aim,weight)
	sk.set_bone_global_pose(joint(hand),result)
	var fingers: Array=_digits[side]
	var inside:=frame.z*sign_x
	# Roll each finger around the handle separately. Thumb opposes the index
	# instead of following it through the same side of the grip.
	for n in 4:
		var chain: PackedInt32Array=fingers[n]
		for segment in 2:
			var angle: float=(.97+segment*1.01+.052*n)*curl
			var direction:=frame.x*cos(angle)+inside*sin(angle)
			_aim(chain[segment],chain[segment+1],direction,weight)
		var tip:=sk.get_bone_global_pose(chain[2])
		tip.basis=tip.basis.rotated(frame.y,-sign_x*.77*curl*weight)
		sk.set_bone_global_pose(chain[2],tip)
	var thumb: PackedInt32Array=fingers[4]
	_aim(thumb[0],thumb[1],frame.x*.60+inside*.82-frame.y*.18,curl*weight)
	_aim(thumb[1],thumb[2],frame.x*.82+inside*.18-frame.y*.65,curl*weight)
	var centre: Vector3=result*_handles[side]
	palm_world[side]=sk.to_global(centre)
	return centre
