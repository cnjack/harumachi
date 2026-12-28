class_name FieldMotion
extends FieldHands
## Adapt the worker's scoop and sprinkle clips to a particular soil height,
## handle and fence. Feet already fitted to the ground must stay there.
const ShoeSupport=preload("res://scripts/characters/character_foot_support.gd")
var task: String
var tool: MeshInstance3D
var phase:=0.
var surface:=Vector3.ZERO
var outlet:=Vector3.ZERO
var stem:=Vector3.INF
var hand_error:=0.
var foot_error:=0.
var knee_front:=0.
var shoulder_height:=0.
var contact:=0.
var updates:=0

func prepare(action: String,prop: MeshInstance3D,goal: Vector3) -> void:
	task=action
	tool=prop
	surface=get_skeleton().to_local(goal)
	bind_hands()

func _free_palm() -> float:
	return 1.-smoothstep(.15,.318,phase)*(1.-smoothstep(.852,.946,phase))

func _lower(depth: float,lean: float,back:=0.,spread:=1.) -> void:
	var sk:=get_skeleton()
	var feet:=[pose_of("foot.R"),pose_of("foot.L")]
	# The walk-to-scoop blend still contains the last stride. The walking
	# modifier has already released both shoes. Sample its cached landmarks
	# before lowering the pelvis, while the feet are still in that blend.
	if phase<.16:
		var support:=sk.get_node_or_null("CharacterFootSupport") as ShoeSupport
		if support:
			for i in 2:
				var foot: Transform3D=feet[i]
				var floor_hit:=support.floor_below(sk.to_global(foot.origin))
				if floor_hit.is_empty():continue
				var rise:=support.rise_required(sk,"R" if i==0 else "L",floor_hit)
				# Keep the scoop clip's own 2 mm clearance at rest.
				foot.origin.y+=maxf(0.,rise-ShoeSupport.FLOOR_MARGIN+.002)/sk.global_basis.y.length()
				feet[i]=foot
	var hips:=pose_of("hips")
	hips.origin+=Vector3(0,-depth,(.306 if task in ["sow","till","pick","fert"] else -.25)*depth)
	if stem!=Vector3.INF:hips.origin.z+=.009*contact
	hips.origin.z-=back
	if task in ["sow","till","pick","fert"]:
		# Complete the last step before fully straightening the legs.
		var settling:=smoothstep(.03,.112,phase)*(1.-smoothstep(.802,.878,phase))
		hips.origin.y-=maxf(0.,.062*settling-depth)
	sk.set_bone_global_pose(joint("hips"),hips)
	rotate_joint("Spine",Vector3.RIGHT,lean*.62)
	rotate_joint("Spine1",Vector3.RIGHT,lean*.38)
	rotate_joint("head",Vector3.RIGHT,contact*.32-lean*.50)
	for i in 2:
		var side: String=".R" if i==0 else ".L"
		var out: float=-1. if i==0 else 1.
		# The incoming stride can still swing the fingertips through the
		# thigh before the scoop clip takes over. Open the forearm only
		# beside the hip and release it as the hand travels forward.
		if phase<.08:
			var beside:=absf(pose_of("hand"+side).origin.z-hips.origin.z)
			var clearance:=(1.-smoothstep(.05,.14,beside))*(1.-smoothstep(.0,.08,phase))
			rotate_joint("fore"+side,FRONT,out*.115*clearance)
		var shoe: Transform3D=feet[i]
		var width:=0.
		if task in ["sow","till","pick","fert"]:
			# Step out as the body settles, then keep the soles fixed through
			# the pull. The feet come together in reverse order on the rise.
			var t:=.098*i
			var step:=smoothstep(.008+t,.104+t,phase)*(1.-smoothstep(.801-t,.897-t,phase))
			var across:=lerpf(.012,.057,spread)
			var forward:=lerpf(.119,.22,spread)+out*.021
			shoe.origin+=Vector3(out*across*step,.033*sin(step*PI),forward*step)
			shoe.basis=shoe.basis.rotated(Vector3.UP,out*.052*step)
			width=lerpf(.217,.275,spread)
			if i==0 and _blade_outside():width=.153
		_plant_leg(side,shoe.origin,out,width,depth)
		var knee:=pose_of("shin"+side)
		if knee.origin.y<.354:knee_front=maxf(knee_front,knee.origin.z)
		var ankle:=pose_of("foot"+side)
		foot_error=maxf(foot_error,ankle.origin.distance_to(shoe.origin))
		# Rotate the lower leg with the shoe and leave only the bend at
		# the ankle. A separate foot rotation otherwise winds up the cuff.
		var neutral:=sk.get_bone_rest(joint("foot"+side))
		var aligned:=shoe.basis*neutral.basis.inverse()
		var rotation:=Quaternion((aligned*neutral.origin).normalized(),(ankle.origin-knee.origin).normalized())
		knee.basis=Basis(rotation)*aligned
		sk.set_bone_global_pose(joint("shin"+side),knee)
		ankle.basis=shoe.basis
		sk.set_bone_global_pose(joint("foot"+side),ankle)

# Feet determine a circle of possible knee positions. Limit the lateral
# distance from the centreline, keeping the working knee under the right
# shoulder when the blade passes outside the leg.
func _plant_leg(side: String,target: Vector3,out: float,width: float,depth: float) -> void:
	var hip:=pose_of("thigh"+side).origin
	var knee:=pose_of("shin"+side).origin
	var upper:=hip.distance_to(knee)
	var lower:=knee.distance_to(pose_of("foot"+side).origin)
	var line:=(target-hip).normalized()
	var span:=clampf(hip.distance_to(target),absf(upper-lower)+.001,upper+lower-.0004)
	var along:=(upper*upper-lower*lower+span*span)/(2.*span)
	var radius:=sqrt(maxf(0.,upper*upper-along*along))
	var pole:=Vector3(.24*out,0,1)
	if width>0.:
		var lateral:=Vector3(out,0,0).slide(line).normalized()
		var ahead:=out*line.cross(lateral)
		var centre:=(hip+line*along).x*out
		var fraction:=clampf((width-centre)/maxf(.001,radius*absf(lateral.x)),.11,.58)
		var aim:=lateral*fraction+ahead*sqrt(1.-fraction*fraction)
		pole=pole.lerp(aim,smoothstep(.022,.152,depth))
	var bend:=joint("shin"+side)
	_aim(joint("thigh"+side),bend,line*along+pole.slide(line).normalized()*radius)
	_aim(bend,joint("foot"+side),hip+line*span-pose_of("shin"+side).origin)

func _fit(at: Vector3,basis: Basis,anchor: Vector3,tip: Vector3) -> void:
	var sk:=get_skeleton()
	var oriented:=sk.global_basis*basis
	FieldProps.mount(tool,sk.to_global(at),oriented,anchor)
	outlet=tool.to_global(tip)
	hand_error=tool.to_global(anchor).distance_to(palm_world.R)

func _blade_outside() -> bool:
	return task in ["sow","till","fert","pick"]

func _elbow(side: String) -> Vector3:
	if side=="L" and task in ["water","drink","collect"]:
		return Vector3(1.38,-.62,-.21)
	if _blade_outside():
		if side=="R":return Vector3(-1.4,.23,.41)
		if stem!=Vector3.INF:return Vector3(1.12,-.62,.08).lerp(Vector3(-1.,-.27,1.26),smoothstep(.088,.256,phase))
		return Vector3(1.45,.17,.28)
	return super._elbow(side)

func _spade(point: Vector3,basis: Basis,blend: float) -> Transform3D:
	var local:=Basis(-FRONT,Vector3.UP,Vector3.RIGHT)*basis.get_scale().x
	var edge:=local*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP)
	var hand:=grasp("R",point,basis.y,basis.z,blend,.020,.061,edge)
	return Transform3D(hand.basis*local,hand.origin)

func _dig(blend: float) -> void:
	# Set, cut, then lever the blade backwards before withdrawing.
	var cut:=smoothstep(.30,.47,phase)
	var lift:=smoothstep(.53,.705,phase)
	var plant:=cut*(1.-lift)
	var angle:=.60-.31*cut+.42*lift
	var handle:=Vector3.UP*cos(angle)-FRONT*sin(angle)
	var across:=FRONT*cos(angle)+Vector3.UP*sin(angle)
	var basis:=(Basis(FRONT,.52)*Basis(Vector3.RIGHT,handle,across)).scaled(Vector3.ONE*.221)
	var strike:=surface-basis*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP)
	var point:=Vector3(-.215,.992,.278).lerp(strike+Vector3(0,.127,-.047),contact)
	point+=Vector3(-.027,-.143,-.036*lift)*plant
	var spade:=_spade(point+surface-strike,basis,blend)
	_fit(spade.origin,spade.basis,FieldProps.SPADE_GRIP,FieldProps.SPADE_EDGE)
	if stem!=Vector3.INF:
		# The blade loosens the root before the left fingers take its weight.
		var reach:=smoothstep(.084,.41,phase)
		var carry:=smoothstep(.565,.89,phase)
		var shoot:=stem.lerp(Vector3(.169,.936,.354),carry)
		var shoulder:=pose_of("upper.L").origin
		var palm:=Vector3(.245,shoulder.y-.292,shoulder.z+.212).lerp(shoot,reach)
		var roll:=Basis(Vector3.RIGHT,.968*(1.-carry))
		grip("L",palm,roll.y,roll.z,blend,.37+.55*reach)
		return
	var knee:=pose_of("shin.L").origin
	# Ease the open hand onto the knee. Lift the fingertips clear before
	# the supporting leg starts to straighten.
	var rest:=knee+Vector3(.002,.021,.040)
	rest.y+=.052*(1.-smoothstep(.68,1.,contact))
	grip("L",Vector3(.21,.861,.18).lerp(rest,contact),RIGHT,FRONT+Vector3.DOWN,blend,.28,.032,Hold.CUP)

func _pour(blend: float) -> void:
	var tilt:=smoothstep(.18,.405,phase)*(1.-smoothstep(.66,.87,phase))
	var sweep:=sin((phase-.5)*PI*4.)*tilt
	var basis:=Basis(Vector3.RIGHT,.78*tilt)*Basis(Vector3.UP,.41)
	basis=Basis(Vector3.UP,sweep*.15)*basis
	# Leave room for the supporting forearm underneath the can.
	var point:=Vector3(-.164+.084*tilt,.981+.123*contact+.041*tilt,.291+.183*contact)
	var hand:=grasp("R",point,basis.x,FRONT+Vector3.DOWN*.36,blend,.018,.25)
	basis=Basis(Quaternion(basis.x,hand.basis.y))*basis
	_fit(hand.origin,basis.scaled(Vector3.ONE*.169),FieldProps.CAN_GRIP,FieldProps.ROSE)
	# Slide an open hand under the base as the can tips. Follow the
	# sideways sweep, then withdraw before the can comes upright.
	var brace:=tool.to_global(Vector3(.312+.77*(1.-tilt),-.986+.012*sweep,-.336))
	var cradle:=get_skeleton().to_local(brace)
	var approach:=smoothstep(.108,.319,phase)*(1.-smoothstep(.73,.915,phase))
	var support:=Vector3(.288,.886,.245).lerp(cradle,approach)
	support.z+=.053*sin(PI*approach)
	grip("L",support,basis.z,-basis.x,blend,.16,.032,Hold.CUP)

func _cast_grain(blend: float) -> void:
	var toss:=smoothstep(.23,.50,phase)*(1.-smoothstep(.62,.87,phase))
	var roll:=.33*sin(smoothstep(.17,.73,phase)*TAU)
	var angle: float=-.28+.75*toss+roll*.46
	var basis:=Basis(Vector3.UP,.67)*Basis(Vector3.RIGHT,angle)
	var palm:=Vector3(-.285+.097*toss,.945+contact*.133+.067*roll,.181+.205*toss)
	var hand:=grasp("R",palm,basis.z,-basis.y,blend,.020,.29)
	basis=Basis(Quaternion(basis.z,hand.basis.y))*basis
	_fit(hand.origin,basis.scaled(Vector3.ONE*.169),FieldProps.SCOOP_GRIP,FieldProps.SCOOP_LIP)
	grip("L",Vector3(.22,.96+.11*contact,.196),Vector3.UP,FRONT,blend,.34)

func _receive(blend: float) -> void:
	var lift:=smoothstep(.412,.685,phase)
	var target:=surface.lerp(Vector3(-.06,1.058,.41),lift)
	target=Vector3(-.235,.91,.19).lerp(target,smoothstep(.06,.384,phase))
	# Orient the fingers along the real wicker handle, even on a diagonal
	# approach. The basket keeps its own heading when it leaves the rail.
	var sk:=get_skeleton()
	var axis:=(sk.global_basis.inverse()*tool.global_basis.x).normalized()
	if axis.x<0.:axis=-axis
	var hand:=grasp("R",target,axis,FRONT+Vector3.UP*.17,blend,.011,.25).origin
	var point:=sk.to_global(hand)
	if phase>=.384:tool.global_position=point-tool.global_basis*FieldProps.BASKET_GRIP
	outlet=tool.global_position
	hand_error=tool.to_global(FieldProps.BASKET_GRIP).distance_to(point)
	# Approach from outside the wicker. Slide the left palm onto the side
	# after the basket clears the rail, with the thumb above the fingers.
	var brace:=hand+Vector3(.167,-.206,-.028)
	var support:=Vector3(.225,.955,.178).lerp(brace,lift)
	support.x+=.045*sin(lift*PI)
	support=support.lerp(Vector3(.275,.864,.215),smoothstep(.835,.94,phase))
	grip("L",support,Vector3.UP,FRONT,blend,.18,.027,Hold.CUP)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(tool) or not is_inside_tree():return
	updates+=1
	var blend:=smoothstep(.0,.088,phase)*(1.-smoothstep(.91,1.,phase))
	contact=smoothstep(.052,.353,phase)*(1.-smoothstep(.597,.953,phase))
	match task:
		"sow","till","pick","fert":
			# The unfenced furrows are lower than a raised planter. Sit back
			# into the crouch rather than extending the forearm past its reach.
			var low:=1.-smoothstep(.078,.257,surface.y)
			_lower(((.435 if stem!=Vector3.INF else .414)+.079*low)*contact,
				((1.071 if stem!=Vector3.INF else 1.03)+.083*low)*contact,.115*contact)
			_dig(blend)
		"water","drink":
			_lower(.047*contact,.082*contact)
			_pour(blend)
		"collect":
			_lower(.092*contact,.149*contact)
			_receive(blend)
		"feed","bait":
			_lower(.04*contact,.226*contact)
			_cast_grain(blend)
	shoulder_height=pose_of("upper.R").origin.y
	tool.visible=(phase>.084 or task=="collect") and phase<.91
