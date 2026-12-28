class_name FieldHands
extends SkeletonModifier3D
## Contacts shared by fishing and fieldwork. All targets use the worker's
## skeleton frame (+Z forward). Preserve limb lengths, including under load.
const FRONT:=Vector3.BACK
const RIGHT:=Vector3.LEFT
var palm_world: Dictionary={}
var _ids: Dictionary={}
var _rest: Dictionary={}
var _hand_lengths: Dictionary={}
var _palm_axis: Dictionary={}
var _digits: Dictionary={}

enum Hold { HANDLE, CUP, PINCH, WRAP }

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
		var base:=_frame(along,across.slide(along.normalized()))
		_rest[side]=base.inverse()*wrist.basis
		_hand_lengths[side]=along.length()
		# Middle1 is not centred on this hand. Keep the existing frame for
		# prop sockets, but measure the natural line of an open palm separately.
		var centre:=Vector3.ZERO
		for finger in 4:
			centre+=sk.get_bone_global_rest(finger_list[finger][0]).origin
		_palm_axis[side]=base.transposed()*(centre*.25-wrist.origin).normalized()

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

func _elbow(side: String) -> Vector3:
	return Vector3(-.62 if side=="R" else .62,-1.,-.68)

func _bend_pole(side: String,line: Vector3) -> Vector3:
	return _elbow(side).slide(line).normalized()

func _free_palm() -> float:
	return 0.

# The elbow-to-grasp span includes the palm. Solving to the wrist and then
# setting its world rotation independently can fold the hand onto the arm.
func _reach(side: String,point: Vector3,wanted: Basis,offset: Vector3,weight: float,bar:=Vector3.ZERO,from_edge:=false) -> Basis:
	var sk:=get_skeleton()
	var arm:=joint("upper."+side)
	var fore:=joint("fore."+side)
	var hand:=joint("hand."+side)
	var origin:=sk.get_bone_global_pose(arm).origin
	var elbow:=sk.get_bone_global_pose(fore).origin
	var upper:=origin.distance_to(elbow)
	var lower:=elbow.distance_to(sk.get_bone_global_pose(hand).origin)
	var line:=(point-origin).normalized()
	if line.is_zero_approx():line=FRONT
	var pole:=_bend_pole(side,line)
	if pole.is_zero_approx():pole=FRONT.slide(line).normalized()
	# Work in palm coordinates. The first pass estimates the wrist flex
	# needed to meet the stem. The second keeps the revised span exact.
	var shaft:=Vector3.RIGHT
	var grasping:=not bar.is_zero_approx()
	var reach:=shaft*lower+offset
	var direction:=line
	for step in 2:
		var span:=reach.length()
		var dist:=clampf(point.distance_to(origin),absf(upper-span)+.001,upper+span-.0004)
		var along:=(upper*upper-span*span+dist*dist)/(2.*dist)
		var radial:=sqrt(maxf(upper*upper-along*along,0.))
		elbow=origin+line*along+pole*radial
		direction=(origin+line*dist-elbow).normalized()
		if step==0:
			if grasping:
				# Let the forearm take a small amount of the bar's slope.
				var slope:=asin(clampf(((wanted*bar).dot(direction)*span-offset.dot(bar))/lower,-1.,1.))
				var tilt:=clampf(slope-asin(bar.x),-.228,.228)
				shaft=Vector3(cos(tilt),sin(tilt),0)
			else:
				var hint:=wanted.transposed()*direction*span-offset
				var flex:=Vector3(0,hint.y,hint.z).limit_length(lower*.24)
				shaft=(Vector3.RIGHT*lower+flex).normalized()
			# Before making contact, let the open hand travel with the forearm.
			# Include that rotation in the span, so the palm still meets the target.
			if not grasping:
				shaft=shaft.slerp(_palm_axis[side],_free_palm())
			reach=shaft*lower+offset
	var frame:=Basis(Quaternion((wanted*reach).normalized(),direction))*wanted
	if grasping and not from_edge:
		var ref:=(wanted*bar).slide(direction)
		if ref.length_squared()>.001:
			frame=_frame(direction,ref)*_frame(reach,bar.slide(reach.normalized())).transposed()
	var aim: Basis=frame*_rest[side]
	# Keep the wrist near its bind rotation.
	var bind:=sk.get_bone_rest(hand)
	var roll:=aim*bind.basis.inverse()
	roll=Basis(Quaternion((roll*bind.origin).normalized(),frame*shaft))*roll
	# Blend local rotations so the entry and release cannot deflect the
	# wrist while the elbow is still travelling to its working position.
	var old_arm:=sk.get_bone_pose_rotation(arm)
	var old_fore:=sk.get_bone_pose_rotation(fore)
	var old_hand:=sk.get_bone_pose_rotation(hand)
	_aim(arm,fore,elbow-origin)
	# Share axial rotation between shoulder and forearm. Putting the entire
	# turn at the elbow collapses the sleeve when the palm turns inwards.
	var upper_pose:=sk.get_bone_global_pose(arm)
	var twist:=(roll*sk.get_bone_rest(fore).basis.inverse()*upper_pose.basis.inverse()).get_rotation_quaternion()
	var axial:=Vector3(twist.x,twist.y,twist.z).dot(frame*shaft)
	var angle:=wrapf(2.*atan2(axial,twist.w),-PI,PI)
	var share:=clampf(angle*.55,-1.21,1.21)
	upper_pose.basis=upper_pose.basis.rotated((elbow-origin).normalized(),share)
	sk.set_bone_global_pose(arm,upper_pose)
	var upper_basis:=upper_pose.basis
	sk.set_bone_pose_rotation(fore,old_fore.slerp((upper_basis.inverse()*roll).get_rotation_quaternion(),weight))
	sk.set_bone_pose_rotation(hand,old_hand.slerp((roll.inverse()*aim).get_rotation_quaternion(),weight))
	sk.set_bone_pose_rotation(arm,old_arm.slerp(sk.get_bone_pose_rotation(arm),weight))
	return sk.get_bone_global_pose(hand).basis*(_rest[side] as Basis).inverse()

func _finger_flex(_side: String,_finger: int,curl: float) -> float:
	return curl

func grip(side: String,point: Vector3,axis: Vector3,along: Vector3,weight:=1.,curl:=1.,depth:=.034,hold:=Hold.HANDLE) -> Vector3:
	if not _rest.has(side):return point
	var sk:=get_skeleton()
	var sign_x: float=-1. if side=="R" else 1.
	var offset:=Vector3(float(_hand_lengths[side])*.93,-.012,sign_x*depth)
	if hold==Hold.PINCH:offset=Vector3(.143,.026,sign_x*.062)
	var frame:=_reach(side,point,_frame(along,axis),offset,weight)
	var fingers: Array=_digits[side]
	var inside:=frame.z*sign_x
	# Roll each finger around the handle separately. Thumb opposes the index
	# instead of following it through the same side of the grip.
	for n in 4:
		var chain: PackedInt32Array=fingers[n]
		var fold:=_finger_flex(side,n,curl)
		if hold==Hold.PINCH and n>0:fold*=1.38
		for segment in 2:
			var angle: float=(.97+segment*1.01+.052*n)*fold
			var direction:=frame.x*cos(angle)+inside*sin(angle)
			_aim(chain[segment],chain[segment+1],direction,weight)
		_rotate_tip(chain[2],frame.y,-sign_x*.77*fold*weight)
	var thumb: PackedInt32Array=fingers[4]
	if hold==Hold.PINCH:
		_aim(thumb[0],thumb[1],frame.x*.78+inside*.71+frame.y*.07,weight)
		_aim(thumb[1],thumb[2],frame.x*.91+inside*.23+frame.y*.05,weight)
	elif hold==Hold.WRAP:
		_aim(thumb[0],thumb[1],frame.x*.493+frame.y*.82+inside*.004,weight)
		_aim(thumb[1],thumb[2],frame.x*.91+frame.y*.12+inside*.112,weight)
	elif hold==Hold.CUP:
		# The thumb rests along the far side of the fruit. Keep the web
		# open for a full palm instead of closing it like a tool handle.
		_aim(thumb[0],thumb[1],frame.x*.53+frame.y*.81-inside*.07,weight)
		_aim(thumb[1],thumb[2],frame.x*.92+frame.y*.13+inside*(curl*.52-.078),weight)
	else:
		_aim(thumb[0],thumb[1],frame.x*.60+inside*.82-frame.y*.18,curl*weight)
		_aim(thumb[1],thumb[2],frame.x*.82+inside*.18-frame.y*.65,curl*weight)
	var centre:=pose_of("hand."+side).origin+frame*offset
	palm_world[side]=sk.to_global(centre)
	return centre

# Y follows the handle from the little finger to the thumb. Resolve the
# blade and the fist in the same frame so the grip stays rigid on the cut.
func grasp(side: String,point: Vector3,axis: Vector3,along: Vector3,weight: float,
		radius: float,skew: float,edge:=Vector3.ZERO) -> Transform3D:
	var inward: float=-1. if side=="R" else 1.
	var mount:=Basis(FRONT,-skew)
	var offset:=Vector3(.095,-.015,inward*(.016+radius))
	var wanted:=_frame(along,axis)*mount.transposed()
	var frame:=_reach(side,point,wanted,offset+mount*edge,weight,mount.y,not edge.is_zero_approx())
	var fingers: Array=_digits[side]
	var inside:=frame.z*inward
	var small:=clampf((.020-radius)*100.,-.2,1.)
	for n in 4:
		var chain: PackedInt32Array=fingers[n]
		var base: float=Vector4(.594,.768,.816,.487)[n]+small*.23
		if n==0:base-=maxf(0.,skew-.26)*.97
		if n==3:base-=maxf(0.,.17-skew)*.69+.039
		for j in 2:
			var angle:=base+j*(1.035+.18*small)
			_aim(chain[j],chain[j+1],frame.x*cos(angle)+inside*sin(angle),weight)
		_rotate_tip(chain[2],frame.y,-inward*(.83+.077*small)*weight)
	var thumb: PackedInt32Array=fingers[4]
	_aim(thumb[0],thumb[1],frame.x*.42+inside*.87+frame.y*.48,weight)
	_aim(thumb[1],thumb[2],frame.x*.94+inside*(.572-.52*small-.56*skew)-frame.y*.17,weight)
	var centre:=pose_of("hand."+side).origin+frame*offset
	palm_world[side]=get_skeleton().to_global(centre)
	return Transform3D(frame*mount,centre)

func _rotate_tip(id: int,axis: Vector3,angle: float) -> void:
	var sk:=get_skeleton()
	var tip:=sk.get_bone_global_pose(id)
	tip.basis=tip.basis.rotated(axis,angle)
	sk.set_bone_global_pose(id,tip)
