class_name HarvestMotion
extends FieldMotion
## Keep the original fruit in place through the reach. A twist or pull
## happens about its real attachment. Only after release does the load go
## with the palm. All trajectories are in the worker's +Z-forward frame.
const LABELS:={
	"radish":"握住叶柄拔萝卜","carrot":"松根提胡萝卜","onion":"旋起洋葱","potato":"松土捡土豆",
	"tomato":"托果拧下番茄","cucumber":"托起折下黄瓜","eggplant":"扶枝摘茄子","corn":"扶秆掰玉米",
	"strawberry":"捏柄摘草莓","edamame":"捋下毛豆荚","wheat":"拢穗割麦","sunflower":"割向日葵",
	"pumpkin":"转柄抱起南瓜","watermelon":"托底抱西瓜"
}
var kind: String
var initial: Transform3D
var load_point: Vector3
var joint_pin: Vector3
var socket: Vector3
var target: Vector3
var blade: MeshInstance3D
var release_at:=.504
var pin_error:=0.
var support_error:=0.
var left_load:=false
var braced:=false
var blade_gap:=INF
var travel:=0.
var carried:=false
var head_point:=Vector3.ZERO
var low:=0.
var squeeze:=0.

func setup(harvest: MeshInstance3D,implement: MeshInstance3D) -> void:
	var sk:=get_skeleton()
	kind=harvest.get_meta("crop")
	prepare("pick",harvest,harvest.global_position)
	blade=implement
	initial=sk.global_transform.affine_inverse()*harvest.global_transform
	load_point=harvest.get_meta("grip")
	joint_pin=harvest.get_meta("pin")
	socket=initial*joint_pin
	target=initial*load_point
	stem=target
	low=1.-smoothstep(.10,.94,target.y)
	left_load=kind in CropPlant.CUT or kind=="potato"
	braced=kind in CropPlant.MELONS
	match kind:
		"corn":release_at=.594
		"radish","wheat":release_at=.544
		"carrot","strawberry","edamame":release_at=.468
		"eggplant","pumpkin","sunflower":release_at=.552
	tool.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func _hand(side: String,where: Vector3,axis: Vector3,direction: Vector3,curl: float,reach: float,blend: float) -> Vector3:
	# Lead with the palm, leaving room to straighten the arm before
	# bringing the forearm inside the bent knee.
	var rest:=Vector3(-.269 if side=="R" else .269,.821-.13*contact,.223)
	var through:=rest.lerp(where,reach)
	through.z+=sin(reach*PI)*(.087+.106*low)
	if side=="L" and kind=="potato":through.x-=.085*sin(reach*PI)
	if braced:through.x*=1.-.32*sin(reach*PI)
	if side=="R" and kind=="edamame":through.x-=.047*reach*(1.-squeeze)
	if not left_load:through=through.lerp(rest,smoothstep(.849,.952,phase))
	var depth:=.034
	var holds_crop:=braced or side==("L" if left_load else "R")
	if holds_crop:
		match kind:
			"cucumber":depth=.057
			"radish","onion":depth=.045
			"tomato","eggplant","corn","watermelon","pumpkin","potato":depth=.043
			"carrot","edamame":depth=.038
	var hold:=Hold.HANDLE
	if holds_crop and kind!="wheat":
		hold=Hold.CUP
		if kind in ["edamame","strawberry"]:
			axis=axis.rotated(direction,-1.16)
			hold=Hold.PINCH
		elif kind in ["cucumber","eggplant"]:
			hold=Hold.WRAP
	return grip(side,through,axis,direction,blend,lerpf(.12,curl,squeeze),depth,hold)

func _blade_outside() -> bool:
	return left_load

# Turn the elbow in the plane perpendicular to the reach. Interpolating
# the two 3D hints before projection can flip the bend when the projected
# hint passes through zero. Start below the shoulder and ease back there.
func _bend_pole(side: String,line: Vector3) -> Vector3:
	var work:=super._bend_pole(side,line)
	var release:=smoothstep(.789,.928,phase) if left_load else smoothstep(.617,.765,phase)
	var t:=smoothstep(.080,.207,phase)*(1.-release)
	if t>=1.:return work
	var out:=1. if side=="L" else -1.
	var across:=(Vector3.RIGHT*out).slide(line).normalized()
	if across.is_zero_approx():return work
	var down:=-out*line.cross(across)
	var relaxed:=.94 if side=="R" and left_load else .36 # Allow room for the tool.
	var working:=atan2(work.dot(across),work.dot(down))
	# The supporting arm and the low pinching hand cross the ±PI seam
	# as the torso rises. Unwrap outwards before easing back to rest.
	# When carrying a melon the elbows lower together on the near arc.
	if not left_load and not braced and release>0. and working<0. and (
			side=="L" or kind in ["tomato","edamame","strawberry"]):
		working+=TAU
	var angle:=lerpf(relaxed,working,t)
	return down*cos(angle)+across*sin(angle)

func _elbow(side: String) -> Vector3:
	if kind in CropPlant.CUT:
		# Keep the forearm inside the bent knee until the stalks lift,
		# then let the elbow settle under the shoulder as the chest rises.
		if side=="L":
			var open:=smoothstep(release_at+.012,.696,phase)
			return Vector3(-.69,-.34,1.22).lerp(Vector3(.39,-1.,-.21),open)
		var lower:=smoothstep(release_at-.02,.69,phase)
		return Vector3(-1.3,.03,.46).lerp(Vector3(-1.1,-.89,-.35),lower)
	if left_load and side=="R":return Vector3(-1.3,.32,.53)
	if side=="L" and kind in ["edamame","tomato"]:return super._elbow(side)
	if low>.40 or kind=="tomato":
		var center:=1. if side=="R" else -1.
		if braced or left_load:return Vector3(center*.91,-.44,1.3)
		return Vector3(center*.33,-.48,1.25)
	return super._elbow(side)

func _finger_flex(side: String,finger: int,curl: float) -> float:
	# The long fruit rolls past the index. Keep the other fingertips
	# hooked underneath it while the index opens near the stem.
	if side=="R":
		match kind:
			"cucumber":
				var settle:=smoothstep(release_at,.79,phase)
				var profile:=Vector4(curl*1.25-.032,curl*.77+.187,.578+.037*sin(settle*PI),.457-.136*settle)
				return lerpf(curl,profile[finger],squeeze)
			"corn":return curl+Vector4(0,.012,.132,.169)[finger]*squeeze
			"eggplant":return curl+Vector4(.31,.165,.37,.232)[finger]*squeeze
	return curl

func _cut(blend: float,reach: float,lift: float) -> void:
	# Blade edge is measured on the inside arc. Sweep the cutting edge
	# across the stem, below the supporting hand, then clear the bundle.
	var swing:=smoothstep(release_at-.191,release_at+.005,phase)
	var back:=smoothstep(release_at-.027,.694,phase)
	var aim:=FRONT.rotated(Vector3.UP,.58-.23*swing).rotated(Vector3.RIGHT,.44)
	var edge:=Vector3(.0,.663,-.154)
	var handle:=Vector3(.0,-.633,-.039)
	var normal:=Vector3.UP.slide(aim).normalized()
	var blade_basis:=Basis(normal,aim,normal.cross(aim)).scaled(Vector3.ONE*.236)
	var line:=socket+Vector3(0,.081 if kind=="wheat" else .099,0)
	var point:=line+Vector3(-.142+.144*swing,0,.016-.024*swing)
	var hold:=point-blade_basis*(edge-handle)
	var settle:=smoothstep(.693,.87,phase)
	hold=hold.lerp(Vector3(-.552+.071*settle,shoulder_height-.324-.106*settle,.289-.076*settle),back)
	var local:=Basis(FRONT,Vector3.UP,Vector3.LEFT)*.236
	var start:=Vector3(-.237,.887,.188)
	var to_edge:=local*(edge-handle)
	var spot:=start.lerp(hold,reach)+blade_basis*(edge-handle)
	var hand:=grasp("R",spot,aim,-blade_basis.z,blend,.018,.385,to_edge)
	_fit_blade(hand.origin,hand.basis*local,handle,edge)
	blade_gap=minf(blade_gap,line.distance_to(get_skeleton().to_local(outlet)))
	if lift>.5:blade.transparency=smoothstep(.748,.865,phase)

func _loosen(blend: float,reach: float) -> void:
	var dig:=smoothstep(.292,.414,phase)
	var back:=smoothstep(.424,.68,phase)
	# Tip the trowel in toward the tuber while the handle clears the face.
	var axis:=Basis(FRONT,.63-.43*back)*Basis(Vector3.RIGHT,-.075-.527*back)
	var basis:=axis.scaled(Vector3.ONE*.215)
	var point:=socket+Vector3(-.113,.055-.078*dig,-.011)
	var hold:=point-basis*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP)
	hold=hold.lerp(Vector3(-.34,shoulder_height-.10,.32),back)
	var start:=Vector3(-.307,.92,.158)
	var spot:=start.lerp(hold,reach)+basis*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP)
	var hand:=_spade(spot,basis,blend)
	_fit_blade(hand.origin,hand.basis,FieldProps.SPADE_GRIP,FieldProps.SPADE_EDGE)
	blade_gap=minf(blade_gap,absf(outlet.y-get_skeleton().to_global(socket).y))

func _fit_blade(hand: Vector3,basis: Basis,handle: Vector3,edge: Vector3) -> void:
	var sk:=get_skeleton()
	FieldProps.mount(blade,sk.to_global(hand),sk.global_basis*basis,handle)
	blade.visible=phase>.063 and phase<.894
	outlet=blade.to_global(edge)

func _turn(pre: float,lift: float) -> Basis:
	var rock:=sin(pre*TAU)
	match kind:
		"corn":return Basis(Vector3.UP,-.164*pre+.10*lift)*Basis(Vector3.RIGHT,-1.461*pre+1.32*lift)*Basis(FRONT,.18*pre)
		"radish":return Basis(FRONT,.131*rock-.37*lift)*Basis(Vector3.RIGHT,-.22*lift)
		"carrot":return Basis(Vector3.RIGHT,.127*rock-.42*lift)*Basis(FRONT,-.24*lift)
		"onion":return Basis(Vector3.UP,1.05*pre)*Basis(FRONT,-.41*lift)
		"potato":return Basis(Vector3.RIGHT,.58*lift)
		"tomato":return Basis(Vector3.UP,-.824*pre)*Basis(Vector3.RIGHT,-.57*pre+.77*lift)
		"cucumber":return Basis(Vector3.UP,-.224*pre+.174*lift)*Basis(Vector3.RIGHT,.358*pre-.621*lift)
		"eggplant":return Basis(FRONT,.286*pre)*Basis(Vector3.UP,.18*pre-.338*lift)
		"edamame":return Basis(Vector3.RIGHT,-.56*pre)*Basis(FRONT,.36*lift)
		"strawberry":return Basis(Vector3.RIGHT,.302*pre)*Basis(Vector3.UP,.516*pre)
		"pumpkin":return Basis(Vector3.UP,.382*pre-.202*lift)
		"watermelon":return Basis(RIGHT,.204*pre-.331*lift)
		"sunflower":return Basis(FRONT,-.185*lift)*Basis(Vector3.RIGHT,.23*lift)
	return Basis(FRONT,-.44*lift)*Basis(Vector3.RIGHT,.387*lift)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(tool) or not is_inside_tree():return
	updates+=1
	var sk:=get_skeleton()
	var blend:=smoothstep(.0,.134,phase)*(1.-smoothstep(.884,1.,phase))
	if left_load:blend=smoothstep(.0,.066,phase)*(1.-smoothstep(.901,1.,phase))
	var reach:=smoothstep(.052,.321,phase)
	squeeze=smoothstep(.248,.353,phase)
	var pre:=smoothstep(.354,release_at,phase)
	var lift:=smoothstep(release_at,.841,phase)
	var rise:=smoothstep(release_at+.014,.878,phase)
	if braced:rise=smoothstep(release_at,.839,phase)
	contact=smoothstep(.024,.302,phase)*(1.-rise)
	var bend:=clampf(1.05-target.y,.0,1.)
	var depth:=.051+minf(.436,bend*.514)
	var lean:=.26+minf(.982,bend*1.31)
	var roots:=kind in ["radish","carrot","onion"]
	var back:=.151 if low>.65 else .113
	if kind=="corn":
		depth=.118+.206*pre
		lean=.206+.081*pre
		back=.111+.045*pre
	elif kind=="potato":
		depth=.572
		lean=1.065
		back=.135
	elif roots:
		back=.173
		lean-=.275
		depth+=.078
	elif kind in CropPlant.STEMS:
		lean-=.372
		depth+=.054
		# Keep the face behind the supporting hand, even when the branch
		# is low enough to require a deeper squat.
		if kind=="edamame":
			back=.17
			lean-=.085
			depth+=.025
		elif kind=="eggplant":back=.171
	elif braced:
		back=.142
		lean-=.476
		depth+=.103
	elif kind in CropPlant.CUT:
		back=.167
		lean-=.373
		depth+=.094
	# Draw the shoulders back before lifting the leaves or ear past the face.
	var clear:=sin(lift*PI) if roots or kind in CropPlant.CUT else 0.
	_lower((depth+.019)*contact,lean*contact-.165*clear,back*contact+.056*clear,low)
	if kind in CropPlant.CUT:rotate_joint("Spine",Vector3.UP,-.066*contact)
	rotate_joint("head",Vector3.RIGHT,-.21*contact)
	head_point=pose_of("head").origin
	shoulder_height=pose_of("upper.R").origin.y
	var turn:=_turn(pre,lift)
	var rotated:=turn*initial.basis
	var where:=socket+rotated*(load_point-joint_pin)
	var side:="L" if left_load else "R"
	var carry:=Vector3(.151 if left_load else -.139,1.02,.393)
	if kind in CropPlant.CUT:carry=Vector3(.213,1.072,.456)
	# Each offset is from the measured mesh anchor to the point gripped
	# by this hand. Keep both ends of the palm clear as the crop turns.
	var offset:=Vector3.ZERO
	var curl:=.935
	var pitch:=1.011*low*(1.-lift)+.255
	var tilt:=pitch
	if roots:
		carry.y=1.057
		curl=.56
		match kind:
			"radish":offset=Vector3(-.029,.037,-.005)
			"carrot":offset=Vector3(-.016,.037,-.005)
			"onion":offset=Vector3(-.024-.007*lift,.052,-.005)
	elif kind=="strawberry":
		# The little stem runs between thumb and forefinger, above the calyx.
		tilt=.124+.2*lift
		curl=.754
		offset.y=.004+.004*lift
	elif kind=="edamame":offset.y=.007
	elif kind in ["tomato","potato","eggplant"]:
		match kind:
			"tomato":offset=Vector3(-.053,-.012,0)
			"potato":offset=Vector3(.078,-.012,0)
			"eggplant":offset=Vector3(-.044+.014*pre+.01*lift,-.012,0)
		curl=.202
	elif kind=="corn":
		tilt=-.25-.664*pre+.70*lift
		offset=Vector3(-.056-.015*pre+.011*lift,-.012,0)
		curl=.193
	elif kind=="cucumber":
		tilt=.54+.32*pre-.58*lift
		curl=.338-.206*pre+.188*lift
		# Hold the middle of the cucumber, 46 mm below the stem-side
		# anchor. Roll across the rind while raising and snapping the stem.
		var roll:=.006*sin(lift*PI)+.004*sin(pre*PI)
		offset=Vector3(-.016+.006*pre-.005*lift+roll,-.012,0)-rotated.y.normalized()*.046
	elif braced:
		carry=Vector3(0,.903,.364)
		offset=Vector3(-.200-.005*lift if kind=="pumpkin" else -.223,-.012,0)
		curl=.146
	elif kind=="sunflower":
		curl=.467
		offset=Vector3(.043-.008*sin(lift*PI)-.006*lift*lift,0,-.013)
	elif kind=="wheat":
		offset=Vector3(.045,-.012,0)
		curl=.56
	var axis:=Vector3.UP.rotated(Vector3.RIGHT,tilt)
	var along:=FRONT.rotated(Vector3.RIGHT,tilt)
	# Root crops first travel vertically out of the furrow. Hanging crops
	# move away from the stalk before they cross the chest.
	var draw:=smoothstep(.22,.99,lift) if low>.8 else lift
	where.y=lerpf(where.y,carry.y,lift)
	where.x=lerpf(where.x,carry.x,draw)
	where.z=lerpf(where.z,carry.z,draw)-.068*sin(lift*PI)*(1.-low)
	if kind in ["corn","cucumber","edamame"]:where.y-=.081*sin(lift*PI)
	var palm:=_hand(side,where+offset,axis,along,curl,reach,blend)
	carried=phase>=release_at
	var centre:=where
	if carried and not braced:centre=palm-offset
	if braced:
		var far_offset:=-offset
		if kind=="watermelon":far_offset.x=.207
		else:far_offset.x=.193+.005*pre-.004*lift
		var other:=_hand("L",where+far_offset,axis,along,curl,reach,blend)
		support_error=other.distance_to(where+far_offset)
		if carried:centre=(palm-offset+other-far_offset)*.5
	elif kind in CropPlant.CUT:
		_cut(blend,reach,lift)
	elif kind=="potato":
		_loosen(blend,reach)
	else:
		var brace:=socket+Vector3(.012,.104,0.)
		var after:=Vector3(.224,.943,.211)
		if roots:
			brace=centre+Vector3(.034,.075,.008)
			after=centre+Vector3(.182,-.122,.012)
			brace.x+=.088*sin(rise*PI)
		elif kind=="corn":brace+=Vector3(.007,.19,-.001)
		elif kind=="edamame":brace.y+=.036
		var assist:=_hand("L",brace.lerp(after,rise),Vector3.UP.rotated(Vector3.RIGHT,pitch),FRONT.rotated(Vector3.RIGHT,pitch),.597-.31*rise,reach,blend)
		support_error=assist.distance_to(brace) if not carried else 0.
	var basis:=sk.global_basis*rotated
	var centre_world:=sk.to_global(centre)
	if phase>=.354:FieldProps.mount(tool,centre_world,basis,load_point)
	hand_error=tool.to_global(load_point).distance_to(sk.to_global(palm-offset))
	if not carried:pin_error=tool.to_global(joint_pin).distance_to(sk.to_global(socket))
	travel=target.distance_to(centre)
	tool.transparency=smoothstep(.845,.925,phase)
	if not blade:outlet=tool.to_global(load_point)
