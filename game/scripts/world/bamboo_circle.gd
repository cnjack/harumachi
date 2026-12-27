class_name BambooCircle
extends TrailArt
## Ayan and the village group practise on the tea terrace, separate from the temple.
const HELPERS:=["RV_mio","RV_haru","RV_ren","RV_tanaka"]
const SEATS:=[.449,.406,.502,.424]
const GRIPS:=[.659,.608,.759,.672]
const GAP:=.72
var leader: Node3D
var partner: Node3D
var rods: Array[Node3D]=[]
var clips: Dictionary={}
var active:=false
var seconds:=0.
var spacing:=.0


func _actor(key: String,pos: Vector3,yaw: float) -> Node3D:
	var actor:=prop(key,pos,yaw)
	CharAnim._filter_materials(actor)
	var player:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	clips[actor]=player
	return actor


func _play(actor: Node3D,clip: String,offset:=0.) -> void:
	var anim: AnimationPlayer=clips[actor]
	# The interactive clock seeks by musical phase. Manual seek never advances
	# a timed crossfade, so sample the chosen take directly.
	if anim.current_animation!=clip:anim.play(clip,0.)
	anim.seek(fposmod(offset,anim.get_animation(clip).length),true)


func build() -> void:
	for x in [-1.,1.]:
		box(Vector3(x*1.39,.039,0),Vector3(.127,.078,2.84),"925533")
		prop("RV_pennant",Vector3(x*2.65,0,2.56),178.+x*33.,1.02)
		prop("RV_pennant",Vector3(x*4.51,0,2.86),-x*33.,.94)
	var holder_index:=0
	for pair in [-1.,1.]:
		for side in [-1.,1.]:
			var pole:=Node3D.new()
			pole.name="Bamboo%d"%rods.size()
			add_child(pole)
			rods.append(pole)
			var culm:=cylinder(Vector3.ZERO,.042,4.02,paint("e3b555"),pole)
			culm.rotation.z=PI/2.
			for n in range(-5,6):
				var node:=cylinder(Vector3(.346*n,0,0),.046,.029,paint("8f7737"),pole)
				node.rotation.z=PI/2.
			for end in [-1.,1.]:
				var hand_y: float=GRIPS[holder_index+(1 if end>0 else 0)]-.12
				var h: float=1.88*end
				cylinder(Vector3(h,hand_y*.5,0),.021,hand_y,paint("795131"),pole)
				var grip:=cylinder(Vector3(h,hand_y,0),.028,.132,paint("b44e2c"),pole)
				grip.rotation.z=PI/2.
				grip.name="NearGrip" if end<0 else "FarGrip"
		for end in [-1.,1.]:
			var base:=Vector3(end*2.16,0,pair*GAP)
			var h: float=SEATS[holder_index]
			box(base+Vector3.UP*(h-.046),Vector3(.44,.092,.43),"af6f3a")
			for dx in [-.163,.163]:
				box(base+Vector3(dx,h*.5,0),Vector3(.066,h-.02,.316),"704830")
			var actor:=_actor(HELPERS[holder_index],base,-90.*end)
			_play(actor,"sit",4.49)
			var grip:=PoleGrip.new()
			var a:=rods[-2] if end<0 else rods[-1]
			var b:=rods[-1] if end<0 else rods[-2]
			var handle: String="NearGrip" if end<0 else "FarGrip"
			grip.grips=[a.get_node(handle),b.get_node(handle)]
			actor.find_child("Skeleton3D",true,false).add_child(grip)
			holder_index+=1
	leader=_actor("ayan",Vector3.ZERO,-135.)
	partner=_actor("RV_sora",Vector3.ZERO,-135.)
	barrier(Vector3(0,.7,0),Vector3(5.06,1.43,2.66),WorldBuilder.L_BLOCK)
	trail_sign("茶坪  ·  竹竿舞",Vector3(-2.86,0,2.63),-106.,1.97,"374773")
	rest()


func _poles(apart: float, lift: float) -> void:
	spacing=lerpf(.046,.414,apart)
	for i in rods.size():
		var lane:=GAP*(-1. if i<2 else 1.)
		rods[i].position=Vector3(0,.121+lift,lane+spacing*(-1 if i%2==0 else 1))


func rest() -> void:
	active=false
	partner.visible=false
	leader.position=Vector3(-.28,0,0)
	leader.rotation_degrees.y=-90
	_play(leader,"idle")
	_poles(1.,0.)


func tick(delta: float) -> void:
	seconds+=delta
	if active:return
	_play(leader,"wave" if fmod(seconds,9.)<2.67 else "idle",seconds)
	_poles(.92+.08*cos(seconds*2.),0.)


func pose(direction: int, answer: int, progress: float) -> void:
	active=true
	partner.visible=true
	var open:=smoothstep(.02,.21,progress)*(1.-smoothstep(.79,.94,progress))
	_poles(open,.035*pow(sin(progress*TAU),2.))
	for i in 2:
		var actor:=leader if i==0 else partner
		var side:=direction if i==0 else answer
		var step:=smoothstep(.19,.41,progress)*(1.-smoothstep(.55,.77,progress))
		var air:=sin(clampf((progress-.19)/.22,0,1)*PI)+sin(clampf((progress-.55)/.22,0,1)*PI)
		actor.position=Vector3(.70 if i==0 else -.70,.197*air if side!=0 else 0.,GAP*step*side)
		actor.rotation_degrees.y=-132.+step*side*9.
		var duration: float=clips[actor].get_animation("circle").length
		var phase:=progress if side<=0 else progress+.5
		_play(actor,"circle" if side!=0 else "idle",phase*duration)


func finish(won: bool) -> void:
	pose(0,0,0.)
	for actor in [leader,partner]:_play(actor,"cheer" if won else "bow",.85)
