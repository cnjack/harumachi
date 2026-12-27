class_name PondNursery
extends TrailArt
## Floating bamboo frames stay wholly inside the pond's water collider.
## The player works from the dry bank. Gold pennants indicate a full net.
const COLOURS:={"fish_crucian":"95a987","fish_tilapia":"699487","pond_shrimp":"eb9971",
	"fish_loach":"ac864b","fish_carp":"e56931","fish_lotus":"ffc238"}
var schools: Array[Node3D]=[]
var pennants: Array[Node3D]=[]
var floats: Array[Node3D]=[]
var elapsed:=0.

func build(world: WorldBuilder) -> void:
	builder=world
	for i in 2:
		var pos: Vector2=PondNets.CENTRES[i]
		var centre:=Vector3(pos.x,VillageFood.WATER_Y,pos.y)
		var corners:=[Vector3(-1.34,0,-1.08),Vector3(1.34,0,-1.08),Vector3(1.34,0,1.08),Vector3(-1.34,0,1.08)]
		for k in 4:
			var a: Vector3=centre+corners[k]
			var b: Vector3=centre+corners[(k+1)%4]
			stick(a-Vector3.UP*.21,a+Vector3.UP*.53,.067,"8d672a",.85)
			stick(a+Vector3.UP*.05,b+Vector3.UP*.05,.054,"d79f4b")
			stick(a+Vector3.UP*.29,b+Vector3.UP*.29,.038,"f2ce75")
			for n in 12:
				var from:=a.lerp(b,n/12.)
				var to:=a.lerp(b,(n+1)/12.)
				stick(from+Vector3.UP*.05,to+Vector3.UP*.29,.010,"786c4e")
				stick(from+Vector3.UP*.29,to+Vector3.UP*.05,.010,"786c4e")
			for n in 3:
				var loc:=a+Vector3.UP*(.31+.044*n)
				stick(loc,loc+Vector3.UP*.046,.081,"b34225" if n%2==0 else "ffe2ab")
		var pole:=centre+Vector3(-1.34 if i==0 else 1.34,0,-1.08)
		stick(pole,pole+Vector3.UP*1.12,.031,"8d552c")
		var pennant:=box(pole+Vector3(.204,.957,0),Vector3(.408,.284,.036),"fca929")
		box(Vector3(0,0,-.025),Vector3(.118,.118,.019),"ffe9a9",pennant).rotation.z=PI*.25
		pennants.append(pennant)
		var buoy:=MealModels.part(self,"FeedFloat%d"%i,"round",Vector3(.18,.21,.18),centre,Color("f7522b"))
		cylinder(Vector3.UP*.46,.46,.17,paint("f9ebcc"),buoy)
		floats.append(buoy)
		var school:=Node3D.new()
		school.name="Shoal%d"%i
		add_child(school)
		school.position=centre
		schools.append(school)
	for i in 7:
		box(Vector3(-13,.032,-75.48+.201*i),Vector3(3.43,.064,.185),"b97b43" if i%2 else "d49657")
	for side: int in [-1,1]:
		var bank:=Vector3(-13+side*1.51,.01,-74.67)
		stick(bank,bank+Vector3.UP*.64,.078,"9d6838")
		stick(bank+Vector3.UP*.47,bank+Vector3.UP*.56,.086,"ebbd6a")
		var anchor: Vector2=PondNets.CENTRES[0 if side<0 else 1]
		stick(bank+Vector3.UP*.34,Vector3(anchor.x,.36,anchor.y-1.08),.016,"b88847")
	flush()
	for part: MeshInstance3D in WorldBuilder.find_meshes(self):part.visibility_range_end=54.
	GameState.state_changed.connect(refresh)
	refresh()

func refresh() -> void:
	for i in schools.size():
		var net:=PondNets.get_net(i)
		var school:=schools[i]
		var fish:=str(net.get("fish",""))
		pennants[i].visible=PondNets.ready(net)
		floats[i].visible=PondNets.fed(net)
		if school.get_meta("stock","")!=fish:
			for child in school.get_children():
				school.remove_child(child)
				child.queue_free()
			school.set_meta("stock",fish)
			if fish!="":
				for j in 3:swimmer(self,school,fish,j)
		for j in school.get_child_count():
			var animal:=school.get_child(j) as Node3D
			animal.visible=j==0 or (j==1 and int(net.days)>=1) or (j==2 and int(net.good)>=2)
			animal.scale=Vector3.ONE*(.68+.145*int(net.days))

static func swimmer(art: TrailArt,school: Node3D,fish: String,j: int) -> void:
	var node:=Node3D.new()
	node.name="Fry%d"%j
	school.add_child(node)
	var shell:=fish=="pond_shrimp"
	var colour:=Color(COLOURS.get(fish,"96b485"))
	var width:=.102 if shell or fish=="fish_loach" else .194
	MealModels.part(node,"Back","round",Vector3(width,.148,.493),Vector3(0,.016,.015),colour)
	if shell:
		for n in 4:
			MealModels.part(node,"Band%d"%n,"round",Vector3(.111,.151,.035),Vector3(0,.004,-.025-.045*n),colour.darkened(.13))
	var tail:=Node3D.new()
	tail.name="Tail"
	node.add_child(tail)
	tail.position.z=-.186
	for side: int in [-1,1]:
		MealModels.part(tail,"Fin%d"%side,"round",Vector3(.076,.073,.191),Vector3(.045*side,.041,-.09),colour.lightened(.1)).rotation.y=-.63*side
		MealModels.part(node,"Eye%d"%side,"round",Vector3(.034,.034,.042),Vector3(width*.35*side,.067,.161),Color("271c16"))
		if shell:
			var whisker:=art.box(Vector3(.052*side,.057,.312),Vector3(.013,.013,.282),"ffcbaa",node)
			whisker.rotation.y=side*.27
		else:
			MealModels.part(node,"Side%d"%side,"round",Vector3(.065,.033,.143),Vector3(.097*side,.028,0),colour.lightened(.33)).rotation.y=-.62*side

func _process(delta: float) -> void:
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(Vector3(-13,0,-71.2))>45.*45.:return
	elapsed+=delta
	for i in schools.size():
		floats[i].position.y=VillageFood.WATER_Y+.043+.031*sin(elapsed*2.+i)
		pennants[i].rotation.y=sin(elapsed*4.+i)*.19
		var j:=0
		for child in schools[i].get_children():
			var t:=elapsed*(1.+i*.17)+j*TAU/3.
			child.position=Vector3(.79*cos(t),-.026+.024*sin(5.*t),.57*sin(t))
			child.rotation.y=atan2(-.79*sin(t),.57*cos(t))
			child.get_node("Tail").rotation.y=sin(t*12.)*.46
			j+=1
