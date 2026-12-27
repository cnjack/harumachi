class_name MountainForest
extends TrailArt

var rng:=RandomNumberGenerator.new()
const BANK := ["parashorea","ironwood","bamboo","rubber","palm","coconut"]
const GIRTH := {"parashorea":.59,"ironwood":.65,"bamboo":.65,"rubber":.2,"palm":.37,
	"coconut":.23,"tea":.14,"baobab":1.78,"plumeria":.19}
const SANCTUARY := Rect2(26,120.5,19.7,17.1)


func build() -> void:
	rng.seed=62321
	_land()
	_border()
	_woods()
	_garden()
	_tea()
	_verge()
	flush()


static func edge(p: Vector2) -> float:
	var d:=absf(p.x-CloudTrail.lane(p.y))-1.92
	if p.y>92 and p.y<106:
		d=minf(d,p.distance_to(Vector2(24,95.8))-3.7)
		d=minf(d,absf(p.y-101)-1.1+maxf(0,absf(p.x-16.4)-5.1))
	if p.y>117 and p.y<140:
		d=minf(d,absf(p.x-15)-1.23+maxf(0,absf(p.y-125)-5.8))
		d=minf(d,absf(p.y-132.9)-1.32+maxf(0,absf(p.x-22)-4.5))
	if p.y>147 and p.y<166:
		d=minf(d,p.distance_to(Vector2(28.6,157))-5.12)
		d=minf(d,absf(p.y-157)-1.26+maxf(0,absf(p.x-22.9)-3.4))
	if p.y>181:
		# A stone circuit continues behind the shrine. The old centreline stops at the hall.
		d=absf(p.x-15)-1.92 if p.y<195 else 50.
		for walk: Array in CloudTrail.COURT_PATHS:
			d=minf(d,maxf(absf(p.x-walk[0])-walk[2],absf(p.y-walk[1])-walk[3]))
		d=minf(d,absf(p.distance_to(Vector2(18,241))-8.8)-2.1)
	if p.y>98 and p.y<106:d=minf(d,maxf(absf(p.x-26)-7.,absf(p.y-103)-1.))
	return d


func _land() -> void:
	var m:=ArrayMesh.new()
	var p:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var normals:=PackedVector3Array()
	const WIDTH:=177
	const DEPTH:=246
	for row in DEPTH:
		var z:=maxf(85.2,85.+row)
		for col in WIDTH:
			var x:=float(col-68)
			var i:=p.size()
			p.append(CloudTrail.at(x,z))
			uv.append(Vector2(edge(Vector2(x,z)),smoothstep(182,187,z)*(1.-smoothstep(274,280,z))))
			var rx:=CloudTrail.at(x+1,z)-CloudTrail.at(x-1,z)
			var rz:=CloudTrail.at(x,z+1)-CloudTrail.at(x,z-1)
			normals.append(rz.cross(rx).normalized())
			if col==0 or row==0:continue
			indices.append_array(PackedInt32Array([i-WIDTH-1,i-WIDTH,i-1, i-WIDTH,i,i-1]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=p
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/cloud_trail.gdshader")
	for key: String in ["meadow","track","paving"]:
		var texture: String={"meadow":"grass","track":"sand","paving":"stone"}[key]
		mat.set_shader_parameter(key,load("res://assets/textures/town_detail/"+texture+".png"))
	var slope:=piece(m,Vector3.ZERO,mat)
	slope.name="WalkableRidge"
	var body:=StaticBody3D.new()
	body.collision_layer=WorldBuilder.L_GROUND|WorldBuilder.L_CAMERA
	body.collision_mask=0
	slope.add_child(body)
	var shape:=CollisionShape3D.new()
	shape.shape=m.create_trimesh_shape()
	body.add_child(shape)
	var carpet:=GrassField.new()
	carpet.name="MountainGrass"
	add_child(carpet)
	carpet.lawn([[-12.,86.,53.,278.]],[],"lawn",1.85,62703,0,
		func(point: Vector2):return CloudTrail.height_at(point.x,point.y)-.013,
		func(point: Vector2):return edge(point)>.28)


func stake(foot: Vector3,height: float) -> void:
	repeat_model("stake",Transform3D(Basis.from_scale(Vector3(1.,height/1.06,1.)),foot),77)


func bamboo_rail(a: Vector3,b: Vector3) -> void:
	var d:=b-a
	var tilt:=Basis(Quaternion(Vector3.RIGHT,d.normalized()))
	repeat_model("rail",Transform3D(tilt*Basis.from_scale(Vector3((d.length()-.066)/2.2,.93,.93)),(a+b)*.5),77)


func _verge() -> void:
	# Seed patches independently of trees so the animal and activity layout stays stable.
	var mix_rng:=RandomNumberGenerator.new()
	mix_rng.seed=10172
	for i in 734:
		var z:=mix_rng.randf_range(86.4,188.8)
		var side:=1. if i%2 else -1.
		var x:=CloudTrail.lane(z)+side*mix_rng.randf_range(1.92,6.85)
		var distance:=edge(Vector2(x,z))
		if distance<-.045 or SANCTUARY.has_point(Vector2(x,z)):continue
		if z>94. and z<103. and x<16.3:continue
		var moisture:=sin(z*.78+side)+.51*cos(x*2.1-z*.63)
		var kind: String="grass"
		if distance>1.31 and moisture<-.25:kind="fern"
		elif moisture>.48:kind="herbs"
		var cluster:=mix_rng.randi_range(2,4) if kind!="fern" else 1
		for j in cluster:
			var px:=x+mix_rng.randf_range(-.34,.34)
			var pz:=z+mix_rng.randf_range(-.42,.42)
			var gap:=edge(Vector2(px,pz))
			if gap<-.07:continue
			var f:=mix_rng.randf_range(.52,1.13)*lerpf(.36,1.,smoothstep(-.12,.92,gap))
			var basis:=Basis(Vector3.UP,mix_rng.randf_range(-PI,PI))*Basis.from_scale(Vector3(f,f*mix_rng.randf_range(.67,1.19),f))
			repeat_model(kind,Transform3D(basis,CloudTrail.at(px,pz,-.041*f)),42 if kind=="fern" else 28)


func fence(a: Vector2,b: Vector2,height: float,spacing:=2.6,block:=true) -> void:
	var steps:=ceili(a.distance_to(b)/spacing)
	var prev:=Vector3.ZERO
	for i in steps+1:
		var q:=a.lerp(b,float(i)/steps)
		var foot:=CloudTrail.at(q.x,q.y,-.085)
		var flat:=a.y>=120. and b.y<=138. or height<.4
		if not flat:stake(foot,height+.193)
		if i>0:
			var v:=foot-prev
			if flat:
				var tilt:=Basis(Quaternion(Vector3.RIGHT,v.normalized()))
				var scale:=Vector3((v.length()+.014)/2.52,(height+.175)/1.02,.76 if height<.4 else 1.)
				repeat_model("fence",Transform3D(tilt*Basis.from_scale(scale),(foot+prev)*.5),62)
			else:
				for offset in [height-.055,height*.53]:
					bamboo_rail(prev+Vector3.UP*offset,foot+Vector3.UP*offset)
			if block:
				var diff:=foot-prev
				barrier((prev+foot)*.5+Vector3.UP*.94,
					Vector3(absf(diff.x)+.13,3.+absf(diff.y),absf(diff.z)+.13),WorldBuilder.L_BLOCK)
		prev=foot


func _border() -> void:
	for x in [-5.8,45.8]:
		fence(Vector2(x,85.2),Vector2(x,274),1.05)
		fence(Vector2(x,85.2),Vector2(-3.9 if x<0 else 42.6,85.2),1.05)
	fence(Vector2(-5.8,274),Vector2(45.8,274),1.05)
	fence(Vector2(26,120.5),Vector2(26,137.6),.93,2.)
	for z in [120.5,137.6]:
		fence(Vector2(26,z),Vector2(45.8,z),.93)
	# Two lengths of handrail follow the actual gradient of the bends.
	for item: Array in [[105,115,-1.],[139,151,1.],[168,185,-1.]]:
		var last:=Vector3.ZERO
		for z in range(item[0],item[1]+1,2):
			var foot:=CloudTrail.at(CloudTrail.lane(z)+item[2]*2.42,z)
			stake(foot-Vector3.UP*.1,1.014)
			if last!=Vector3.ZERO:
				bamboo_rail(last+Vector3.UP*.74,foot+Vector3.UP*.74)
				var hit:=barrier((last+foot)*.5+Vector3.UP*.48,Vector3(.1,2.,Vector2(foot.x-last.x,2).length()+.11),WorldBuilder.L_BLOCK)
				hit.rotation.y=atan2(foot.x-last.x,2)
			last=foot
	for i in 400:
		var z:=rng.randf_range(86,187)
		var x:=CloudTrail.lane(z)+(1 if i%2==0 else -1)*rng.randf_range(1.75,2.9)
		if edge(Vector2(x,z))<-.19:continue
		var r:=rng.randf_range(.055,.22)
		rock(CloudTrail.at(x,z,-r*.20),Vector3(r,.58*r,r*.81),["caad82","8b8165","aca379"][i%3])


func _tree(key: String,x: float,z: float,size: float) -> void:
	var pos:=CloudTrail.at(x,z)
	var width: float=GIRTH[key]*size
	plant(key,pos-Vector3.UP*.04,rng.randf_range(-PI,PI),size,148 if key in ["ironwood","parashorea"] else 88)
	if CloudTrail.BOUNDS.has_point(Vector2(x,z)):
		barrier(pos+Vector3.UP*1.82,Vector3(width*1.52,4.23,width*1.52),WorldBuilder.L_SOLID|WorldBuilder.L_CAMERA)
		if width>.25:
			rock(pos-Vector3.UP*.11,Vector3(width*1.17,.24,width*1.15),"726644")


func _woods() -> void:
	for row in range(89,311,6):
		for col in range(-41,88,6):
			var x:=col+rng.randf_range(-1.8,1.8)
			var z:=row+rng.randf_range(-1.7,1.7)
			if absf(x-20)<15.4 and z<202 or (z>=184 and z<278 and absf(x-20)<27.):continue
			if SANCTUARY.grow(1).has_point(Vector2(x,z)) and x<39:continue
			if z<126 and rng.randf()<.24:continue
			var index:=rng.randi_range(0,5 if z<121 else 3)
			if absf(x-20)>32 or z>198:index=rng.randi_range(0,1)
			_tree(BANK[index],x,z,rng.randf_range(.73,1.28))
	for row: Array in [["coconut",15,91],["coconut",30,94],["palm",24,90],["bamboo",33,96],
			["plumeria",18.8,102.68],["bamboo",9,110],["ironwood",30,111],["parashorea",28,118],
			["palm",24,115],["ironwood",10,136],["bamboo",9,142],["parashorea",31,146],
			["plumeria",12,150],["ironwood",31,169],["bamboo",13,167],["parashorea",8,176],
			["ironwood",27,181],["palm",1,187],["coconut",39,190],["ironwood",42,194],
			["plumeria",5,186.7],["plumeria",25,186.7],["bamboo",-3,199],["bamboo",39,199]]:
		_tree(row[0],row[1],row[2],rng.randf_range(.89,1.15))
	for z in [120.,124.,128.,132.,135.]:
		for x in [6.,9.5]:
			_tree("rubber",x+rng.randf_range(-.53,.53),z,rng.randf_range(.9,1.1))
	for i in 128:
		var z:=rng.randf_range(88,183)
		var x:=rng.randf_range(-5,44)
		if absf(x-20)<15.8 or SANCTUARY.has_point(Vector2(x,z)):continue
		var r:=rng.randf_range(.4,1.8)
		var p:=CloudTrail.at(x,z)
		rock(p-Vector3.UP*.26,Vector3(r,.83*r,r*.9),["817e67","929170","888875"][i%3])
		barrier(p+Vector3.UP*.32,Vector3(r*1.3,1.31,r*1.3),WorldBuilder.L_BLOCK)
	for i in 55:
		var z:=rng.randf_range(105,187)
		if z>118 and z<139 or z>150 and z<168:continue
		var x:=CloudTrail.lane(z)+(1 if i%2 else -1)*rng.randf_range(3.4,6.5)
		if absf(x-20)<1.8:continue
		plant("orchid",CloudTrail.at(x,z,-.056),rng.randf_range(0,TAU),rng.randf_range(.69,1.24),35)


func _garden() -> void:
	_tree("baobab",9,97.6,.96)
	_tree("plumeria",15.7,96.4,.99)
	trail_sign("引种园",CloudTrail.at(15.95,101.5),113,.715,"menu")
	var beds:=["echeveria","zebra","sedum","jade","barrel","opuntia"]
	for row in 2:
		for i in 6:
			var x:=14.85-i*1.02
			var z:=99.37-row*.83
			var base:=CloudTrail.at(x,z)
			var kind: String=beds[i]
			var size:=1.03 if row else .78
			var turn:=rng.randf_range(-.81,.81)
			if kind in ["jade","zebra"]:
				repeat_model(kind,Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*size),base-Vector3.UP*.014),42)
			else:
				plant(kind,base-Vector3.UP*.022,turn,size,42)
			for k in 7:
				var a:=k*TAU/7.
				rock(base+Vector3(sin(a)*.435,0,cos(a)*.35),Vector3(.103,.092,.104),"c2ad83")
	fence(Vector2(9.04,99.97),Vector2(15.65,99.97),.28,1.28)
	for i in 8:
		plant("orchid",CloudTrail.at(10.7+i*.78,102.6,-.045),rng.randf_range(1.69,4.64),1.03,40)
	for z in [98.6,100.35,102.]:
		plant("orchid",CloudTrail.at(26.7,z,-.04),PI*1.45,1.12,40)


func _tea() -> void:
	for row in 3:
		for i in 11:
			var z:=152.+i*1.25
			plant("tea",CloudTrail.at(7.+row*1.84,z,-.084),.36*i,.48,67)
			plant("tea",CloudTrail.at(33.5+row*1.84,z,-.084),.36*i,.44,67)
	for side in [-1,1]:
		for j in 3:
			_tree("bamboo",28.8+side*(3.5+j*.53),162.1+j*.93,1.11-j*.13)
