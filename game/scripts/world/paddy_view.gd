class_name PaddyView
extends TrailArt
## The ditch stays flooded even on a dry day so the fish never strand.
## The same 4 x 3 positions are used by the duck puzzle and the world.
const ORIGIN:=Vector3(RicePaddy.CENTRE.x,0,RicePaddy.CENTRE.y)
var flights: Array[Node3D]=[]
var blocks: Array[Node3D]=[]
var rings: Array[Node3D]=[]
var clan: Array[Node3D]=[]
var crop: TrailArt
var surface: Node3D
var duck: Node3D
var eggs: Node3D
var fish: Node3D
var fish_id:=""
var elapsed:=0.
var last_stage:=-5
var target:=Vector3.ZERO
var resting:=true
var standing:=true
var water_height:=.1
var snap_day:=-1

func build(world: WorldBuilder) -> void:
	builder=world
	name="Paddy"
	trail_sign("稻花田",Vector3(RicePaddy.BOARD.x,0,RicePaddy.BOARD.y),153.,1.43)
	var edge:=ORIGIN+Vector3(0,.07,0)
	box(ORIGIN+Vector3.UP*.011,Vector3(4.98,.036,4.39),"7e613a")
	# The rim guards the field, not the avenue or fishing stand.
	barrier(edge,Vector3(4.99,.39,4.4),WorldBuilder.L_SOLID)
	for sign_dir: float in [-1.,1.]:
		box(edge+Vector3.RIGHT*2.456*sign_dir,Vector3(.129,.237,4.53),"b3874e")
		box(edge+Vector3.BACK*2.174*sign_dir,Vector3(4.86,.237,.122),"b3874e")
		for j in 6:
			var stub:=edge+Vector3(2.445*sign_dir,-.07,-2.15+j*.86)
			stick(stub,stub+Vector3.UP*.269,.075,"8d683f")
			stick(stub+Vector3.UP*.249,stub+Vector3.UP*.273,.081,"f8d58f")
	surface=box(ORIGIN,Vector3(4.801,.018,3.676),"70b4a0")
	surface.position.z-=.288
	var sheet:=ShaderMaterial.new()
	sheet.shader=preload("res://shaders/village_pond.gdshader")
	sheet.set_shader_parameter("field",true)
	(surface as MeshInstance3D).material_override=sheet
	box(ORIGIN+Vector3(0,.067,1.843),Vector3(4.789,.052,.555),"468a88")
	box(ORIGIN+Vector3(0,.058,1.568),Vector3(4.791,.171,.058),"986232")
	_house()
	_duck()
	for i in 2:
		var rock:=Node3D.new()
		add_child(rock)
		blocks.append(rock)
		for j in 3:
			var p:=Vector3((j-1)*.171,.096-j*.014,sin(j)*.091)
			MealModels.part(rock,"Rock%d"%j,"round",Vector3(.308,.31,.246),p,Color("a89477").lightened(j*.08))
	for i in 3:
		var fly:=Node3D.new()
		add_child(fly)
		flights.append(fly)
		MealModels.part(fly,"Body","round",Vector3(.036,.043,.15),Vector3.ZERO,Color("514126"))
		for side: int in [-1,1]:
			var wing:=Node3D.new()
			wing.name="Wing"+str(side)
			fly.add_child(wing)
			MealModels.part(wing,"WingTip","round",Vector3(.117,.027,.15),Vector3(.063*side,0,0),Color("ff943a"))
	for i in 2:
		var rim:=TorusMesh.new()
		rim.inner_radius=.92
		rim.outer_radius=1.
		rim.rings=24
		rim.ring_segments=6
		rings.append(piece(rim,ORIGIN,paint("cfede1",.12)))
	flush()
	for mesh: MeshInstance3D in WorldBuilder.find_meshes(self):
		mesh.visibility_range_end=44.
		mesh.visibility_range_end_margin=6.
	GameState.state_changed.connect(refresh)
	refresh()

func _house() -> void:
	var at:=ORIGIN+Vector3(1.784,0,-1.787)
	for x in [-.447,.447]:
		for z in [-.335,.335]:
			var post:=at+Vector3(x,0,z)
			stick(post,post+Vector3.UP*.921,.049,"7b5226")
		var roof:=box(at+Vector3(x*.63,1.045,0),Vector3(.701,.087,1.012),"b27836")
		roof.rotation.z=-.42*signf(x)
		for i in 10:
			var tip:=at+Vector3(0,1.205,-.45+i*.1)
			stick(tip,tip+Vector3(.61*signf(x),-.267,0),.054,"e9b147" if i%2 else "d9a741",.88)
		box(at+Vector3(x,.569,-.2),Vector3(.063,.634,.327),"b68046")
	box(at+Vector3(0,.601,-.345),Vector3(.874,.781,.063),"a3592c")
	box(at+Vector3(0,.236,-.043),Vector3(1.013,.097,.821),"dbaa6e")
	cylinder(at+Vector3(0,.305,0),.319,.101,paint("bc7c40"))
	cylinder(at+Vector3(0,.34,0),.334,.048,paint("f6ce70"))
	cylinder(at+Vector3(0,.361,0),.292,.013,paint("a26d37"))
	eggs=Node3D.new()
	add_child(eggs)
	for side: int in [-1,1]:
		var egg:=MealModels.part(eggs,"DuckEgg"+str(side),"round",Vector3(.128,.181,.119),at+Vector3(side*.072,.433,.078),Color("b7ead4"))
		egg.rotation.z=.26*side
		clan.append(egg)

func _duck() -> void:
	duck=Node3D.new()
	duck.name="Duck"
	add_child(duck)
	var chest:=Color("d59957")
	var cream:=Color("ffe7ae")
	var brown:=Color("91562b")
	var body:=MealModels.part(duck,"Body","round",Vector3(.401,.339,.695),Vector3(0,.102,-.001),chest)
	_paint(body,false)
	body.rotation.x=-.09
	MealModels.part(duck,"Tail","round",Vector3(.249,.079,.263),Vector3(0,.207,-.327),brown).rotation.x=.406
	var head:=Node3D.new()
	head.name="Head"
	duck.add_child(head)
	head.position=Vector3(0,.178,.164)
	MealModels.part(head,"Neck","round",Vector3(.199,.29,.203),Vector3(0,.087,0),cream)
	var face:=MealModels.part(head,"Face","round",Vector3(.306,.302,.331),Vector3(0,.211,.03),chest)
	_paint(face,true)
	MealModels.part(head,"Bill","round",Vector3(.191,.071,.206),Vector3(0,.181,.214),Color("ea8224"))
	MealModels.part(head,"BillTop","round",Vector3(.177,.05,.189),Vector3(0,.202,.216),Color("ffb426"))
	for side: int in [-1,1]:
		var suffix:=str(side)
		MealModels.part(head,"Eye"+suffix,"round",Vector3(.05,.054,.048),Vector3(.128*side,.231,.112),Color("341f18"))
		MealModels.part(head,"Dot"+suffix,"round",Vector3.ONE*.017,Vector3(.141*side,.243,.129),Color.WHITE)
		MealModels.part(duck,"Wing"+suffix,"round",Vector3(.145,.227,.491),Vector3(.139*side,.158,-.106),brown).rotation.x=.12
		MealModels.part(duck,"Feather"+suffix,"round",Vector3(.049,.069,.252),Vector3(.195*side,.142,-.169),Color("378582")).rotation.x=.12
		MealModels.part(duck,"Foot"+suffix,"round",Vector3(.132,.047,.199),Vector3(.08*side,-.068,.05),Color("ea8224"))

func _paint(section: MeshInstance3D,is_head: bool) -> void:
	var globe:=section.mesh as SphereMesh
	globe.radial_segments=32
	globe.rings=20
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://shaders/duck_feathers.gdshader")
	shader.set_shader_parameter("head",is_head)
	section.material_override=shader

func _replant(stage: int) -> void:
	if is_instance_valid(crop):
		crop.hide()
		crop.queue_free()
	crop=TrailArt.new()
	add_child(crop)
	last_stage=stage
	var rng:=RandomNumberGenerator.new()
	rng.seed=1245
	for x in 4:
		for j in 11:
			var root:=ORIGIN+Vector3(-1.26+.88*x+.034*sin(j),.019,-1.983+.319*j)
			if stage<0:
				crop.stick(root,root+Vector3(.02,.094,0),.034,"bd8a55")
				continue
			var strength:=.32+.165*stage
			for k in 6:
				var dir:=Vector3(sin(k*2.4),0,cos(k*2.4))
				var tip:=root+Vector3.UP*strength*rng.randf_range(.82,1.07)+dir*(.11+.038*stage)
				crop.stick(root,tip,.044,("c2a83c" if k%2 else "d6c349") if stage==3 else ("77ae35" if k%2 else "91c44f"),.042)
				if stage>=1 and k%2==0:
					var mid:=tip+dir*.089-Vector3.UP*.007
					crop.stick(tip,mid,.023,"e5c545")
					crop.stick(mid,mid+dir*.069-Vector3.UP*(.051+.041*stage),.043,"f7bb32" if stage==3 else "d4ca46",.412)
	crop.flush()

func tile_position(i: int) -> Vector3:
	# Inside the rice rows, never on top of the wooden walls.
	return ORIGIN+Vector3(-1.755+i%4*1.15,water_height,-1.419+(i/4)*1.12)

func refresh() -> void:
	var phase:=RicePaddy.stage()
	if last_stage!=phase:_replant(phase)
	var depth:=RicePaddy.depth()
	standing=depth==0
	surface.visible=not standing
	water_height=[.113,.097,.163][depth]
	surface.position.y=water_height-.009
	var row:=RicePaddy.state()
	var species:=str(row.get("fish",""))
	if species!=fish_id:
		if is_instance_valid(fish):
			fish.hide()
			fish.queue_free()
		fish_id=species
		if species!="":
			var stock:=Node3D.new()
			add_child(stock)
			PondNursery.swimmer(self,stock,species,0)
			fish=stock.get_child(0)
			fish.reparent(self,false)
			stock.queue_free()
			for mesh: MeshInstance3D in WorldBuilder.find_meshes(fish):mesh.visibility_range_end=32.
	if is_instance_valid(fish) and species!="":fish.scale=Vector3.ONE*(.59+.17*int(row.nights))
	eggs.visible=int(row.get("duck",0))>=2
	clan[1].visible=int(row.get("perfect",0))>=2
	var route: Dictionary={} if standing else RicePaddy.trail()
	resting=standing or RicePaddy.patrolled()
	target=tile_position(RicePaddy.START if standing else int(route.at))
	if standing:target=ORIGIN+Vector3(-1.998,.117,1.16)
	if RicePaddy.patrolled():target+=Vector3(-.019,.008,.534)
	if snap_day!=GameState.day or duck.position==Vector3.ZERO:
		duck.position=target
		duck.rotation.y=.74
		snap_day=GameState.day
	for i in 2:
		blocks[i].visible=not standing
		if not standing:blocks[i].position=tile_position(route.rocks[i])
	for i in 3:
		flights[i].visible=not standing and not int(route.eaten)&(1<<i)
		if flights[i].visible:flights[i].position=tile_position(route.bugs[i])+Vector3.UP*.39
	for rim in rings:rim.visible=not standing

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(ORIGIN)>43.*43.:return
	elapsed+=dt
	var t:=elapsed
	if fish_id!="" and is_instance_valid(fish):
		fish.position=ORIGIN+Vector3(1.724*cos(t),.106+sin(t*4.)*.023,1.85+.07*sin(t))
		fish.rotation.y=atan2(-1.724*sin(t),.07*cos(t))
		fish.get_node("Tail").rotation.y=sin(t*11.)*.45
	var offset:=target-duck.position
	offset.y=0.
	var moving:=offset.length_squared()>.002
	var turn:=atan2(offset.x,offset.z) if moving else .71+sin(t*.94)*.57
	duck.rotation.y=lerp_angle(duck.rotation.y,turn,1.-exp(-dt*10.))
	duck.position=duck.position.move_toward(target,dt*3.82)
	duck.position.y=target.y+(.009 if standing else .019)*sin(t*4.6)
	var head: Node3D=duck.get_node("Head")
	head.rotation.x=.1+.21*sin(t*4.1)+(.88 if resting else .35)*pow(maxf(0.,sin(t*2.6)),5.)
	head.rotation.y=.47*sin(t*.97)
	for side: int in [-1,1]:
		duck.get_node("Foot"+str(side)).position.z=.03+.074*sin(t*11.)*side if moving else .057
	for i in 2:
		if not rings[i].visible:continue
		var r:=.331+.168*fmod(t+i*.55,1.1)
		rings[i].scale=Vector3(r,.097,r*.83)
		rings[i].position=Vector3(duck.position.x,water_height+.006,duck.position.z)
	for i in 3:
		if not flights[i].visible:continue
		flights[i].position.y=.551+sin(t*3.99+i)*.07
		for side: int in [-1,1]:flights[i].get_node("Wing"+str(side)).rotation.z=sin(t*17.+i)*.78*side
