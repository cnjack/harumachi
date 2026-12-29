class_name VillageOrchard
extends TrailArt
## North of the original shop row. The same coordinates drive signs, collision,
## the map, interaction prompts, angling and native screenshot views.
var pond_water: ShaderMaterial
var harvests: Dictionary={}
# Each ellipse leaves room for the bird to lean down without touching a wall.
# Centre (x,z) followed by horizontal radii in metres.
const HEN_RUNS := [Vector4(30.68,100.22,.36,.77),Vector4(31.36,102.36,.38,.57),Vector4(33.7,102.85,.66,.27)]
var hens: Array[Node3D]=[]
var whistle: FlockCall
var returning:=false
var nest: Node3D
var water_fill: Node3D
var litter: Node3D
var pullet: FieldAnimal
var delivery_crate: Node3D
const FEED:=Vector2(30.1,103.)
const WATER:=Vector2(30.11,101.96)
const CRADLE:=Vector2(29.6,102.87)
var eggs: MeshInstance3D
var collecting:=false
var feeding:=0.
var drink_time:=false
var meal_day:=-1
var _gait:=[0.,1.6,3.,4.4]
var feed_point:=Vector3.ZERO
var seed: Node3D
var time:=0.
var _avoid: Array=[]
var beds: Array[PlotView]=[]
var channels: TerraceChannels
var paddy: PaddyView
var grain_rows:=Node3D.new()
var north: NorthFarm

func build(world: WorldBuilder) -> void:
	builder=world
	_lane()
	_pond()
	_fields()
	_terrace()
	_stall()
	north=NorthFarm.new()
	add_child(north)
	north.build(self)
	_grove()
	_herbs()
	_yard()
	flush()
	GameState.state_changed.connect(refresh)
	refresh()

func refresh() -> void:
	grain_rows.visible=VillageTeam.stage()>=1
	for id: String in harvests:
		harvests[id].visible=not VillageFood.spent(id)
	if not collecting:
		eggs.visible=VillageFood.ready()
		if eggs.visible:
			var count:=int(HillFlock.basket().get("egg",0))
			for i in eggs.get_child_count():eggs.get_child(i).visible=i<count
	seed.visible=HillFlock.today("fed")
	_refresh_brood()
	delivery_crate.visible=GameState.daily.has("delivered_basket") or GameState.daily.has("fresh_stall")

func _model(id: String,x: float,z: float,turn:=0.,factor:=1.,hit:=0) -> Node3D:
	var node:=builder.spawn(id,Vector3(x,0,z),turn,hit,self,factor)
	WorldBuilder.rest_on(node,.003)
	if hit:_avoid.append([Vector2(x,z),3.5*factor])
	return node

func _lane() -> void:
	var land:=LakesideLayout.NORTH
	var corner:=land.position
	builder._plane([corner.x,corner.y,land.end.x,land.end.y],WorldBuilder.ground_material("grass"),.001)
	var gravel:=WorldBuilder.verge(WorldBuilder.ground_material("gravel"),.64,.76)
	gravel.set_shader_parameter("tint",Color("e5d4bb"))
	var roads: Array=[]
	for road: Array in VillageFood.ROADS:
		var path: Array=[minf(road[0],road[2])-1.62,minf(road[1],road[3])-1.62,maxf(road[0],road[2])+1.62,maxf(road[1],road[3])+1.62]
		_avoid.append(path)
		roads.append(path)
	for i in roads.size():
		var mat:=WorldBuilder.path_material(gravel,roads[i],roads)
		var road: Array=VillageFood.ROADS[i]
		var patch:=builder._plane(roads[i],mat,(.005 if road[0]==road[2] else .008)+.00016*(i%7))
		patch.name="VillagePath%d"%i
	for x: float in [-44.,19.7]:
		var word: String="← 荷塘" if x>0 else "荷塘 →"
		var turn:=trail_sign(word,Vector3(x-signf(x)*2.51,.005,-32.48),0.,1.34)
		route_back(turn,"老街",.304)
		route_back(turn,"回家",-.304)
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
	for row: Array in [[-39,-42],[-31.8,-58.1],[-39,-81],[-9.4,-81],[-9,-41],[6,-34],[4,-40.42],[17,-76],
			[-20,-110],[-4,-110],[-4,-94],[27,-88],[28,-102],[37,-58],[37,-83],[34,-126]]:
		var pos:=Vector3(row[0],-.02,row[1])
		plant("plumeria" if int(pos.x)%2 else "palm",pos,pos.z,.71)
		barrier(pos+Vector3.UP*1.6,Vector3(.43,3.2,.43))
		for i in 3:
			plant("orchid",pos+Vector3(.94*sin(i*1.8),0,.94*cos(i*1.8)),1.4*i,.92,42)
	for j in 13:
		if j in [1,10]:continue
		var base:=Vector3(-48+j*6.98,-.014,-131.3+cos(j)*.93)
		plant("bamboo",base,float(j),1.12)
		barrier(base+Vector3.UP*1.5,Vector3(.86,3.,.86))

func _pond() -> void:
	var shape:=VillageFood.outline()
	var water:=SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank:=SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=Vector3(VillageFood.POND.x,VillageFood.WATER_Y,VillageFood.POND.y)
	# Clear the approach paths (up to 7 mm), stay below the net schools.
	var floor_center:=Vector3(center.x,.011,center.z)
	var inner:=Vector2(-VillageFood.RADII.y,0)
	var outer:=Vector2(.16*VillageFood.RADII.y,0)
	for i in shape.size():
		var p:=shape[i]
		var q:=shape[(i+1)%shape.size()]
		var a:=Vector3(p.x,VillageFood.WATER_Y,p.y)
		var b:=Vector3(q.x,VillageFood.WATER_Y,q.y)
		# The shore and floor share one signed radial coordinate. Keep the
		# water perimeter and all collision segments on the original outline.
		water.set_uv(inner)
		water.add_vertex(center)
		water.set_uv(Vector2.ZERO)
		water.add_vertex(a)
		water.add_vertex(b)
		var foot_a:=Vector3(a.x,floor_center.y,a.z)
		var foot_b:=Vector3(b.x,floor_center.y,b.z)
		var shore_a:=floor_center+(foot_a-floor_center)*1.16
		var shore_b:=floor_center+(foot_b-floor_center)*1.16
		bank.set_uv(inner)
		bank.add_vertex(floor_center)
		bank.set_uv(Vector2.ZERO)
		bank.add_vertex(foot_a)
		bank.add_vertex(foot_b)
		for vertex: Vector3 in [foot_a,shore_a,shore_b,foot_a,shore_b,foot_b]:
			bank.set_uv(Vector2.ZERO if vertex==foot_a or vertex==foot_b else outer)
			bank.add_vertex(vertex)
		var delta:=q-p
		barrier((a+b)*.5+Vector3.UP*.75,Vector3(delta.length()+.09,2.,.16),WorldBuilder.L_BLOCK,-rad_to_deg(delta.angle()))
		if p.distance_to(VillageFood.SPOTS.pond_south.stand)<3.8 or p.distance_to(VillageFood.SPOTS.pond_east.stand)<3.8:continue
		if p.distance_to(VillageFood.WEST.stand)<4. or p.distance_to(PondNets.BANK)<6.4:continue
		var rim:=foot_a.lerp(shore_a,.26+.23*sin(i*4.1))
		if i%3==0:
			rock(rim,Vector3(.61,.37,.45)*(1.+.37*sin(i*2.7)),"8f8b71")
			rock(rim.lerp(foot_b,.59),Vector3(.26,.18,.27),"8f8b71")
		if i%5==1:_model("D11_reeds",rim.x,rim.z,18.*i,.7)
		if i%7 in [0,1,4]:
			for j in 4:
				var root:=rim.lerp(foot_b,.19*j)+Vector3(.23*sin(i+j),-.015,.18*cos(i-j))
				var size:=.55+.3*cos(i*2.1+j)
				repeat_model("grass",Transform3D(Basis(Vector3.UP,i+j*.67).scaled(Vector3.ONE*size),root),48)
		if i%7 in [2,3,4]:
			var pad:=center+(a-center)*(.76+.11*sin(i*7.))
			_lotus(pad,i,i%7==3)
	# Keep the near-bank groups to either side of the casting lane.
	_lotus(center+Vector3(1.87,0,10.29),94,true)
	_lotus(center+Vector3(2.55,0,10.1),95,false)
	_lotus(center+Vector3(-1.36,0,9.65),96,true)
	water.generate_normals()
	bank.generate_normals()
	pond_water=LakesideMaterials.water(preload("res://shaders/village_pond.gdshader"))
	var west: Vector2=PondNets.CENTRES[0]
	var east: Vector2=PondNets.CENTRES[1]
	pond_water.set_shader_parameter("pens",Vector4(west.x,west.y,east.x,east.y))
	var surface:=piece(water.commit(),Vector3.ZERO,pond_water)
	surface.name="LotusPond"
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bed:=ShaderMaterial.new()
	bed.shader=preload("res://shaders/pond_bed.gdshader")
	bed.set_shader_parameter("shore_sand",LakesideMaterials.SAND)
	var sand:=piece(bank.commit(),Vector3.ZERO,bed)
	sand.name="PondBank"
	sand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for id: String in VillageFood.all_spots():
		var at: Vector2=LakesideLayout.spot(id)["float"]
		var bobber:=FieldProps.float_at(self,Vector3(at.x,VillageFood.WATER_Y,at.y))
		bobber.name="Fishing_marker_"+id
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

func _lotus(pad: Vector3,index: int,flower: bool) -> void:
	var size:=.28+.065*sin(index*2.3)
	var leaf:=FieldProps.item(self,"leaf",pad+Vector3.UP*.098*size,size,53.)
	leaf.set_meta("support_surface",NodePath("../LotusPond"))
	leaf.rotation.y=index*2.572
	leaf.scale.y*=.52
	if flower:
		var from_centre:=Vector3(pad.x-VillageFood.POND.x,0,pad.z-VillageFood.POND.y)
		var gap:=from_centre.normalized().cross(Vector3.UP)*(.465 if index!=96 else -.461)
		var stem:=FieldProps.item(self,"lotus",pad+gap,size*.57,53.)
		stem.name="PondBloom%d"%index
		stem.rotation=Vector3(.1*cos(index),index*2.34,.18*sin(index))
		stem.scale.y=maxf(stem.scale.y,.158)
		stem.position.y=stem.scale.y*.932

func _fields() -> void:
	# Batches of curved rice leaves and bent seed heads. Paths between paddies stay open.
	var rng:=RandomNumberGenerator.new()
	rng.seed=17290
	grain_rows.name="RiceHills"
	add_child(grain_rows)
	var mud:=WorldBuilder.verge(WorldBuilder.ground_material("gravel"),.64,.68)
	mud.set_shader_parameter("tint",Color("b79474"))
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
			var feet: Array[Vector3]=[]
			for ix in int(w*2.8):
				for iz in int(l*1.16):
					var x:=x0+.47+ix*.695+rng.randf_range(-.095,.095)
					var z: float=plot[1]+.48+iz*.743+rng.randf_range(-.098,.098)
					feet.append(Vector3(x,.006,z))
			CropPlant.rice(grain_rows,feet,rng)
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
		pv.setup(builder,TerraceGarden.BEDS[i],true,1.032)
		beds.append(pv)
	GameState.plots_changed.connect(_refresh_beds)
	trail_sign("荷塘菜园",Vector3(16.67,0,-42.76),67.,1.75)
	_model("D02_rain_barrel",7.05,-48.86,0.,.87,1)
	channels=TerraceChannels.new()
	add_child(channels)
	channels.build(builder)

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
			barrier(Vector3(p.x,.5,p.y),Vector3(.52,1.,.52),WorldBuilder.L_BLOCK)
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
	var lawn:=[[-51.,-194.,41.5,-25.41]]
	ground.lawn(lawn,_avoid,"lawn",2.7,4302,.002)
	# The low grass between furrows is shorter than the orchard, with
	# just the tips spilling onto the outer soil. Keep irrigation and feet clear.
	var rows: Array=[]
	for i in TerraceGarden.BEDS.size():
		var bed:=TerraceGarden.position(i)
		rows.append([bed.x-1.,bed.z-1.12,bed.x+1.,bed.z+1.])
	ground.lawn([[7.04,-49.07,16.41,-42.48]],rows,"plaza",7.2,1829,.002)
	ground.lawn([[16.54,-70.,24.,-36.1]],_avoid,"plaza",4.2,1421,.002)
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
	seed=Node3D.new()
	seed.name="Feed"
	add_child(seed)
	var bowl:=CloudTrail.at(FEED.x,FEED.y)
	field_supply("feed_basin",bowl,Vector3(.629,.216,.629))
	# The wicker cradle sits on the upper bamboo rail. Keep the food bowl
	# separate from tomorrow's collection, including under a full inventory.
	eggs=FieldProps.item(self,"basket",CloudTrail.at(CRADLE.x,CRADLE.y,.831),.177)
	eggs.rotation.y=PI*.5
	# Fit each shell to the inside of this basket. The two woven leaves
	# lift the eggs on the far side slightly above the plain wicker floor.
	var cradle: Array[Vector3]=[Vector3(-.05,-.0759,.046),Vector3(.067,-.0705,.046),
		Vector3(-.049,-.0773,-.045),Vector3(.068,-.0724,-.046)]
	var tilt: Array[Vector3]=[Vector3(1.03,.72,.25),Vector3(1.31,-.39,-.32),
		Vector3(-1.08,.44,-.53),Vector3(-1.24,-.75,.03)]
	for i in cradle.size():
		var shell:=FieldProps.item(eggs,"egg")
		var pose:=Basis.from_euler(tilt[i]).scaled(Vector3.ONE*.042)
		shell.transform=eggs.transform.affine_inverse()*Transform3D(pose,eggs.position+cradle[i])
	# The flat underside rests on the inner floor, 27 mm above the base.
	var ration:=FieldProps.item(seed,"mash",bowl+Vector3.UP*.102)
	ration.scale=Vector3(.258,.193,.258)
	for i in HEN_RUNS.size():
		var hen:=_hen(i)
		var path: Vector4=HEN_RUNS[i]
		hen.position=CloudTrail.at(path.x,path.y)
		hens.append(hen)
	_brood()

func _brood() -> void:
	var base:=CloudTrail.at(WATER.x,WATER.y)
	field_supply("feed_basin",base,Vector3(.61,.235,.61))
	var reflection:=paint("6cc5ca",.046).duplicate() as StandardMaterial3D
	reflection.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	reflection.albedo_color=Color(.36,.76,.82,.66)
	reflection.roughness=.21
	water_fill=cylinder(base+Vector3.UP*.167,.253,.008,reflection)
	nest=field_supply("hen_nest",CloudTrail.at(32.42,102.34),Vector3(.526,.242,.526))
	nest.name="Nest"
	var crate:=CloudTrail.at(29.97,99.25)
	field_supply("compost",crate,Vector3(.641,.458,.635))
	litter=MealModels.part(self,"Compost","round",Vector3(.554,.164,.555),crate+Vector3.UP*.396,Color("63432c"))

func _refresh_brood() -> void:
	nest.visible=HillFlock.age()==0
	water_fill.visible=HillFlock.today("water")
	water_fill.position.y=CloudTrail.height_at(WATER.x,WATER.y)+.167
	litter.visible=HillFlock.read().has("compost_at")
	var coat:=int(HillFlock.read().get("chick",0))
	if HillFlock.age()<1:
		if is_instance_valid(pullet):pullet.visible=false
		return
	if not is_instance_valid(pullet):
		pullet=FieldAnimal.new()
		pullet.name="Pullet"
		add_child(pullet)
		pullet.position=CloudTrail.at(32.42,102.34)
	pullet.visible=true
	var adult:=HillFlock.age()==2
	var plumage:=clampi(coat,0,2)
	var kind: String=["hen_longan","hen_bean","hen_rice"][plumage] if adult else "chick"
	pullet.dress(builder,kind,FieldAnimal.PLUMAGE[plumage])
	pullet.scale=Vector3.ONE*(1. if adult else .52)

func _hen(i: int) -> FieldAnimal:
	var bird:=FieldAnimal.new()
	bird.name="Hen%d"%i
	add_child(bird)
	bird.dress(builder,FieldAnimal.HENS[i])
	return bird

func call_to_basin(drink: bool) -> void:
	drink_time=drink
	meal_day=GameState.day
	var place:=WATER if drink else FEED
	feed_point=CloudTrail.at(place.x,place.y)
	feeding=5.6

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(Vector3(32,3,101))>42.*42.:return
	time+=dt
	feeding=0. if whistle or meal_day!=GameState.day else maxf(feeding-dt,0.)
	var chick:=is_instance_valid(pullet) and pullet.visible
	var catching_up:=false
	for i in hens.size()+int(chick):
		var hen:=hens[i] if i<hens.size() else pullet
		var t:=time*(1.32 if i==3 and HillFlock.age()==1 else .72)+i*2.12
		var path: Vector4=HEN_RUNS[i] if i<hens.size() else Vector4(32.42,102.47,.14,.21)
		# Ease to a stop before pecking. Footfall phase follows real travel.
		var step_time:=t+.5*sin(2.*t)
		var start:=hen.position
		var walking:=absf(cos(t))>.38
		var dest:=Vector3(path.x+path.z*cos(step_time),hen.position.y,path.y+path.w*sin(step_time))
		var facing:=atan2(-path.z*sin(step_time),path.w*cos(step_time))
		var watching:=whistle!=null and i<whistle.count
		var alert:=watching and whistle.lit==i
		if watching:
			var places: Array=[Vector2(30.85,100.22),Vector2(31.26,102.23),Vector2(33.68,102.82),Vector2(32.53,101.73)]
			if whistle.phase==FlockCall.Phase.HOME:
				places=[Vector2(30.76,101.29),Vector2(31.05,102.12),Vector2(32.22,103.03),Vector2(31.55,102.84)]
			dest=Vector3(places[i].x,hen.position.y,places[i].y)
			facing=atan2(29.6-hen.position.x,104.1-hen.position.z)
		var eating:=feeding>0. and i<hens.size()
		if eating:
			# Approach from the inside, with the third bird waiting its turn.
			# Chicken 0 starts north of the water dish, so skirt it on the right.
			var places: Array[Vector2]=[Vector2(.338,-.349),Vector2(.36,.264)]
			if i==2:
				# Wait east of the chick's patrol. Crossing the nest on the
				# way back put the adult and the fourth bird in the same spot.
				dest=Vector3(33.102,hen.position.y,103.028)
			else:
				var offset:=places[i]*(1.057 if drink_time else 1.)
				dest=feed_point+Vector3(offset.x,0,offset.y)
			if i==0 and not drink_time and hen.position.z<102.21:
				dest.x=maxf(dest.x,30.75)
			facing=atan2(feed_point.x-hen.position.x,feed_point.z-hen.position.z)
		if watching or returning or eating:
			if i==0 and not eating and hen.position.z>101.76 and dest.z<101.65 and hen.position.x<30.71:
				dest=Vector3(30.765,hen.position.y,hen.position.z-.064)
			walking=hen.position.distance_to(dest)>.04
			if walking:facing=atan2(dest.x-hen.position.x,dest.z-hen.position.z)
			hen.position=hen.position.move_toward(dest,dt*(.92 if eating else 1.55))
			hen.rotation.y=lerp_angle(hen.rotation.y,facing,1.-exp(-dt*9.))
			if not hen.position.is_equal_approx(dest):catching_up=true
		else:
			hen.position=dest
			hen.rotation.y=facing
		var bend:=.11+(.07*sin(t*10.) if walking else .934+.44*sin(t*11.))
		if eating:
			# Beak heights at the rim were measured separately on both
			# head meshes. Stop above the water or grain, not under the pot.
			var dip: float=(.634 if drink_time else .826)+i*.193
			bend=.16+.065*sin(time*11.) if walking else (dip-.29+.29*sin(time*7.+i*1.5) if i<2 else .19+.12*sin(time*4.))
			catching_up=true
		if watching:bend=(-.32+.13*sin(time*23.)) if alert else (.39+sin(t*6.)*.18)
		var metres:=hen.position.distance_to(start)
		_gait[i]=fmod(_gait[i]+metres/(.046*hen.scale.y),TAU)
		(hen as FieldAnimal).bird_pose(bend,.075*sin(t*4.) if eating else .21*sin(t*4.),_gait[i],walking,dt)
	returning=whistle!=null or catching_up
