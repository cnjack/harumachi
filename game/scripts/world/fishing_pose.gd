class_name FishingPose
extends FieldHands
## A single rigid pole carries the wheel. Both targets are evaluated after
## animation, in the same skeleton update as the cork and spool transforms.
var phase:=0.
var spool:=0.
var session: FishingSession
var player: Player
var hook:=Vector3.ZERO
var pole_transform:=Transform3D.IDENTITY
var wheel_transform:=Transform3D.IDENTITY
var updates:=0
var length_m:=0.
var held_fish:=Vector3.ZERO

func prepare(who: Player,water: Vector3) -> void:
	player=who
	hook=water
	bind_hands()

func _elbow(side: String) -> Vector3:
	if side=="L" and length_m>0.:return Vector3(1.16,-.62,.16)
	return Vector3(-1.,-.08,.4) if side=="R" else super._elbow(side)

func _process_modification_with_delta(_delta: float) -> void:
	var sk:=get_skeleton()
	if not sk or session==null or not is_instance_valid(player):return
	updates+=1
	palm_world.clear()
	if session.state==FishingSession.State.LANDED:
		if length_m>0.:_present()
		return
	if session.state in [FishingSession.State.MISSED,FishingSession.State.CLOSED]:return
	var cast:=session.state==FishingSession.State.CAST
	var fishing:=session.state==FishingSession.State.REEL
	var t:=clampf(session.timer/FishDerby.FLIGHT,0.,1.)
	var windup: float=sin(PI*smoothstep(0.,.51,t)) if cast else 0.
	var push: float=sin(PI*smoothstep(.25,1.,t)) if cast else 0.
	var drag:=smoothstep(0.,.23,session.timer) if fishing else 0.
	var lift: float=(.5+.5*sin(phase*5.1))*drag
	var hook_set: float=sin(PI*smoothstep(0.,.43,session.timer)) if fishing else 0.
	var bite: float=sin(session.timer*15.)*.072 if session.state==FishingSession.State.BITE else 0.
	var load:=drag*session.tension
	var pitch:=.45+.017*sin(phase*2.1)+windup*.99-push*.30+.37*hook_set+.27*lift-.20*load-bite
	var forward: Vector3=(sk.to_local(hook)*Vector3(1,0,1)).normalized()
	var right:=forward.cross(Vector3.UP)
	var yaw: float=session.splash.x*.4*(smoothstep(.12,.64,t) if cast else 1.)
	if fishing:yaw+=(.5-session.fish_position)*.31*drag
	var along:=forward.rotated(Vector3.UP,yaw)
	var axis:=along*cos(pitch)+Vector3.UP*sin(pitch)
	var under:=along*sin(pitch)-Vector3.UP*cos(pitch)
	rotate_joint("Spine",Vector3.RIGHT,.13+push*.24-windup*.19-load*.068)
	rotate_joint("chest",Vector3.UP,-.055*windup+.12*push+yaw*.33)
	rotate_joint("head",Vector3.RIGHT,.14+load*.12-push*.09)
	var high:=1.062+windup*.157+hook_set*.078+.061*lift-.026*load
	# Draw the pole in under load. Pushing it away at the bottom of the
	# stroke puts the reel knob beyond the supporting arm's reach.
	var reach:=.35+push*.074-windup*.088-drag*(.016+lift*.031)
	var target:=forward*reach+right*.079+Vector3.UP*high
	var hand:=grasp("R",target,axis,under,1.,.022,.355)
	var point:=hand.origin
	var turn:=Basis(Quaternion(axis,hand.basis.y))
	under=turn*under
	axis=hand.basis.y
	right=turn*along.cross(Vector3.UP)
	var pole:=Basis(-right,axis,under)*Basis.from_scale(Vector3(.72,1.,.72))
	pole_transform=sk.global_transform*Transform3D(pole,point-pole*FieldProps.CORK)
	# This is a direct-drive spool with an axial handle. Roll the wrist
	# around that axis. The real knob stays inside the left hand.
	var spin:=Basis(axis,under,-right).rotated(-right,spool)
	var wheel:=spin.scaled(Vector3.ONE*.085)
	var hub:=point+under*.084-axis*.032-right*.085
	wheel_transform=sk.global_transform*Transform3D(wheel,hub)
	var twist: float=.19+drag*.64*sin(phase*5.1)
	grasp("L",hub+wheel*FieldProps.KNOB-right*.028,right,forward.rotated(right,twist),1.,.013,.215)

func _present() -> void:
	var rise:=smoothstep(0.,.57,session.timer)
	var half:=clampf(length_m*.209,.046,.114)
	var center:=FRONT*lerpf(.415,.355,rise)+Vector3.UP*(.867+.254*rise+.006*sin(phase*5.))
	rotate_joint("Spine",Vector3.RIGHT,.36-.29*rise)
	rotate_joint("head",Vector3.RIGHT,.42)
	var a:=grip("R",center+RIGHT*half,RIGHT,FRONT,1.,.398)
	var b:=grip("L",center-RIGHT*half,-RIGHT,FRONT,1.,.398)
	held_fish=get_skeleton().to_global((a+b)*.5+Vector3.UP*clampf(length_m*.122,.015,.039))
