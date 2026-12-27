class_name Mountain
extends TrailArt
## A contiguous piece of town, on the far side of the residential lane.
const WILDLIFE := [
	["elephant",34.,133.2,-115.,"listen",2.13],
	["macaque",28.6,130.,-79.,"forage",.49],
	["muntjac",30.5,125.4,-60.,"look",1.18],
]
var forest: MountainForest
var taps: Array[Dictionary]=[]
var wildlife: Array[Dictionary]=[]
var skewers: Array[Node3D]=[]
var flames: Array[Node3D]=[]
var embers: OmniLight3D
var stall: Node3D
var dance: BambooCircle
var seconds:=0.


func build() -> void:
	builder=get_parent() as WorldBuilder
	forest=MountainForest.new()
	forest.builder=builder
	forest.name="Forest"
	add_child(forest)
	forest.build()
	trail_sign("云岭山路  ↑",Vector3(17.86,.035,-3.55),180,1.32)
	trail_sign("↑ 山口  ·  烧烤",Vector3(17.98,.035,72.7),169,1.72)
	trail_sign("云岭  ·  进山",CloudTrail.at(17.35,87.25),149,1.82)
	trail_sign("回榕湾寨",CloudTrail.at(22.43,86.5),-18,1.53)
	trail_sign("茶坪  ·  寺院  ↑",CloudTrail.at(18.28,142),-148,2.18)
	trail_sign("↑  山寺",CloudTrail.at(22.6,172.1),-147,1.34)
	_grill()
	_rubber_grove()
	_wildlife()
	_temple()
	dance=BambooCircle.new()
	dance.builder=builder
	dance.name="TeaTerrace"
	add_child(dance)
	dance.position=CloudTrail.at(28.5,157.)
	dance.build()
	flush()
	update_cups()


func _grill() -> void:
	stall=prop("barbecue",CloudTrail.at(26.52,95.5),-90)
	barrier(stall.position+Vector3(0,1.23,0),Vector3(1.34,2.53,2.46),WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA)
	prop("grill",Vector3(-.19,.972,.42),0.,1.,stall)
	for i in 8:
		var spear:=prop("skewer",Vector3(-.63+i*.124,1.165,.412),0.,1.,stall)
		skewers.append(spear)
		var cone:=cylinder(Vector3(-.632+i*.124,1.098,.386+i%2*.081),.025,.105,paint("ff782b",1.54),stall,.16)
		flames.append(cone)
	for i in 3:
		prop("cup",Vector3(.43+i*.21,.972,.553),i*33.,.62,stall)
	box(Vector3(.045,2.026,.946),Vector3(1.44,.34,.057),"813322",stall)
	letters(stall,"云 岭 烧 烤",Vector3(.045,2.025,.978),.0047)
	trail_sign("炭火烤串",CloudTrail.at(24.7,92.55),-126,1.33,"a8472c")
	embers=OmniLight3D.new()
	stall.add_child(embers)
	embers.position=Vector3(-.26,1.39,.49)
	embers.light_color=Color("ff8433")
	embers.omni_range=1.86
	embers.distance_fade_enabled=true
	embers.distance_fade_begin=21
	for i in 2:
		var p:=CloudTrail.at(27.7,99.1)
		var size:=Vector3(1.52,.09,.39)
		var center:=p+Vector3(0,.43,(i-.5)*1.39)
		box(center,size,"ae693c")
		barrier(center-Vector3.UP*.17,Vector3(1.49,.53,.39),WorldBuilder.L_BLOCK)
		for x in [-.55,.55]:box(center+Vector3(x,-.24,0),Vector3(.094,.4,.31),"754838")
	var table:=CloudTrail.at(27.7,99.1)
	var surface:=box(table+Vector3.UP*.74,Vector3(1.72,.12,.74),"d49a5c")
	barrier(table+Vector3.UP*.38,Vector3(1.71,.8,.75),WorldBuilder.L_BLOCK)
	for x in [-.56,.56]:
		box(table+Vector3(x,.36,0),Vector3(.14,.7,.58),"925434")
		var dish:=prop("RV_bowl",table+Vector3(x,.80,0),0.,.62)
		dish.set_meta("support_surface",dish.get_path_to(surface))
	var cooked:=prop("skewer",table+Vector3(.09,.847,-.05),68.)
	cooked.set_meta("support_surface",cooked.get_path_to(surface))


func _rubber_grove() -> void:
	trail_sign("收胶点",CloudTrail.at(13.36,116),132,1.33)
	var crate:=CloudTrail.at(12.57,116)
	cylinder(crate+Vector3.UP*.32,.26,.71,paint("587a72"))
	cylinder(crate+Vector3.UP*.67,.275,.034,paint("e5c597"))
	cylinder(crate+Vector3.UP*.73,.16,.091,paint("566459"),null,.74)
	barrier(crate+Vector3.UP*.43,Vector3(.48,.89,.48),WorldBuilder.L_BLOCK)
	trail_sign("橡胶林  →",CloudTrail.at(13.63,119.5),141,1.53)
	for i in CloudTrail.TAPS.size():
		var root:=prop("rubber",CloudTrail.tap_at(i),90)
		root.name="RubberTree%d"%i
		barrier(root.position+Vector3(0,1.53,-.05),Vector3(.38,3.4,.38),WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA)
		var center:=Vector3(.054,.817,.355)
		var cup:=prop("cup",center,0.,1.,root)
		var liquid:=cylinder(center,.12,.005,paint("fff9df",.32),root)
		liquid.name="LatexSurface"
		var drip:=cylinder(center,.007,.03,paint("fff9ed",.52),root,.17)
		drip.name="Drop"
		var groove:=Vector3.ZERO
		var rim:=Vector3.ZERO
		for j in 29:
			var t:=j/28.
			var a:=t*TAU
			var edge:=center+Vector3(.125*sin(a),.068,.125*cos(a))
			var cut:=Vector3(.053-(.185-.01*t)*sin(t*2.78),1.261+.41*t,.02+(.187-.015*t)*cos(t*2.78))
			if j:
				stick(root.to_global(groove),root.to_global(cut),.021,"ae6335")
				stick(root.to_global(groove+Vector3.UP*.015),root.to_global(cut+Vector3.UP*.015),.012,"f4ca89")
				stick(root.to_global(rim),root.to_global(edge),.006,"695949")
			rim=edge
			groove=cut
		for side in [-1,1]:
			var foot:=center+Vector3(.125*side,.068,0.)
			var bend:=center+Vector3(.166*side,.107,-.048)
			stick(root.to_global(foot),root.to_global(bend),.007,"594739")
			stick(root.to_global(bend),root.to_global(Vector3(.054+.12*side,1.03,.144)),.007,"594739")
		var spout:=box(Vector3(.054,1.216,.269),Vector3(.061,.012,.2),"9c9b89",root)
		spout.rotation.x=.41
		box(Vector3(.053,1.17,.354),Vector3(.038,.02,.042),"cccbb2",root)
		taps.append({"tree":root,"cup":cup,"milk":liquid,"drop":drip,"center":center})


func update_cups() -> void:
	for i in taps.size():
		var tap: Dictionary=taps[i]
		var f:=TrailLedger.fill(i)
		var milk: Node3D=tap.milk
		var drip: Node3D=tap.drop
		milk.visible=f>0.
		milk.position=tap.center+Vector3.UP*(.055+.085*f)
		milk.scale=Vector3.ONE*(.858+.159*f)
		drip.visible=TrailLedger.stage(i)=="filling"
		drip.position=Vector3(.055,lerpf(1.16,milk.position.y,pow(fmod(seconds*1.92,1.),2)),.35)


func _wildlife() -> void:
	trail_sign("静观  ·  勿投食",CloudTrail.at(25.42,133),-90,2.)
	for row: Array in WILDLIFE:
		var body:=prop(row[0],CloudTrail.at(row[1],row[2]),row[3])
		CharAnim._filter_materials(body)
		var anim:=body.find_child("AnimationPlayer",true,false) as AnimationPlayer
		anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		wildlife.append({"body":body,"anim":anim,"origin":body.position,"yaw":body.rotation.y,
			"pose":row[4],"dist":row[5],"clip":"","age":0.})
	for i in 22:
		var x:=33.+sin(i*5.7)*4.8
		var z:=121.9+i%2*14.6
		plant("orchid",CloudTrail.at(x,z,-.05),.83*i,.75,42)
	_animals(.01)


func _animals(delta: float) -> void:
	for i in wildlife.size():
		var item: Dictionary=wildlife[i]
		var body: Node3D=item.body
		var anim: AnimationPlayer=item.anim
		var phase:=fmod(seconds*.065+i*.31,1.)
		var walk:=phase<.17 or (phase>=.5 and phase<.67)
		var clip: String="walk" if walk else (item.pose if phase<.5 else "idle")
		var path_phase:=minf(fmod(phase,.5)/.17,1.)
		var r:=path_phase if phase<.5 else 1.-path_phase
		body.position=item.origin+Vector3(sin(item.yaw),0,cos(item.yaw))*(r-.5)*float(item.dist)
		body.rotation.y=item.yaw+PI*(smoothstep(.4,.5,phase)+smoothstep(.89,1.,phase))
		if item.clip!=clip:
			item.clip=clip
			anim.play(clip,.18,.79 if walk else .72)
		elif not anim.is_playing():
			anim.play(clip,.0,.79 if walk else .72)
		anim.advance(delta)


func _temple() -> void:
	var p:=CloudTrail.at(15,196.65)
	prop("temple",p,180)
	barrier(p+Vector3(0,2.93,.94),Vector3(8.6,6,5.59),WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA)
	# Continuous support under the five step treads, then a flat landing at the closed doors.
	# A shared edge at the crest keeps the capsule off the vertical face
	# of a separate landing collider, in both directions.
	var stairs:=SurfaceTool.new()
	stairs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector3]=[Vector3(0,-.018,-5.26),Vector3(0,1.314,-2.91),Vector3(0,1.314,-1.78)]
	for i in 2:
		var a:=profile[i]
		var b:=profile[i+1]
		var w:=Vector3(2.12,0,0)
		WorldBuilder._tri(stairs,a-w,a+w,b-w)
		WorldBuilder._tri(stairs,a+w,b+w,b-w)
	var landing:=StaticBody3D.new()
	landing.name="TerraceStairs"
	landing.collision_layer=WorldBuilder.L_GROUND
	landing.position=p
	add_child(landing)
	var support:=CollisionShape3D.new()
	support.shape=stairs.commit().create_trimesh_shape()
	landing.add_child(support)
	for side in [-1,1]:
		barrier(p+Vector3(3.2*side,.65,-2.41),Vector3(2.14,1.36,1.64),WorldBuilder.L_SOLID)
		var at:=p+Vector3(side*4.89,0,-5.6)
		var planter:=cylinder(at+Vector3.UP*.29,.45,.59,paint("bc8158"),null,1.19)
		var orchid:=prop("orchid",at+Vector3.UP*.565,side*116.,1.6)
		orchid.set_meta("support_surface",orchid.get_path_to(planter))
		barrier(at+Vector3.UP*.45,Vector3(.85,1.,.85),WorldBuilder.L_BLOCK)
	trail_sign("山寺  ·  请轻声",CloudTrail.at(19.04,189.8),-148,1.91,"875033")


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(stall):return
	seconds+=delta
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var z:=cam.global_position.z
	if z>67 and z<129:
		embers.light_energy=.72+sin(seconds*11.)*.12
		for i in flames.size():
			flames[i].scale.y=1.15+.52*sin(seconds*7+i*2.39)
	if z>90. and z<166.:
		update_cups()
		_animals(delta)
	if z>124 and z<192:dance.tick(delta)
