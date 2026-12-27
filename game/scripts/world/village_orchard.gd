class_name VillageOrchard
extends TrailArt
## North of the original shop row. The same coordinates drive signs, collision,
## the map, interaction prompts, angling and native screenshot views.
var harvests: Dictionary={}
# Each ellipse leaves room for the bird to lean down without touching a wall.
# Centre (x,z) followed by horizontal radii in metres.
const HEN_RUNS := [Vector4(30.68,100.22,.36,.77),Vector4(31.36,102.36,.38,.57),Vector4(33.7,102.85,.66,.27)]
var hens: Array[Node3D]=[]
var nest: Node3D
var water_fill: Node3D
var litter: Node3D
var pullet: Node3D
var delivery_crate: Node3D
var plumage:=-1
var eggs: Node3D
var seed: Node3D
var time:=0.
var _avoid: Array=[]
var beds: Array[PlotView]=[]
var channels: TerraceChannels
var paddy: PaddyView

func build(world: WorldBuilder) -> void:
	builder=world
	_lane()
	_pond()
	_fields()
	_terrace()
	_stall()
	_grove()
	_herbs()
	_yard()
	flush()
	GameState.state_changed.connect(refresh)
	refresh()

func refresh() -> void:
	for id: String in harvests:
		harvests[id].visible=not VillageFood.spent(id)
	eggs.visible=VillageFood.ready()
	seed.visible=HillFlock.today("fed")
	_refresh_brood()
	delivery_crate.visible=GameState.daily.has("delivered_basket")

func _model(id: String,x: float,z: float,turn:=0.,factor:=1.,hit:=0) -> Node3D:
	var node:=builder.spawn(id,Vector3(x,0,z),turn,hit,self,factor)
	WorldBuilder.rest_on(node,.003)
	if hit:_avoid.append([Vector2(x,z),3.5*factor])
	return node

func _lane() -> void:
	var land:=LakesideLayout.NORTH
	var corner:=land.position
	builder._plane([corner.x,corner.y,land.end.x,land.end.y],WorldBuilder.ground_material("grass"),.001)
	var gravel:=WorldBuilder.ground_material("gravel")
	for road: Array in VillageFood.ROADS:
		var path: Array=[minf(road[0],road[2])-1.62,minf(road[1],road[3])-1.62,maxf(road[0],road[2])+1.62,maxf(road[1],road[3])+1.62]
		_avoid.append(path)
		builder._plane(path,gravel,.005 if road[0]==road[2] else .007)
	for x: float in [-44.,19.7]:
		trail_sign("寨北  ·  荷塘",Vector3(x+1.95,0,-27.65),0.,1.9)
		trail_sign("老街  ·  回家",Vector3(x-1.9,0,-32.55),180.,1.95)
	for row: Array in [[-34.,-29.,178.],[-24.,-29.5,180.],[5.,-30.,180.],[26.,-36.,-90.],
			[-36.,-55.,-90.],[-35.,-72.,-90.],[-36.,-94.,-90.],[10.,-122.,0.],[-12.,-122.,0.],
			[-28.,-122.,0.],[27.,-122.,0.]]:
		var house_id: String=["RV_stilt","RV_garden","RV_granary","Y03_stilt_home"][int(absf(row[0]+row[1]))%4]
		_model(house_id,row[0],row[1],row[2],1.,1)
		var front:=Vector3.BACK.rotated(Vector3.UP,deg_to_rad(row[2]))
		var plant_pos:=Vector3(row[0],0,row[1])+front*4.7+front.cross(Vector3.UP)*2.
		_model("M12d_flower_bush",plant_pos.x,plant_pos.z,row[2],.81)
	for x: float in [-41.4,17.2]:
		for z: float in [-34.,-67.,-89.,-116.]:
			_model("RV_lamppost",x,z,0.,.97,2)
			var light:=OmniLight3D.new()
			light.position=Vector3(x,2.38,z)
			light.omni_range=7.
			light.light_color=Color("ffdb9f")
			light.light_energy=0
			add_child(light)
			builder.lamp_lights.append(light)
	for j in 12:
		for x: float in [-49.1,39.6]:
			var z:=-30.-j*8.95
			var kind: String="palm" if j%3==0 else ("plumeria" if j%2 else "ironwood")
			plant(kind,Vector3(x,-.022,z),j*.83,.72+sin(j)*.15)
			barrier(Vector3(x,1.4,z),Vector3(.61,3.,.61))
	for row: Array in [[-39,-42],[-31.8,-58.1],[-39,-81],[-9.4,-81],[-9,-41],[6,-34],[8,-39.7],[17,-76],
			[-20,-110],[-4,-110],[-4,-94],[27,-88],[28,-102],[37,-58],[37,-83],[34,-126]]:
		var pos:=Vector3(row[0],-.02,row[1])
		plant("plumeria" if int(pos.x)%2 else "palm",pos,pos.z,.71)
		barrier(pos+Vector3.UP*1.6,Vector3(.43,3.2,.43))
		for i in 3:
			plant("orchid",pos+Vector3(.94*sin(i*1.8),0,.94*cos(i*1.8)),1.4*i,.92,42)
	for j in 13:
		plant("bamboo",Vector3(-48+j*6.98,-.014,-131.3+cos(j)*.93),float(j),1.12)

func _pond() -> void:
	var shape:=VillageFood.outline()
	var water:=SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank:=SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=Vector3(VillageFood.POND.x,VillageFood.WATER_Y,VillageFood.POND.y)
	for i in shape.size():
		var p:=shape[i]
		var q:=shape[(i+1)%shape.size()]
		var a:=Vector3(p.x,VillageFood.WATER_Y,p.y)
		var b:=Vector3(q.x,VillageFood.WATER_Y,q.y)
		water.set_uv(Vector2.ZERO)
		water.add_vertex(center)
		water.set_uv(Vector2.RIGHT)
		water.add_vertex(a)
		water.add_vertex(b)
		var shore_a:=center+(a-center)*1.09-Vector3.UP*.071
		var shore_b:=center+(b-center)*1.09-Vector3.UP*.071
		for vertex: Vector3 in [a,shore_a,shore_b,a,shore_b,b]:
			bank.set_uv(Vector2(vertex.x,vertex.z)*.42)
			bank.add_vertex(vertex)
		var delta:=q-p
		barrier((a+b)*.5+Vector3.UP*.75,Vector3(delta.length()+.09,2.,.16),WorldBuilder.L_BLOCK,-rad_to_deg(delta.angle()))
		if p.distance_to(VillageFood.SPOTS.pond_south.stand)<3.8 or p.distance_to(VillageFood.SPOTS.pond_east.stand)<3.8:continue
		if p.distance_to(VillageFood.WEST.stand)<4. or p.distance_to(PondNets.BANK)<6.4:continue
		if i%3==0:rock(shore_a,Vector3(.61,.37,.45),"8f8b71")
		if i%5==1:_model("D11_reeds",shore_a.x,shore_a.z,18.*i,.7)
		if i%7 in [2,3,4]:
			var pad:=center+(a-center)*(.76+.11*sin(i*7.))
			cylinder(pad+Vector3.UP*.013,.32,.024,paint("639c56"))
			if i%7==3:
				for j in 7:
					var petal:=MealModels.part(self,"Petal%d_%d"%[i,j],"round",Vector3(.085,.12,.14),pad+Vector3(.077*sin(j*.898),.076,.077*cos(j*.898)),Color("ffcaca"))
					petal.rotation=Vector3(-.6,j*.898,0)
				cylinder(pad+Vector3.UP*.089,.045,.076,paint("ffdc6b"))
	water.generate_normals()
	bank.generate_normals()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/village_pond.gdshader")
	piece(water.commit(),Vector3.ZERO,mat).name="LotusPond"
	piece(bank.commit(),Vector3.ZERO,WorldBuilder.ground_material("sand")).name="PondBank"
	for id: String in VillageFood.all_spots():
		var at: Vector2=LakesideLayout.spot(id)["float"]
		var bobber:=cylinder(Vector3(at.x,VillageFood.WATER_Y+.086,at.y),.074,.205,paint("ee602f",.15))
		bobber.name="Fishing_marker_"+id
		cylinder(Vector3.UP*.12,.078,.064,paint("fff4dc"),bobber)
		var ring:=TorusMesh.new()
		ring.inner_radius=.48
		ring.outer_radius=.504
		piece(ring,Vector3.DOWN*.07,paint("c0eee9"),bobber)
	trail_sign("西岸  ·  看鱼讯",Vector3(-31.87,0,-64.47),-75,2.15)
	trail_sign("北岸  ·  网箱",Vector3(-15.75,0,-76.3),180.,2.1)
	var nets:=PondNursery.new()
	nets.name="Nursery"
	add_child(nets)
	nets.build(builder)
	trail_sign("南岸  ·  鲫鱼",Vector3(-15.14,0,-47.63),18,1.84)
	trail_sign("东岸  ·  河虾",Vector3(5.12,0,-64.24),78,1.84)
	_model("T02_summer_tree",-23.1,-78.36,62.,1.32,2)
	_model("T02_summer_tree",.2,-46.78,115.,1.19,2)
	_model("T10_weeping_willow",-23.,-46.,0.,.75,2)
	_model("T10_weeping_willow",2.4,-78.,90.,.82,2)
	_model("Y05_shelter",-6.,-45.,-155.,1.,1)
	_avoid.append([-31.,-76.,5.,-48.])

func _fields() -> void:
	# Batches of curved rice leaves and bent seed heads. Paths between paddies stay open.
	var rng:=RandomNumberGenerator.new()
	rng.seed=17290
	var mud:=WorldBuilder.ground_material("sand")
	for field: Vector2 in [Vector2(29,-50),Vector2(29,-72),Vector2(-13,-98),Vector2(9,-62)]:
		var w:=2.5 if field.x==9 else 5.
		var l:=5. if field.x==9 else 7.1
		for side: float in [-1.,1.]:
			var x0:=field.x-w
			var center_z:=field.y+side*l*.54
			if field.x==9: center_z+=side*2.
			var plot:=[x0,center_z-l*.44,field.x+w,center_z+l*.44]
			_avoid.append(plot)
			if field.x==9 and side>0:
				paddy=PaddyView.new()
				add_child(paddy)
				paddy.build(builder)
				continue
			builder._plane(plot,mud,.009)
			for ix in int(w*3.6):
				for iz in int(l*1.54):
					var foot:=Vector3(x0+.23+ix*.55+rng.randf_range(-.06,.06),.01,plot[1]+.25+iz*.55)
					var tip:=foot+Vector3(.13,rng.randf_range(.55,.85),.07)
					stick(foot,tip,.026,"90ad44",.4)
					stick(tip,tip+Vector3(.16,-.12,.05),.064,"edba48",.46)
					for k in 3:
						var angle:=k*TAU/3.+ix
						stick(foot,foot+Vector3(.24*sin(angle),.59,.24*cos(angle)),.066,"92b83c" if k else "aecf4b",.025)
	_model("F04_scarecrow",24.8,-46.,0.,1.,1)
	_model("RV_granary",29.,-41.,-90.,1.,1)
	_model("I08_stone_mill",22.87,-43.,-90.,1.15,2)
	trail_sign("稻场  ·  舂米",Vector3(22.65,0,-41.29),-72,1.87)
	var sacks:=_model("W09_rice_sacks",22.9,-44.04,0.,2.3)
	harvests.harvest_rice=sacks

func _terrace() -> void:
	_avoid.append([6.6,-50.,17.,-42.])
	for i in TerraceGarden.BEDS.size():
		var pv:=PlotView.new()
		add_child(pv)
		pv.position=TerraceGarden.position(i)
		pv.setup(builder,TerraceGarden.BEDS[i],true,1.25)
		beds.append(pv)
	GameState.plots_changed.connect(_refresh_beds)
	trail_sign("荷塘菜园",Vector3(16.67,0,-42.76),67.,1.75)
	_model("D02_rain_barrel",7.05,-48.86,0.,.87,1)
	channels=TerraceChannels.new()
	add_child(channels)
	channels.build(builder)
	for x: float in [9.,12.2,15.4]:
		for k in 3:
			var foot:=Vector3(x+k*.31,.06,-49.54)
			stick(foot,foot+Vector3.UP*.73,.045,"a67738")
			stick(foot+Vector3.UP*.47,foot+Vector3.UP*.47+Vector3.RIGHT*.34,.042,"9c652a")
	flush()

func _stall() -> void:
	var p:=Vector3(FieldOrders.STALL.x,0.,FieldOrders.STALL.y)
	barrier(p+Vector3.UP*.73,Vector3(2.63,1.46,1.14),WorldBuilder.L_SOLID)
	for x in [-1.,1.]:
		for z in [-.42,.42]:
			var base:=p+Vector3(x*1.13,0,z)
			stick(base,base+Vector3.UP*2.34,.073,"88552d")
			for y in [.75,1.95,2.14]:stick(base+Vector3.UP*y,base+Vector3.UP*(y+.06),.094,"d7ac5f")
		for j in 5:
			var beam:=box(p+Vector3(0,2.53-.093*j,x*(.09+j*.171)),Vector3(2.96,.074,.223),"527950" if j%2 else "739552")
			beam.rotation.x=x*.49
		box(p+Vector3(x*1.13,.45,0),Vector3(.12,.66,1.),"a96539")
	box(p+Vector3.UP*.81,Vector3(2.75,.104,1.1),"d09a59")
	box(p+Vector3.UP*.28,Vector3(2.48,.126,1.02),"a45c38")
	var sign:=box(p+Vector3(0,1.885,.55),Vector3(1.267,.376,.072),"794424")
	letters(sign,"收 菜 亭",Vector3(0,0,.042),.0059,"fff3c8")
	for i in 3:
		var tray:=p+Vector3(-.751+i*.743,.91,.032)
		box(tray,Vector3(.66,.103,.74),"864b27")
		for side: int in [-1,1]:
			box(tray+Vector3(0,.074,.351*side),Vector3(.7,.118,.047),"d09549")
			box(tray+Vector3(.33*side,.074,0),Vector3(.052,.118,.717),"b47641")
		if i==1:continue
		for j in 6:
			var at:=tray+Vector3((j%3-1)*.17,.143,(j/3-.5)*.26)
			if i==0:
				var carrot:=MealModels.part(self,"Produce","round",Vector3(.101,.132,.26),at,Color("f18235"))
				carrot.rotation.x=.33
				for k in 3:
					var tip:=at+Vector3(0,.03,-.109)
					stick(tip,tip+Vector3((k-1)*.04,.102,-.06),.018,"659443")
			else:
				MealModels.part(self,"Lime","round",Vector3(.161,.144,.161),at,Color("8ea337" if j%2 else "acd344"))
	delivery_crate=Node3D.new()
	add_child(delivery_crate)
	delivery_crate.name="Delivery"
	delivery_crate.position=p+Vector3.UP*.96
	for i in 3:box(Vector3.UP*(.048+i*.085),Vector3(.552,.083,.553),"cd9b52" if i!=1 else "c27e3d",delivery_crate)
	box(Vector3.UP*.13,Vector3(.066,.277,.566),"73aa4b",delivery_crate)
	box(Vector3.UP*.13,Vector3(.566,.275,.064),"73aa4b",delivery_crate)
	for side: int in [-1,1]:
		MealModels.part(delivery_crate,"Bow"+str(side),"round",Vector3(.166,.092,.077),Vector3(side*.069,.311,0),Color("86ba50")).rotation.z=side*.51

func _refresh_beds() -> void:
	for bed in beds:bed.refresh()

func _grove() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=65412
	for cluster: Vector2 in [Vector2(26,-97),Vector2(-10,-103),Vector2(-33,-46)]:
		for j in 6:
			var p:=cluster+Vector2(4.3*cos(j*1.05),4.3*sin(j*1.05))
			plant("tea",Vector3(p.x,-.05,p.y),j*.64,.65)
	for row in 4:
		for j in 4:
			var x:=-24.5+j*4.15
			var z:=-89.-row*5.85
			if row==0 or j==0 or row==3:
				plant("bamboo",Vector3(x,-.01,z),rng.randf_range(-PI,PI),rng.randf_range(.73,1.08))
				barrier(Vector3(x,1.5,z),Vector3(.85,3.,.85))
			var bx:=6.+j*3.19
			var bz:=-89.45-row*3.8
			_model("Y02_banana",bx,bz,rng.randf_range(0.,360.),1.04,2)
	for j in 6:
		_model("V25_dwarf_lemon",.5+3.1*j,-111.,j*48.,1.68,2)
	trail_sign("香竹筒",Vector3(-31.,0,-87.66),26.,1.42)
	trail_sign("芭蕉叶",Vector3(10.,0,-87.8),0.,1.42)
	trail_sign("青柠园",Vector3(-1.6,0,-111.),154.,1.42)
	var tubes:=Node3D.new()
	tubes.name="FreshBamboo"
	add_child(tubes)
	for i in 5:
		var foot:=Vector3(-29.5+i*.25,.01,-88.2+sin(i)*.17)
		var h:=.54+.12*cos(i)
		cylinder(foot+Vector3.UP*h*.5,.113,h,paint("7d9b46"),tubes)
		cylinder(foot+Vector3.UP*h,.106,.018,paint("f2d88a"),tubes)
		cylinder(foot+Vector3.UP*(h+.014),.082,.012,paint("665533"),tubes)
		cylinder(foot+Vector3.UP*.16,.124,.036,paint("c0c95a"),tubes)
	harvests.harvest_bamboo=tubes
	harvests.harvest_leaf=_model("N18_harvest_basket",12.,-88.,8.,1.43)
	harvests.harvest_lime=_model("N18_harvest_basket",.54,-110.31,127.,1.13)
	var ground:=GrassField.new()
	ground.name="FieldMargins"
	add_child(ground)
	var lawn:=[[-51.,-134.,41.5,-25.41]]
	ground.lawn(lawn,_avoid,"lawn",2.7,4302,.002)
	ground.scatter(lawn,.092,_avoid,GrassField.MIX_FLOWERS,Vector2(.21,.41),811,.002)


func _herbs() -> void:
	for id: String in ["harvest_mint","harvest_grass"]:
		var pos: Vector2=VillageFood.PATCHES[id][1]
		var bed:=Vector3(pos.x,.012,pos.y)
		var mint:=id=="harvest_mint"
		cylinder(bed+Vector3.UP*.14,.2,.28,paint("b9653b"),null,1.42)
		cylinder(bed+Vector3.UP*.276,.301,.062,paint("e59359"))
		cylinder(bed+Vector3.UP*.31,.27,.022,paint("624731"))
		var tips:=Node3D.new()
		tips.name="Mint" if mint else "Lemongrass"
		add_child(tips)
		for i in 14:
			var angle:=i*2.4
			var dir:=Vector3(sin(angle),0,cos(angle))
			var base:=bed+dir*(.07+.105*absf(sin(i)))+Vector3.UP*.31
			var h:=.22+.081*sin(i*4.4) if mint else .46+.17*sin(i*2.65)
			stick(base,base+Vector3.UP*.09,.019,"9abc4c",.8)
			if mint:
				cylinder(base+Vector3.UP*h*.5,.01,h,paint("569742"),tips,.58)
				for k in 5:
					var leaf:=MealModels.part(tips,"Leaf%d_%d"%[i,k],"round",Vector3(.087,.024,.147),base+dir*.047*(-1 if k%2 else 1)+Vector3.UP*(.1+.25*k*(h-.1)),Color("58af4c" if k%2 else "8dcc58"))
					leaf.rotation=Vector3(.52 if k%2 else -.52,angle,0)
			else:
				var blade:=MealModels.part(tips,"Blade%d"%i,"round",Vector3(.051,h,.025),base+dir*.082+Vector3.UP*(h*.52+.05),Color("72a43b" if i%2 else "b4ca49"))
				blade.rotation=Vector3(.44,angle,0)
		harvests[id]=tips

func _yard() -> void:
	var pen:=CloudTrail.at(32.12,101.28)
	var house:=builder.spawn("RV_shed",pen+Vector3(1.42,0,-.85),-37,1,self,.82)
	WorldBuilder.rest_on(house,pen.y)
	for side: float in [-1.,1.]:
		builder.mountain.forest.fence(Vector2(29.6,101.24+side*2.51),Vector2(35.,101.24+side*2.51),.79,1.9)
	builder.mountain.forest.fence(Vector2(35,98.73),Vector2(35,103.75),.79,1.9)
	builder.mountain.forest.fence(Vector2(29.6,98.73),Vector2(29.6,103.75),.79,1.9)
	builder.mountain.forest.flush()
	trail_sign("山腰  ·  鸡舍",CloudTrail.at(28.69,100.16),-66.,1.9)
	eggs=Node3D.new()
	eggs.name="Eggs"
	add_child(eggs)
	seed=Node3D.new()
	seed.name="Feed"
	add_child(seed)
	var bowl:=CloudTrail.at(30.1,103.)
	cylinder(bowl+Vector3.UP*.12,.21,.24,paint("b46832"),null,1.48)
	cylinder(bowl+Vector3.UP*.236,.28,.021,paint("754025"))
	for i in 3:
		MealModels.part(eggs,"Egg%d"%i,"round",Vector3(.13,.17,.13),bowl+Vector3((i-1)*.14,.31,.044 if i%2 else -.06),Color("fff0d1"))
	for i in 19:
		var grain:=Vector3(cos(i*2.4),0,sin(i*2.4))*.053*sqrt(i)
		MealModels.part(seed,"Grain%d"%i,"round",Vector3(.075,.057,.05),bowl+grain+Vector3.UP*.269,Color("eebe62"))
	for i in HEN_RUNS.size():
		var hen:=_hen(i)
		var path: Vector4=HEN_RUNS[i]
		hen.position=CloudTrail.at(path.x,path.y)
		hens.append(hen)
	_brood()

func _brood() -> void:
	var base:=CloudTrail.at(30.11,101.96)
	cylinder(base+Vector3.UP*.145,.235,.29,paint("885733"),null,1.21)
	cylinder(base+Vector3.UP*.288,.246,.023,paint("513731"))
	water_fill=cylinder(base+Vector3.UP*.305,.253,.015,paint("74cfda"))
	nest=Node3D.new()
	nest.name="Nest"
	add_child(nest)
	nest.position=CloudTrail.at(32.42,102.34)
	cylinder(Vector3.UP*.064,.21,.126,paint("cb9141"),nest,1.34)
	for i in 15:
		var a:=TAU*i/15.
		var straw:=box(Vector3(.215*sin(a),.126+.025*(i%2),.215*cos(a)),Vector3(.161,.053,.048),"f0c065" if i%2 else "be752d",nest)
		straw.rotation=Vector3(.17,a,.13)
	MealModels.part(nest,"Egg","round",Vector3(.22,.295,.22),Vector3(0,.258,0),Color("fff1d2"))
	var crate:=CloudTrail.at(29.97,99.25)
	for i in 3:
		box(crate+Vector3.UP*(.089+.147*i),Vector3(.631,.135,.65),"ab6535" if i!=1 else "99552c")
	litter=MealModels.part(self,"Compost","round",Vector3(.563,.164,.57),crate+Vector3.UP*.448,Color("63432c"))

func _refresh_brood() -> void:
	nest.visible=HillFlock.age()==0
	water_fill.visible=HillFlock.today("water")
	litter.visible=HillFlock.read().has("compost_at")
	var coat:=int(HillFlock.read().get("chick",0))
	if HillFlock.age()<1:
		if is_instance_valid(pullet):pullet.visible=false
		return
	if plumage!=coat or not is_instance_valid(pullet):
		if is_instance_valid(pullet):pullet.queue_free()
		plumage=clampi(coat,0,2)
		pullet=_hen(3,Color(["ffcf50","945232","fffaed"][plumage]))
		pullet.name="Pullet"
		pullet.position=CloudTrail.at(32.42,102.34)
	pullet.visible=true
	var adult:=HillFlock.age()==2
	pullet.scale=Vector3.ONE*(1. if adult else .58)
	var neck:=pullet.get_node("Neck")
	neck.get_node("Wattle").visible=adult
	neck.scale=Vector3.ONE*(1. if adult else 1.24)
	for k in 3:
		neck.get_node("Comb%d"%k).visible=adult
		pullet.get_node("Tail%d"%k).visible=adult

func _hen(i: int,coat:=Color.WHITE) -> Node3D:
	var bird:=Node3D.new()
	bird.name="Hen%d"%i
	add_child(bird)
	var feather:=Color(["fff1d7","f6b65f","bf653a"][i]) if i<3 else coat
	var red:=Color("dd3422")
	var amber:=Color("ffb52c")
	MealModels.part(bird,"Body","round",Vector3(.35,.36,.52),Vector3(0,.305,0),feather)
	var neck:=Node3D.new()
	neck.name="Neck"
	bird.add_child(neck)
	neck.position=Vector3(0,.344,.155)
	MealModels.part(neck,"Hackles","round",Vector3(.227,.306,.212),Vector3(0,.075,.029),feather)
	MealModels.part(neck,"Head","round",Vector3(.217,.212,.23),Vector3(0,.201,.068),feather)
	var beak:=cylinder(Vector3(0,.176,.20),.044,.096,paint("ffac28"),neck,.027)
	beak.rotation.x=PI*.5
	MealModels.part(neck,"Wattle","round",Vector3(.064,.098,.06),Vector3(0,.113,.158),red)
	for k in 3:
		MealModels.part(neck,"Comb%d"%k,"round",Vector3(.045,.105-k*.011,.082),Vector3(0,.309,.123-k*.063),red)
		var plume:=MealModels.part(bird,"Tail%d"%k,"round",Vector3(.083,.26,.114),Vector3(.055*(k-1),.428,-.224),Color("344239") if i else feather)
		plume.rotation.x=-.61-.24*k
	for side: int in [-1,1]:
		MealModels.part(neck,"Eye%d"%side,"round",Vector3(.039,.044,.044),Vector3(.087*side,.214,.112),Color("291b16"))
		MealModels.part(neck,"Gleam%d"%side,"round",Vector3(.012,.013,.013),Vector3(.104*side,.221,.123),Color.WHITE)
		var wing:=MealModels.part(bird,"Wing%d"%side,"round",Vector3(.076,.208,.316),Vector3(.151*side,.297,-.033),feather.darkened(.13))
		wing.rotation.x=-.32
		var leg:=Node3D.new()
		leg.name="Foot%d"%side
		leg.position=Vector3(.072*side,0,0)
		bird.add_child(leg)
		MealModels.part(leg,"Leg","disk",Vector3(.024,.203,.024),Vector3(0,.112,0),amber)
		for k in 3:
			MealModels.part(leg,"Toe%d"%k,"round",Vector3(.021,.02,.104),Vector3((k-1)*.023,.012,.032),amber).rotation.y=(k-1)*.42
	for part: MeshInstance3D in WorldBuilder.find_meshes(bird):part.visibility_range_end=41
	return bird

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(Vector3(32,3,101))>42.*42.:return
	time+=dt
	var chick:=is_instance_valid(pullet) and pullet.visible
	for i in hens.size()+int(chick):
		var hen:=hens[i] if i<hens.size() else pullet
		var t:=time*(1.32 if i==3 and HillFlock.age()==1 else .72)+i*2.12
		var path: Vector4=HEN_RUNS[i] if i<hens.size() else Vector4(32.42,102.47,.14,.21)
		var walking:=absf(cos(t))>.45
		hen.position=Vector3(path.x+path.z*cos(t),hen.position.y,path.y+path.w*sin(t))
		hen.rotation.y=atan2(-path.z*sin(t),path.w*cos(t))
		hen.get_node("Neck").rotation.x=.15+(.07*sin(t*10.) if walking else 1.09+.64*sin(t*11.))
		for side: int in [-1,1]:
			var leg: Node3D=hen.get_node("Foot%d"%side)
			leg.position.z=.066*side*sin(t*14.) if walking else 0.
			leg.position.y=.047*maxf(0.,side*cos(t*14.)) if walking else 0.
