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
		var base_rail:=craft("rail",Vector3(x*1.39,.039,0),90.)
		base_rail.scale=Vector3(2.84/2.2,.77,1.12)
		prop("RV_pennant",Vector3(x*2.29,0,3.20),178.+x*33.,1.02)
		prop("RV_pennant",Vector3(x*4.51,0,3.95),-x*33.,.94)
	var holder_index:=0
	for pair in [-1.,1.]:
		for side in [-1.,1.]:
			var pole:=Node3D.new()
			pole.name="Bamboo%d"%rods.size()
			add_child(pole)
			rods.append(pole)
			# One moving assembly per pole. Five instances of the same real cane,
			# with separate grip sockets driving the helpers' wrists.
			var parts: Array[Transform3D]=[Transform3D(Basis.from_scale(Vector3(4.02/2.2,.82,.82)),Vector3.ZERO)]
			for end in [-1.,1.]:
				var hand_y: float=GRIPS[holder_index+(1 if end>0 else 0)]-.12
				var h: float=1.88*end
				var lift:=Basis(Vector3.BACK,PI*.5)*Basis.from_scale(Vector3(hand_y/2.2,.43,.43))
				parts.append(Transform3D(lift,Vector3(h,hand_y*.5,0)))
				var grip:=Node3D.new()
				pole.add_child(grip)
				grip.name="NearGrip" if end<0 else "FarGrip"
				grip.position=Vector3(h,hand_y,0)
				parts.append(Transform3D(Basis.from_scale(Vector3(.132/2.2,.52,.52)),grip.position))
			WorldBuilder.YARD.place(pole,WorldBuilder.YARD.mesh_for(builder,"rail"),parts,"BambooGrips",65.)
		for end in [-1.,1.]:
			var base:=Vector3(end*2.16,0,pair*GAP)
			var h: float=SEATS[holder_index]
			var seat:=craft("bench",base,90.)
			seat.scale=Vector3(.46/1.55,h/.47,1.12)
			var actor:=_actor(HELPERS[holder_index],base,-90.*end)
			seat.reparent(actor,true)
			actor.set_meta("assembly_geometry",true)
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
	trail_sign("茶坪  ·  竹竿舞",Vector3(-3.29,0,2.07),-106.,1.97,"374773")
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
