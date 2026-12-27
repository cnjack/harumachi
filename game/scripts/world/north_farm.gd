class_name NorthFarm
extends Node3D
## The north path is continuous with the village terrain. All visible
## objects are imported Rodin assets shared with the fields and hillside.
var owner_yard: VillageOrchard
var beds: Dictionary={}
var interaction_bodies: Dictionary={}
var flocks: Array[FieldAnimal]=[]
var drinker: MeshInstance3D
var steps: Array[float]=[]
var grain: MeshInstance3D
var basket: Node3D
var clock:=0.

func _place(key: String,foot: Vector3,size: Vector3,yaw: float,solid:=true) -> MeshInstance3D:
	var part:=FieldProps.item(self,"CL_"+key,foot,1.,62.)
	var box:=part.get_aabb()
	part.scale=size/box.size
	part.rotation.y=yaw
	var pivot:=box.get_center()
	pivot.y=box.position.y
	part.position=foot-part.basis*pivot
	if solid:
		var body:=owner_yard.barrier(foot+Vector3.UP*size.y*.48,size*.93,WorldBuilder.L_SOLID,rad_to_deg(yaw))
		if key=="desk":interaction_bodies["team_desk"]=body
	return part

func build(yard: VillageOrchard) -> void:
	name="NorthFarm"
	owner_yard=yard
	yard._model("RV_granary",12.31,-28.78,180.,.785,1)
	_place("desk",Vector3(12.4,.003,-31.48),Vector3(2.04,1.21,1.082),PI)
	yard._avoid.append([10.3,-32.49,13.95,-30.16])
	yard.trail_sign("村队办事处",Vector3(10.27,.004,-31.62),144.,1.48)
	yard._avoid.append([2.75,-153.98,14.7,-145.32])
	for i in VillageTeam.ROWS*VillageTeam.COLUMNS:
		var patch:=PlotView.new()
		add_child(patch)
		patch.position=VillageTeam.at(i)
		patch.setup(yard.builder,"team%d"%i,true,.98)
		beds[patch.pid]=patch
	var pump:=yard._model("F02_hand_pump",VillageTeam.PUMP.x,VillageTeam.PUMP.y,-63.,1.,1)
	# The pump's handle overhangs both sides of its base. Its collision
	# box must stop walking, while the use ray must still reach the lever.
	if pump:
		for body in pump.get_children():
			if body is StaticBody3D:
				interaction_bodies["team_pump"]=body
				break
	yard._model("RV_shed",15.4,-157.2,11.,.928,1)
	yard._model("D01_wheelbarrow",15.97,-153.,14.,.91,1)
	yard._model("F04_scarecrow",2.27,-148.64,27.,1.,2)
	yard._model("W09_rice_sacks",14.3,-154.89,30.,.88)
	yard.trail_sign("北坡新田",Vector3(16.93,0,-145.51),63.,1.54)
	_place("house",Vector3(11.8,.001,-183.27),Vector3(3.65,2.77,3.33),.26)
	yard._avoid.append([9.1,-185.72,14.77,-181.1])
	yard._model("W09_rice_sacks",9.76,-181.44,-22.,.93)
	yard._model("N19_burlap_sacks",14.46,-181.36,31.,.98)
	yard.trail_sign("溪谷牧场",Vector3(16.48,0,-174.89),51.,1.54)
	drinker=_place("drinker",Vector3(15.96,.004,-176.66),Vector3(.546,.495,.555),0.,false)
	yard._avoid.append([15.2,-179.48,16.6,-176.17])
	yard.field_supply("feed_basin",Vector3(15.92,.005,-177.64),Vector3(.871,.264,.705))
	grain=FieldProps.item(self,"mash",Vector3(15.92,.139,-177.64))
	grain.scale=Vector3(.341,.227,.287)
	basket=yard.field_supply("hen_nest",Vector3(15.68,.006,-179.04),Vector3(.77,.44,.81))
	for i in VillageTeam.MAX_BIRDS:
		var chicken:=FieldAnimal.new()
		chicken.name="Bird%d"%i
		add_child(chicken)
		flocks.append(chicken)
		steps.append(i*1.78)
	_landscape()
	GameState.plots_changed.connect(refresh_plots)
	GameState.state_changed.connect(refresh)
	refresh()

func _landscape() -> void:
	var yard:=owner_yard
	for station: Array in [[-32.,-150.,89.],[-21.,-139.,174.],[-8.,-141.,181.],[31.,-157.,-54.],
			[-28.,-177.,35.],[-36.,-186.,14.],[-10.,-181.,0.],[29.,-184.,-37.]]:
		yard._model("RV_stilt" if station[2]>15 else "RV_garden",station[0],station[1],station[2],1.,1)
	var rng:=RandomNumberGenerator.new()
	rng.seed=36519
	for cluster: Vector2 in [Vector2(-33,-161),Vector2(-19,-152),Vector2(32,-141),
			Vector2(-11,-164),Vector2(-31,-190),Vector2(28,-167),Vector2(-1,-184)]:
		for row in 3:
			for col in 5:
				var point:=Vector3(cluster.x+2.56*(col-2),-.024,cluster.y+2.84*(row-1))
				yard.plant("tea",point,rng.randf()*TAU,rng.randf_range(.54,.93),68)
				if col==4:yard.plant("plumeria",point,rng.randf()*TAU,.86)
	for side: float in [-49.25,38.53]:
		for i in 12:
			var at:=Vector3(side+rng.randf_range(-1.,1.),-.04,-135.-5.*i)
			yard.plant("ironwood" if i%3==0 else "bamboo",at,i*1.55,rng.randf_range(.82,1.18))
			yard.barrier(at+Vector3.UP*1.2,Vector3(.68,2.6,.68))
	for i in 17:
		yard.plant("bamboo",Vector3(-47.+i*5.44,-.036,-193.+cos(i)*1.39),i,.94)
	for p: Vector2 in [Vector2(2,-138),Vector2(3,-162),Vector2(25,-149),Vector2(17,-167),
			Vector2(-37,-170),Vector2(-14,-174),Vector2(-29,-137),Vector2(6,-186),Vector2(24,-185)]:
		yard.plant("palm",Vector3(p.x,-.01,p.y),p.x,.877)
		yard.barrier(Vector3(p.x,1.37,p.y),Vector3(.49,2.82,.49))
		for i in 5:yard.plant("orchid",Vector3(p.x+.68*cos(i*1.28),0,p.y+.68*sin(i*1.28)),i,.925,43)

func refresh_plots() -> void:
	for plot: PlotView in beds.values():
		plot.visible=GameState.plots[plot.pid].open
		plot.refresh()

func refresh() -> void:
	refresh_plots()
	var group:=VillageTeam.birds()
	drinker.visible=VillageTeam.card().get("water",-1)==GameState.day
	grain.visible=group.any(func(p):return p.fed==GameState.day)
	basket.visible=not VillageTeam.basket().is_empty()
	for i in flocks.size():
		var actor:=flocks[i]
		actor.visible=i<group.size()
		if not actor.visible:continue
		var bird: Dictionary=group[i]
		var adult: bool=bird.age>=VillageTeam.adults_at(bird)
		var shape: String="duck" if bird.kind=="duck" else (["hen_bean","hen_longan","hen_rice"][i%3] if adult else "chick")
		if actor.species!=shape:
			actor.dress(owner_yard.builder,shape)
			if shape=="duck":actor.model.position.y+=.111
		actor.scale=Vector3.ONE*(1. if adult else .414+.124*bird.age)
		_move(i,.016)

func _move(i: int,dt: float) -> void:
	var bird:=flocks[i]
	var walk:=sin(clock*.67+1.78*i)>.07
	if walk:steps[i]+=dt*.789
	var t:=steps[i]
	var x:=9.86+(i%3)*2.19
	var z:=-175.96-(i/3)*3.06
	bird.position=Vector3(x+.659*cos(t),.013,z+.721*sin(t))
	bird.rotation.y=-t
	bird.bird_pose(.57 if not walk else 0.,sin(t*2.)*.55,t*10.,walk,dt)

func _process(dt: float) -> void:
	clock+=dt
	for i in flocks.size():
		if flocks[i].visible:_move(i,dt)
