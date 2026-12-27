class_name PondNursery
extends TrailArt
## Floating bamboo frames stay wholly inside the pond's water collider.
## The player works from the dry bank. Gold pennants indicate a full net.
var schools: Array[Node3D]=[]
var pennants: Array[Node3D]=[]
var floats: Array[Node3D]=[]
var elapsed:=0.
var guide: PondGuide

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
		var buoy:=field_supply("net_float",centre-Vector3.UP*.098,Vector3(.16,.273,.16))
		buoy.name="FeedFloat%d"%i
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
				for j in 3:swimmer(builder,school,fish,j)
		if fish=="":continue
		var many:=PondNets.amount(net) if PondNets.ready(net) else 1+int(int(net.days)>0)+int(int(net.good)>=2)
		# Each fish in an abundant catch has its own swimming phase.
		while school.get_child_count()<many:
			swimmer(builder,school,fish,school.get_child_count())
		while school.get_child_count()>maxi(3,many):
			var old:=school.get_child(-1)
			school.remove_child(old)
			old.queue_free()
		for j in school.get_child_count():
			var animal:=school.get_child(j) as Node3D
			animal.visible=j<many
			animal.scale=Vector3.ONE*(.68+.145*int(net.days))

static func swimmer(world: WorldBuilder,school: Node3D,fish: String,j: int) -> FieldAnimal:
	var node:=FieldAnimal.new()
	node.name="Fry%d"%j
	school.add_child(node)
	node.dress(world,fish)
	return node

func _process(delta: float) -> void:
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(Vector3(-13,0,-71.2))>45.*45.:return
	elapsed+=delta
	for i in schools.size():
		floats[i].position.y=VillageFood.WATER_Y-.098+.014*sin(elapsed*2.+i)
		floats[i].rotation.z=.075*sin(elapsed*2.5+i)
		pennants[i].rotation.y=sin(elapsed*4.+i)*.19
		var j:=0
		for child in schools[i].get_children():
			var t:=elapsed*(1.+i*.17)+j*TAU/maxi(3,schools[i].get_child_count())
			var point:=Vector2(.79*cos(t),.57*sin(t))
			var heading:=Vector2(-.79*sin(t),.57*cos(t))
			if guide!=null and guide.index==i:
				point=guide.pos
				heading=guide.velocity
				if j>0:
					var orbit:=Vector2.from_angle(t*.63+PI*j)
					point=(guide.pos*.55+orbit*.49).clamp(-PondGuide.LIMIT,PondGuide.LIMIT)
					if point.distance_to(guide.pos)<.39:point=guide.pos*.48-orbit*.44
					heading=point-Vector2(child.position.x,child.position.z)
			child.position=Vector3(point.x,-.022+.007*sin(5.*t),point.y)
			if heading.length_squared()>.00001:child.rotation.y=atan2(heading.x,heading.y)
			(child as FieldAnimal).tail(t*9.6)
			j+=1
