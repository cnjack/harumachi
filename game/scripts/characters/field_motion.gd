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
		hips.origin.y-=maxf(0.,.043*settling-depth)
	sk.set_bone_global_pose(joint("hips"),hips)
	rotate_joint("Spine",Vector3.RIGHT,lean*.62)
	rotate_joint("Spine1",Vector3.RIGHT,lean*.38)
	rotate_joint("head",Vector3.RIGHT,contact*.32-lean*.50)
	for i in 2:
		var side: String=".R" if i==0 else ".L"
		var out: float=-1. if i==0 else 1.
		var shoe: Transform3D=feet[i]
		var axis:=Vector3(.24*out,0,1)
		if task in ["sow","till","pick","fert"]:
			# Step out as the body settles, then keep the soles fixed through
			# the pull. The feet come together in reverse order on the rise.
			var t:=.098*i
			var step:=smoothstep(.008+t,.104+t,phase)*(1.-smoothstep(.801-t,.897-t,phase))
			var across:=lerpf(.078,.161,spread)
			var forward:=lerpf(.076,.117,spread)+out*.006
			shoe.origin+=Vector3(out*across*step,.033*sin(step*PI),forward*step)
			shoe.basis=shoe.basis.rotated(Vector3.UP,out*.099*step)
			# Project a preferred shin direction on the knee circle. The knee
			# now tracks over the shoe rather than falling outside its edge.
			var set_down:=smoothstep(.022,.152,depth)
			axis=axis.lerp(Vector3(out*.146,1.,.38),set_down)
		limb("thigh"+side,"shin"+side,"foot"+side,shoe.origin,axis)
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

func _fit(at: Vector3,basis: Basis,anchor: Vector3,tip: Vector3) -> void:
	var sk:=get_skeleton()
	var oriented:=sk.global_basis*basis
	FieldProps.mount(tool,sk.to_global(at),oriented,anchor)
	outlet=tool.to_global(tip)
	hand_error=tool.to_global(anchor).distance_to(palm_world.R)

func _elbow(side: String) -> Vector3:
	var base:=super._elbow(side)
	# Keep the trowel arm ahead of the bent thigh as the blade descends.
	if side=="R" and task=="pick" and tool.get_meta("model_id","")=="HW_trowel":
		return base.lerp(Vector3(.48,-.86,.4),contact*.62)
	return base

func _dig(blend: float) -> void:
	# Set, cut, then lever the blade backwards before withdrawing.
	var cut:=smoothstep(.30,.47,phase)
	var lift:=smoothstep(.53,.705,phase)
	var plant:=cut*(1.-lift)
	var angle:=.87-.37*cut+.45*lift
	var handle:=Vector3.UP*cos(angle)-FRONT*sin(angle)
	var across:=FRONT*cos(angle)+Vector3.UP*sin(angle)
	var basis:=Basis(Vector3.RIGHT,handle,across).scaled(Vector3.ONE*.221)
	var strike:=surface-basis*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP)
	var point:=Vector3(-.215,.992,.278).lerp(strike+Vector3(0,.127,-.047),contact)
	point+=Vector3(.009,-.15,-.036*lift)*plant
	var hand:=grip("R",point,handle.rotated(RIGHT,-.69),across.rotated(RIGHT,-.69),blend)
	_fit(hand,basis,FieldProps.SPADE_GRIP,FieldProps.SPADE_EDGE)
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
	grip("L",Vector3(.21,.861,.18).lerp(knee+Vector3(.03,.098,.031),contact),RIGHT,FRONT+Vector3.DOWN,blend,.28)

func _pour(blend: float) -> void:
	var tilt:=smoothstep(.18,.405,phase)*(1.-smoothstep(.66,.87,phase))
	var sweep:=sin((phase-.5)*PI*4.)*tilt
	var basis:=Basis(Vector3.RIGHT,.78*tilt)*Basis(Vector3.UP,.41)
	basis=Basis(Vector3.UP,sweep*.15)*basis
	var point:=Vector3(-.164+.084*tilt,.981+.123*contact+.041*tilt,.218+.183*contact)
	var hand:=grip("R",point,basis.x,FRONT+Vector3.DOWN*.36,blend)
	_fit(hand,basis.scaled(Vector3.ONE*.169),FieldProps.CAN_GRIP,FieldProps.ROSE)
	# Support the solid bottom with the palm. A side grip puts the thumb
	# through the thin metal when the can rolls forward.
	var brace:=tool.to_global(Vector3(.312,-.956,-.336))
	grip("L",get_skeleton().to_local(brace),basis.z,-basis.x,blend,.16)

func _cast_grain(blend: float) -> void:
	var toss:=smoothstep(.23,.50,phase)*(1.-smoothstep(.62,.87,phase))
	var roll:=.33*sin(smoothstep(.17,.73,phase)*TAU)
	var angle: float=-.28+.75*toss+roll*.46
	var basis:=Basis(Vector3.RIGHT,angle)
	var palm:=Vector3(-.25+.168*toss,.945+contact*.133+.067*roll,.16+.281*toss)
	var cant:=1.01+.72*angle
	var hand:=grip("R",palm,basis.z.rotated(RIGHT,cant),-basis.y.rotated(RIGHT,cant),blend)
	_fit(hand,basis.scaled(Vector3.ONE*.169),FieldProps.SCOOP_GRIP,FieldProps.SCOOP_LIP)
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
	var hand:=grip("R",target,axis,FRONT+Vector3.UP*.17,blend)
	var point:=sk.to_global(hand)
	if phase>=.384:tool.global_position=point-tool.global_basis*FieldProps.BASKET_GRIP
	outlet=tool.global_position
	hand_error=tool.to_global(FieldProps.BASKET_GRIP).distance_to(point)
	var support:=Vector3(.205,.955,.178).lerp(hand+Vector3(.128,-.213,.012),lift)
	grip("L",support,Vector3.RIGHT,FRONT,blend,.38)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(tool) or not is_inside_tree():return
	updates+=1
	var blend:=smoothstep(.0,.16,phase)*(1.-smoothstep(.84,1.,phase))
	contact=smoothstep(.052,.353,phase)*(1.-smoothstep(.597,.953,phase))
	match task:
		"sow","till","pick","fert":
			# The unfenced furrows are lower than a raised planter. Sit back
			# into the crouch rather than extending the forearm past its reach.
			var low:=1.-smoothstep(.078,.257,surface.y)
			_lower(((.39 if stem!=Vector3.INF else .31)+.079*low)*contact,
				((1.013 if stem!=Vector3.INF else .813)+.083*low)*contact)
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
