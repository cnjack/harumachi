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
const SKEWER_REST:=.205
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
	trail_sign("云岭山路  ↑",Vector3(16.48,.007,-6.04),156,1.035)
	trail_sign("↑ 山口  ·  烧烤",Vector3(16.62,.002,72.7),158,1.22)
	trail_sign("云岭山道",Vector3(16.92,.002,84.49),157,1.21,"milestone")
	trail_sign("回榕湾寨  ←",Vector3(22.92,.002,80.55),-90,1.06)
	trail_sign("茶坪  ·  寺院  ↑",CloudTrail.at(12.42,142),156,1.31)
	trail_sign("↑  山寺",CloudTrail.at(22.6,172.1),-155,1.04)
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
	# One local frame follows the actual serving plank, which falls 5 cm
	# per metre towards the guest. Flip animations remain relative to it.
	var counter:=Node3D.new()
	stall.add_child(counter)
	counter.name="ServiceCounter"
	counter.position=Vector3(0,1.12,.773)
	counter.rotation.x=.0509
	var dishes: Array[Node3D]=[]
	var grill:=craft("grill",Vector3(-.19,0,0),0.,1.,counter)
	grill.scale.z=.925
	dishes.append(grill)
	for i in 8:
		var seat:=Vector3(-.63+i*.124,SKEWER_REST,.022+.014*sin(i*1.8))
		var yaw:=1.8*sin(i*2.46)
		var spear: Node3D
		if i in [1,3,4,7]:
			spear=builder.spawn("RS_satay",seat,yaw,0,counter)
		else:
			spear=craft("skewer",seat,yaw,1.,counter)
			var food:=WorldBuilder.find_meshes(spear)[0]
			var glaze:=ShaderMaterial.new()
			glaze.shader=preload("res://shaders/roasted_vegetables.gdshader")
			glaze.set_shader_parameter("painting",(food.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
			glaze.set_shader_parameter("seasoning",float(i%4))
			food.set_surface_override_material(0,glaze)
		spear.rotation.x=deg_to_rad(-8.03)
		skewers.append(spear)
		var cone:=cylinder(Vector3(-.632+i*.124,.126,-.034+i%2*.081),.025,.105,paint("ff782b",1.54),counter,.16)
		flames.append(cone)
	for i in 3:
		dishes.append(craft("crock",Vector3(.47+i*.203,0,.026),i*33.,.61,counter))
	dishes.append(builder.spawn("RS_peppers",Vector3(-.942,0,.028),155,0,counter,.9))
	for dish in dishes:
		dish.set_meta("support_surface",dish.get_path_to(stall))
		dish.set_meta("support_ceiling",stall.global_position.y+1.148)
	# Rodin supplied a blank integral fascia directly over the window.
	var writing:=letters(stall,"云岭烧烤",Vector3(0,2.116,.866),.0036,"633b26")
	writing.name="CartName"
	writing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ClearSignage.fit(writing,Vector2(.745,.189),.012)
	trail_sign("炭火烤串",CloudTrail.at(24.77,94.38),-122,.79,"menu")
	embers=OmniLight3D.new()
	stall.add_child(embers)
	embers.position=Vector3(-.26,1.39,.49)
	embers.light_color=Color("ff8433")
	embers.omni_range=1.86
	embers.distance_fade_enabled=true
	embers.distance_fade_begin=21
	var table:=CloudTrail.at(27.7,99.1)
	for i in 2:
		var center:=table+Vector3(0,0,(i-.5)*1.39)
		craft("bench",center,180*i)
		barrier(center+Vector3.UP*.23,Vector3(1.53,.49,.39),WorldBuilder.L_BLOCK)
	var surface:=craft("table",table)
	barrier(table+Vector3.UP*.38,Vector3(1.71,.8,.75),WorldBuilder.L_BLOCK)
	for x in [-.56,.56]:
		var dish:=craft("crock",table+Vector3(x,.808,.044),0.,.97)
		dish.set_meta("support_surface",dish.get_path_to(surface))
	var cooked:=craft("skewer",table+Vector3(.09,.844,-.05),68.)
	cooked.set_meta("support_surface",cooked.get_path_to(surface))


func _rubber_grove() -> void:
	trail_sign("收胶点",CloudTrail.at(12.88,116.66),132,1.1)
	var crate:=CloudTrail.at(12.06,115.9)
	craft("pail",crate,155.)
	barrier(crate+Vector3.UP*.43,Vector3(.48,.89,.48),WorldBuilder.L_BLOCK)
	trail_sign("橡胶林  →",CloudTrail.at(13.63,120.32),141,1.16)
	for i in CloudTrail.TAPS.size():
		var root:=prop("rubber",CloudTrail.tap_at(i),90)
		root.name="RubberTree%d"%i
		barrier(root.position+Vector3(0,1.53,-.05),Vector3(.38,3.4,.38),WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA)
		var center:=Vector3(.054,.817,.355)
		var cup:=craft("crock",center,0.,1.,root)
		var liquid:=cylinder(center,.12,.005,paint("fff9df",.32),root)
		liquid.name="LatexSurface"
		var drip:=cylinder(center,.007,.03,paint("fff9ed",.52),root,.17)
		drip.name="Drop"
		# The imported tree already carries its own descending tapping scar.
		# Turn the forged retaining ring up under the crock and pitch the
		# open channel down to the live latex stream.
		var ring:=builder.spawn("RS_holder",Vector3(.054,.905,.315),0,0,root)
		ring.rotation.x=-PI*.5
		var chute:=builder.spawn("RS_spout",Vector3(.054,1.206,.259),0,0,root)
		chute.basis=Basis(Vector3.RIGHT,.36)*Basis(Vector3.UP,-PI*.5)
		taps.append({"tree":root,"cup":cup,"milk":liquid,"drop":drip,"center":center})


func update_cups() -> void:
	for i in taps.size():
		var tap: Dictionary=taps[i]
		var f:=TrailLedger.fill(i)
		var milk: Node3D=tap.milk
		var drip: Node3D=tap.drop
		milk.visible=f>0.
		milk.position=tap.center+Vector3.UP*(.055+.085*f)
		# The lower bowl has a narrow foot and opens gradually toward the rim.
		milk.scale=Vector3.ONE*(.54+.435*sqrt(f))
		drip.visible=TrailLedger.stage(i)=="filling"
		drip.position=Vector3(.055,lerpf(1.16,milk.position.y,pow(fmod(seconds*1.92,1.),2)),.35)


func _wildlife() -> void:
	trail_sign("静观  ·  勿投食",CloudTrail.at(25.42,133),-90,1.29)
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
	# Separate imported modules. Nothing spans the open arch at player height.
	var base:=CloudTrail.at(15.,204.58)
	var hall:=base+Vector3.UP*1.314
	var solid:=WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA
	var building:=craft("floor",base-Vector3.UP*.011,180.)
	building.scale=Vector3(2.27,1.,2.39)
	building.set_meta("assembly_geometry",true)
	var steps:=craft("stairs",base+Vector3(0,0,-12.02),180.)
	steps.scale.y=1.033
	var landing:=_walk_surface(base)
	landing.reparent(building,true)
	building.set_meta("walkable_surface",building.get_path_to(landing))
	steps.reparent(building,true)
	for side: float in [-1.,1.]:
		barrier(base+Vector3(6.80*side,.65,-10.80),Vector3(9.36,1.31,.16))
		barrier(base+Vector3(11.48*side,.65,0),Vector3(.14,1.31,21.68))
		var pot:=base+Vector3(side*4.19,0,-13.31)
		var vase:=craft("vessel",pot,side*31.)
		var orchid:=prop("orchid",pot+Vector3.UP*.62,side*116.,1.6)
		orchid.set_meta("support_surface",orchid.get_path_to(vase))
		barrier(pot+Vector3.UP*.45,Vector3(.85,1.,.85),WorldBuilder.L_BLOCK)
	barrier(base+Vector3(0,.65,10.80),Vector3(22.96,1.31,.14))
	var entry:=hall+Vector3(0,0,-9.74)
	craft("portal",entry,180.)
	barrier(entry+Vector3.UP*3.73,Vector3(3.2,1.02,.59),solid)
	for side: float in [-1.,1.]:
		for bay in range(1,4):
			craft("panel",entry+Vector3(3.18*side*bay,0,0),180.)
		barrier(entry+Vector3(6.11*side,2.11,0),Vector3(10.12,4.22,.35),solid)
		for i in 8:
			var panel:=craft("panel",entry+Vector3(11.13*side,0,(i+.5)*2.535),-side*90.)
			panel.scale.x=.793
		barrier(entry+Vector3(11.13*side,2.11,10.14),Vector3(.37,4.22,20.33),solid)
		for bay in 9:
			craft("pillar",entry+Vector3(11.13*side,0,bay*2.535),180.)
		for col: float in [1.59,4.77,7.95]:
			craft("pillar",entry+Vector3(col*side,0,20.28),180.)
		for offset: float in [2.21,6.5,10.8,15.09,18.04]:
			for aisle: float in [3.6,8.6]:
				var post:=entry+Vector3(aisle*side,0,offset)
				craft("pillar",post,180.)
				barrier(post+Vector3.UP*2.11,Vector3(.49,4.22,.49),solid)
		for offset: float in [.75,4.7,8.9,13.,17.4]:
			for span: float in [2.45,6.2,9.82]:
				craft("lamp",entry+Vector3(span*side,3.147,offset),side*17.)
		craft("lamp",entry+Vector3(2.45*side,3.12,-.51),side*17.)
		for offset: float in [3.31,5.3,7.29,9.28,11.27,13.26,15.25]:
			for aisle: float in [1.67,5.27,6.96]:
				craft("mat",entry+Vector3(aisle*side,.009,offset),180.)
		for lit: float in [4.,10.1,16.5]:
			_temple_light(entry+Vector3(5.4*side,2.8,lit),1.5,7.6)
		_temple_light(entry+Vector3(2.45*side,3.,-.55),.73,2.7)
	for bay in range(-3,4):
		craft("panel",entry+Vector3(3.18*bay,0,20.28),180.)
	barrier(entry+Vector3(0,2.11,20.28),Vector3(22.32,4.22,.36),solid)
	var roof:=craft("roof",entry+Vector3(0,4.12,10.14),180.)
	roof.scale=Vector3(2.16,1.74,2.20)
	_hall_ceiling(entry,building)
	barrier(entry+Vector3(0,4.33,10.14),Vector3(22.73,.28,20.8),WorldBuilder.L_CAMERA)
	# The structural members share a transform with the foundation. Furnishings
	# remain independent so the normal prop audit can test the occupied room.
	for piece_node in get_children():
		if piece_node.get_meta("model_id","") in ["CC_pillar","CC_panel","CC_portal","CC_lamp","CC_roof"]:
			piece_node.reparent(building,true)
	_shrine(entry+Vector3.BACK*12.68)
	_tower_garden()
	trail_sign("入寺轻声",CloudTrail.at(18.62,189.2),-148,1.28,"milestone")


func _hall_ceiling(entry: Vector3,building: Node3D) -> void:
	# The roof's underside curves up from the eaves. The horizontal cedar
	# lining sits directly on the capitals and seals all four wall heads.
	var centre:=entry+Vector3(0,0,10.14)
	var lining:=Node3D.new()
	lining.name="HallTimber"
	add_child(lining)
	var wood:=paint("dc573d").duplicate() as StandardMaterial3D
	wood.albedo_texture=preload("res://assets/textures/architecture/cedar-grain.jpg")
	wood.uv1_scale=Vector3(6,7,1)
	var ceiling:=box(centre+Vector3.UP*4.25,Vector3(22.66,.28,20.65),"8b261b",lining)
	ceiling.name="CedarCeiling"
	ceiling.material_override=wood
	# Gilt lower lips pick up the light from the lamps between beam rows.
	for z: float in [0.,2.21,6.5,10.8,15.09,18.04,20.28]:
		var across:=entry+Vector3(0,4.065,z)
		box(across,Vector3(22.43,.174,.245),"821f1d",lining)
		box(across-Vector3.UP*.06,Vector3(22.45,.026,.261),"e8ac47",lining)
	for x: float in [-11.13,-8.6,-3.6,3.6,8.6,11.13]:
		var along:=centre+Vector3(x,4.092,0)
		box(along,Vector3(.224,.15,20.52),"9d2b20",lining)
		box(along-Vector3.UP*.045,Vector3(.244,.024,20.54),"edb452",lining)
	lining.reparent(building,true)


func _shrine(entry: Vector3) -> void:
	var shrine:=entry+Vector3(0,0,6.32)
	var plinth:=craft("floor",shrine,180.)
	plinth.scale=Vector3(.35,.171,.243)
	var statue:=craft("buddha",shrine+Vector3.UP*.225,180.)
	statue.reparent(plinth,true)
	plinth.set_meta("assembly_geometry",true)
	var at:=entry+Vector3(0,0,4.68)
	var altar:=craft("altar",at,180.)
	var top:=at+Vector3.UP*1.04
	for item: Array in [["censer",0.,-.044,180.],["offering",-.858,0.,158.],["offering",.858,0.,-147.],["flowers",-1.544,.06,157.],["flowers",1.544,.06,-158.]]:
		var piece_on_altar:=craft(item[0],top+Vector3(item[1],0,item[2]),item[3])
		piece_on_altar.set_meta("support_surface",piece_on_altar.get_path_to(altar))
	barrier(entry+Vector3(0,1.7,5.75),Vector3(3.81,3.42,3.14),WorldBuilder.L_BLOCK|WorldBuilder.L_CAMERA)
	for side: float in [-1.,1.]:
		var spot:=entry+Vector3(side*3.63,0,6.43)
		var table:=craft("table",spot,180.)
		table.scale.x=.814
		barrier(spot+Vector3.UP*.46,Vector3(1.4,.92,.75),WorldBuilder.L_BLOCK)
		for hand: float in [-1.,1.]:
			var pos:=spot+Vector3(hand*.365,.808,.056)
			var gift:=craft("flowers" if hand==side else "offering",pos,hand*129.,.95)
			gift.set_meta("support_surface",gift.get_path_to(table))
		var vase:=craft("vessel",entry+Vector3(side*2.43,0,6.38),side*52.)
		var spray:=prop("orchid",vase.position+Vector3.UP*.637,side*137.,1.85)
		spray.set_meta("support_surface",spray.get_path_to(vase))
		barrier(vase.position+Vector3.UP*.53,Vector3(.81,1.06,.81),WorldBuilder.L_BLOCK)
	_temple_light(entry+Vector3(0,2.69,4.13),1.14,3.8)


func _temple_light(at: Vector3,power: float,reach: float) -> void:
	var light:=OmniLight3D.new()
	add_child(light)
	light.position=at
	light.light_color=Color("ffdda8")
	light.light_energy=power
	light.omni_range=reach
	light.distance_fade_enabled=true
	light.distance_fade_begin=26.


func _walk_surface(base: Vector3) -> StaticBody3D:
	# Collision only. Shared endpoints let a capsule cross the crest in either direction.
	var support:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	var triangles:=PackedVector3Array()
	for section: Array in [[-13.19,-.018,-10.84,1.314,2.10],[-10.84,1.314,10.84,1.314,11.48]]:
		var a:=Vector3(0,section[1],section[0])
		var b:=Vector3(0,section[3],section[2])
		var w:=Vector3(section[4],0,0)
		triangles.append_array(PackedVector3Array([a-w,a+w,b-w,a+w,b+w,b-w]))
	shape.set_faces(triangles)
	support.shape=shape
	var landing:=StaticBody3D.new()
	landing.name="TerraceStairs"
	landing.collision_layer=WorldBuilder.L_GROUND
	landing.position=base
	add_child(landing)
	landing.add_child(support)
	return landing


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

# A bell-shaped, stepped stupa on a processional ring. Each course meets the next.
func _tower_garden() -> void:
	var centre:=CloudTrail.at(18,241)
	var tower:=Node3D.new()
	tower.name="GoldenStupa"
	tower.position=centre
	add_child(tower)
	var ivory:=paint("fff0ce")
	var gold:=paint("f5b944",.13)
	var shade:=paint("b86728")
	var height:=0.
	for course: Array in [[4.85,4.7,.36,ivory],[4.5,4.35,.38,ivory],[4.18,4.,.42,ivory],
			[4.,3.9,.18,shade],[3.88,3.05,1.35,ivory],[3.3,3.27,.25,gold],
			[3.2,2.7,.62,ivory],[2.93,2.95,.16,shade],[2.96,2.82,.27,gold],
			[2.66,2.53,1.,gold],[2.53,2.12,1.05,gold],[2.12,1.52,.82,gold],
			[1.52,.94,.62,gold],[1.24,1.21,.24,shade],[1.22,1.1,.19,gold]]:
		cylinder(Vector3.UP*(height+course[2]*.5),course[0],course[2],course[3],tower,course[1]/course[0])
		height+=course[2]
	for i in 10:
		var radius:=1.17-i*.094
		cylinder(Vector3.UP*(height+.162),radius,.324,gold,tower,.76)
		height+=.324
	cylinder(Vector3.UP*(height+1.38),.22,2.76,gold,tower,.06)
	for i in 3:
		cylinder(Vector3.UP*(height+.48+i*.55),.81-i*.17,.21,gold,tower,.36)
	# Gold ribs, a raised lotus band and matching corner pinnacles.
	for row: Array in [[.4,4.52],[.8,4.23],[1.2,4.06],[2.7,3.41],[3.65,3.05],[4.02,2.87],[6.93,1.59]]:
		var bead:=TorusMesh.new()
		bead.inner_radius=row[1]-.085
		bead.outer_radius=row[1]+.055
		bead.rings=60
		bead.ring_segments=7
		piece(bead,Vector3.UP*row[0],gold,tower)
	for j in 40:
		var a:=j*TAU/40.
		var radial:=Vector3(sin(a),0,cos(a))
		var lotus:=MealModels.part(tower,"Lotus%d"%j,"round",Vector3(.54,.91,.20),radial*3.50+Vector3.UP*2.,Color("f4b646") if j%2 else Color("ffda71"))
		lotus.rotation=Vector3(-.54,a,0)
		stick(centre+radial*2.68+Vector3.UP*4.14,centre+radial*2.11+Vector3.UP*6.23,.055,"ffda78")
		stick(centre+radial*2.11+Vector3.UP*6.23,centre+radial*.99+Vector3.UP*7.52,.047,"ffe08f")
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var foot:=centre+Vector3(sx*4.59,0,sz*4.59)
			cylinder(foot+Vector3.UP*.17,.88,.34,ivory,null,.85)
			cylinder(foot+Vector3.UP*.68,.64,.68,ivory,null,.76)
			cylinder(foot+Vector3.UP*1.11,.62,.18,gold)
			cylinder(foot+Vector3.UP*1.64,.52,.88,ivory,null,.48)
			cylinder(foot+Vector3.UP*2.66,.3,1.16,gold,null,.1)
			for k in 4:cylinder(foot+Vector3.UP*(2.13+k*.18),.39-k*.07,.11,gold,null,.83)
			barrier(foot+Vector3.UP*1.4,Vector3(1.26,2.8,1.26))
	var core:=StaticBody3D.new()
	core.collision_layer=WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA
	core.set_meta("model_part",true)
	var hit:=CollisionShape3D.new()
	var drum:=CylinderShape3D.new()
	drum.radius=4.73
	drum.height=4.
	hit.shape=drum
	hit.position.y=2.
	core.add_child(hit)
	tower.add_child(core)
	for side: float in [-1.,1.]:
		for z in [226.,233.,241.,249.,257.,266.]:
			var x:=18.+side*14.
			plant("plumeria",CloudTrail.at(x,z,-.035),z,.85)
			barrier(CloudTrail.at(x,z,1.5),Vector3(.49,3.,.49))
			for k in 4:
				plant("orchid",CloudTrail.at(x-side*(1.2+.18*sin(k)),z-1.36+k*.86,-.025),z+k*.4,1.3,55)
		for z in [193.,205.,216.,228.,240.,252.,264.,272.]:
			plant("bamboo",CloudTrail.at(19.8+side*23.,z,-.04),z,1.15)
		for z in [223.,257.,268.]:
			var bench:=CloudTrail.at(18.+side*6,z)
			craft("bench",bench,180.)
			barrier(bench+Vector3.UP*.25,Vector3(1.57,.50,.43),WorldBuilder.L_BLOCK)
		for z in [220.,229.,255.,264.]:
			var foot:=CloudTrail.at(18+side*3.1,z)
			cylinder(foot+Vector3.UP*.53,.082,1.06,shade)
			cylinder(foot+Vector3.UP*.1,.21,.20,ivory,null,.69)
			var cap:=cylinder(foot+Vector3.UP*1.02,.135,.12,gold,null,1.65)
			var lantern:=craft("lamp",foot+Vector3.UP*1.08,0.,.66)
			lantern.set_meta("support_surface",lantern.get_path_to(cap))
			barrier(foot+Vector3.UP*.8,Vector3(.21,1.6,.21),WorldBuilder.L_BLOCK)
			_temple_light(foot+Vector3.UP*1.58,.61,3.2)
