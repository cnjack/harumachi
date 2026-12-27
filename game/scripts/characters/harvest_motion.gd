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
	var rest:=Vector3(-.226 if side=="R" else .226,.952,.222)
	var through:=rest.lerp(where,reach)
	through.z+=sin(reach*PI)*.094
	return grip(side,through,axis,direction,blend,lerpf(.18,curl,squeeze))

func _cut(blend: float,reach: float,lift: float) -> void:
	# Blade edge is measured on the inside arc. Sweep the cutting edge
	# across the stem, below the supporting hand, then clear the bundle.
	var swing:=smoothstep(release_at-.162,release_at+.05,phase)
	var back:=smoothstep(release_at+.05,.766,phase)
	var aim:=FRONT.rotated(Vector3.UP,.58-.23*swing).rotated(Vector3.RIGHT,.44)
	var edge:=Vector3(.0,.663,-.154)
	var handle:=Vector3(.0,-.514,-.039)
	var normal:=Vector3.UP.slide(aim).normalized()
	var blade_basis:=Basis(normal,aim,normal.cross(aim)).scaled(Vector3.ONE*.236)
	var line:=socket+Vector3(0,.052 if kind=="wheat" else .071,0)
	var point:=line+Vector3(-.198+.231*swing,0,.132-.153*swing)
	point=point.lerp(Vector3(-.298,.926,.583),back)
	var hand:=_hand("R",point-blade_basis*(edge-handle),aim,Vector3.DOWN,.93,reach,blend)
	_fit_blade(hand,blade_basis,handle,edge)
	blade_gap=minf(blade_gap,line.distance_to(get_skeleton().to_local(outlet)))
	if lift>.5:blade.transparency=smoothstep(.748,.865,phase)

func _loosen(blend: float,reach: float) -> void:
	var dig:=smoothstep(.292,.414,phase)
	var back:=smoothstep(.424,.726,phase)
	var axis:=Basis(Vector3.RIGHT,-.53-.34*back)
	var basis:=axis.scaled(Vector3.ONE*.215)
	var point:=socket+Vector3(-.137,.148-.189*dig,-.02)
	point=point.lerp(Vector3(-.214,.504,.53),back)
	var hand:=_hand("R",point-basis*(FieldProps.SPADE_EDGE-FieldProps.SPADE_GRIP),axis.y.rotated(RIGHT,-.66),axis.z.rotated(RIGHT,-.66),.95,reach,blend)
	_fit_blade(hand,basis,FieldProps.SPADE_GRIP,FieldProps.SPADE_EDGE)
	blade_gap=minf(blade_gap,absf(outlet.y-get_skeleton().to_global(socket).y))

func _fit_blade(hand: Vector3,basis: Basis,handle: Vector3,edge: Vector3) -> void:
	var sk:=get_skeleton()
	FieldProps.mount(blade,sk.to_global(hand),sk.global_basis*basis,handle)
	blade.visible=phase>.063 and phase<.894
	outlet=blade.to_global(edge)

func _turn(pre: float,lift: float) -> Basis:
	var rock:=sin(pre*TAU)
	match kind:
		"corn":return Basis(Vector3.RIGHT,-1.485*pre+.929*lift)*Basis(FRONT,.18*pre)
		"radish":return Basis(FRONT,.131*rock-.37*lift)*Basis(Vector3.RIGHT,-.22*lift)
		"carrot":return Basis(Vector3.RIGHT,.127*rock-.42*lift)*Basis(FRONT,-.24*lift)
		"onion":return Basis(Vector3.UP,1.05*pre)*Basis(FRONT,-.41*lift)
		"potato":return Basis(Vector3.RIGHT,.58*lift)
		"tomato":return Basis(Vector3.UP,-.824*pre)*Basis(Vector3.RIGHT,-.57*pre+.77*lift)
		"cucumber":return Basis(Vector3.RIGHT,.829*pre-.975*lift)*Basis(FRONT,.31*pre)
		"eggplant":return Basis(FRONT,-.674*pre)*Basis(Vector3.UP,.61*pre)
		"edamame":return Basis(Vector3.RIGHT,-.56*pre)*Basis(FRONT,.36*lift)
		"strawberry":return Basis(Vector3.RIGHT,.302*pre)*Basis(Vector3.UP,.516*pre)
		"pumpkin":return Basis(Vector3.UP,.382*pre-.202*lift)
		"watermelon":return Basis(RIGHT,.204*pre-.331*lift)
		"sunflower":return Basis(FRONT,-.482*lift)*Basis(Vector3.RIGHT,-.392*lift)
	return Basis(FRONT,-.59*lift)

func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(tool) or not is_inside_tree():return
	updates+=1
	var sk:=get_skeleton()
	var blend:=smoothstep(.0,.134,phase)*(1.-smoothstep(.884,1.,phase))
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
	if kind=="corn":
		depth=.072+.206*pre
		lean=.206+.116*pre
	elif kind=="potato":
		depth=.542
		lean=1.243
	var back:=.052 if low>.65 else .113
	if kind=="potato":back=.071
	if kind in CropPlant.CUT:back=.128
	if braced:back=.068
	if kind in ["radish","carrot","onion","pumpkin","watermelon"]:depth+=.034
	if kind=="corn":
		back=.069
		depth+=.046
	elif kind in CropPlant.STEMS:
		lean-=.372
		depth+=.054
	elif braced or kind in CropPlant.CUT:
		lean-=.271
		depth+=.033
	_lower((depth+.019)*contact,lean*contact,back*contact)
	rotate_joint("head",Vector3.RIGHT,-.21*contact)
	head_point=pose_of("head").origin
	shoulder_height=pose_of("upper.R").origin.y
	var turn:=_turn(pre,lift)
	var rotated:=turn*initial.basis
	var where:=socket+rotated*(load_point-joint_pin)
	var side:="L" if left_load else "R"
	var carry:=Vector3(.151 if left_load else -.139,1.02,.393)
	var radius:=.0
	var curl:=.935
	var pitch:=1.011*low*(1.-lift)+.255
	var axis:=Vector3.UP.rotated(Vector3.RIGHT,pitch)
	var along:=FRONT.rotated(Vector3.RIGHT,pitch)
	if kind in ["radish","carrot","onion"]:
		carry.y=1.121
	elif kind=="strawberry":
		# The little stem runs between thumb and forefinger, above the calyx.
		axis=Vector3.UP.rotated(Vector3.RIGHT,.124+.2*lift)
		along=FRONT.rotated(Vector3.RIGHT,.124+.2*lift)
		curl=.87
	elif kind in ["tomato","potato","eggplant"]:
		radius={"tomato":.047,"potato":.057,"eggplant":.018}[kind]
		curl=.47
	elif kind=="corn":
		axis=Vector3.UP.rotated(Vector3.RIGHT,-.25-.774*pre+.76*lift)
		along=Vector3.RIGHT.cross(axis).rotated(Vector3.UP,.65*pre)
		radius=.027
		curl=.56
	elif kind=="cucumber":
		axis=Vector3.UP.rotated(Vector3.RIGHT,-.312+.81*pre-.90*lift)
		along=Vector3.RIGHT.cross(axis)
		curl=.722
	elif braced:
		carry=Vector3(0,.903,.364)
		radius=.175 if kind=="pumpkin" else .208
		curl=.27
	elif kind=="wheat":
		radius=.045
		curl=.56
	# Root crops first travel vertically out of the furrow. Hanging crops
	# move away from the stalk before they cross the chest.
	var draw:=smoothstep(.22,.99,lift) if low>.8 else lift
	where.y=lerpf(where.y,carry.y,lift)
	where.x=lerpf(where.x,carry.x,draw)
	where.z=lerpf(where.z,carry.z,draw)-.068*sin(lift*PI)*(1.-low)
	if kind in ["corn","cucumber","edamame"]:where.y-=.081*sin(lift*PI)
	var offset:=Vector3(radius if left_load else -radius,-.012 if radius>0. else 0.,0)
	if kind=="strawberry":offset=Vector3(-.003,.019,-.004)
	var palm:=_hand(side,where+offset,axis,along,curl,reach,blend)
	carried=phase>=release_at
	var centre:=where
	if carried and not braced:centre=palm-offset
	if braced:
		var other:=_hand("L",where-offset,axis,along,curl,reach,blend)
		support_error=other.distance_to(where-offset)
		if carried:centre=(palm+other)*.5
	elif kind in CropPlant.CUT:
		_cut(blend,reach,lift)
	elif kind=="potato":
		_loosen(blend,reach)
	else:
		var brace:=socket+Vector3(.012,.104,0.)
		var after:=Vector3(.224,.943,.211)
		if kind in ["radish","carrot","onion"]:
			brace=centre+Vector3(.041,.073,.008)
			after=centre+Vector3(.076,-.145,0)
		elif kind=="corn":brace+=Vector3(.007,.236,-.013)
		elif kind=="edamame":brace.y+=.036
		var assist:=_hand("L",brace.lerp(after,rise),Vector3.UP.rotated(Vector3.RIGHT,pitch),FRONT.rotated(Vector3.RIGHT,pitch),.597,reach,blend)
		support_error=assist.distance_to(brace) if not carried else 0.
	var basis:=sk.global_basis*rotated
	var centre_world:=sk.to_global(centre)
	if phase>=.354:FieldProps.mount(tool,centre_world,basis,load_point)
	hand_error=tool.to_global(load_point).distance_to(sk.to_global(palm-offset))
	if not carried:pin_error=tool.to_global(joint_pin).distance_to(sk.to_global(socket))
	travel=target.distance_to(centre)
	tool.transparency=smoothstep(.845,.925,phase)
	if not blade:outlet=tool.to_global(load_point)
