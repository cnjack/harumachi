class_name CropPlant
extends RefCounted
## Rodin crops are two independently addressable meshes wherever a stem
## survives picking. Coordinates are in GLB space (metres before scaling).
## The second column is the handhold, the third the stem socket or soil line.
const PARTS:={
	"radish":[.328,Vector3(.0,.286,.024),Vector3(.0,-.012,.021)],
	"carrot":[.251,Vector3(.013,.219,-.005),Vector3(.0,-.059,.0)],
	"onion":[.223,Vector3(-.021,.083,.0),Vector3(.0,-.43,.0)],
	"potato":[.114,Vector3(.0,.091,.0),Vector3(.0,-.22,.0)],
	"pumpkin":[.224,Vector3(.0,-.18,.0),Vector3(.0,-.803,.0)],
	"watermelon":[.267,Vector3(.0,-.103,.0),Vector3(.0,-.59,.0)],
	"sunflower":[.432,Vector3(.006,-.43,-.089),Vector3(.0,-.932,-.083)],
	"wheat":[.393,Vector3(0,-.46,.0),Vector3(0,-.928,.0)],
	"tomato":[.105,Vector3(0,-.15,0),Vector3(-.01,.91,0)],
	"cucumber":[.226,Vector3(0,.175,-.015),Vector3(0,.912,-.046)],
	"eggplant":[.173,Vector3(.025,.245,-.027),Vector3(0,.93,-.024)],
	"corn":[.241,Vector3(-.018,.19,.025),Vector3(-.02,-.91,.019)],
	"edamame":[.135,Vector3(.0,.43,-.173),Vector3(-.005,.909,-.27)],
	"strawberry":[.066,Vector3(.004,.74,-.006),Vector3(.004,.917,-.006)]
}
# Support mesh, scale, socket on its upright, fruit pitch (radians).
const STEMS:={
	"tomato":["bush",.572,Vector3(.021,.11,.056),-1.12],
	"cucumber":["vine",.746,Vector3(.024,.36,-.03),-.59],
	"eggplant":["bush",.579,Vector3(0,.36,.049),-.679],
	"edamame":["stem",.427,Vector3(.002,.11,.025),-.81],
	"corn":["stalk",.912,Vector3(.0,-.19,0),.433],
	"strawberry":["bush",.223,Vector3(.02,.11,.059),-.622]
}
const MELONS:=["pumpkin","watermelon"]
const CUT:=["wheat","sunflower"]

# One material per batch, no per-frame CPU transform uploads.
const RICE_ROOT:=Vector3(-.007,-.952,.061)

static func breeze(mesh: Mesh,stage:=3) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/field_breeze.gdshader")
	var base:=mesh.surface_get_material(0) as BaseMaterial3D
	mat.set_shader_parameter("leaves",base.albedo_texture)
	mat.set_shader_parameter("tint",base.albedo_color)
	mat.set_shader_parameter("height",mesh.get_aabb().size.y)
	mat.set_shader_parameter("root",Vector3.UP*mesh.get_aabb().position.y)
	mat.set_shader_parameter("maturity",[.0,.07,.35,1.][stage])
	return mat

static func rice(host: Node3D,feet: Array[Vector3],rng: RandomNumberGenerator,stage:=3) -> void:
	var poses: Array[Transform3D]=[]
	for foot in feet:
		var scale: float=rng.randf_range(.39,.48)*[.38,.55,.73,1.][stage]
		var turn:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale)
		poses.append(Transform3D(turn,foot-turn*RICE_ROOT))
	var mesh:=FieldProps.mesh("CL_rice")
	var batch:=WorldBuilder.YARD.place(host,mesh,poses,"RiceRows%d"%host.get_child_count(),42.)
	batch.set_meta("module","CL_rice")
	batch.extra_cull_margin=.43
	var mat:=breeze(mesh,stage)
	mat.set_shader_parameter("root",RICE_ROOT)
	batch.material_override=mat

static func soil(host: Node,at: Vector3,size: float) -> MeshInstance3D:
	var part:=FieldProps.item(host,"CL_soil",at+Vector3.UP*.009,1.,67.)
	# Sink only the flat backing, keeping the furrow crowns above ground.
	part.scale=Vector3(size,.254,size)
	var earth:=ShaderMaterial.new()
	earth.shader=preload("res://shaders/field_soil.gdshader")
	earth.set_shader_parameter("furrows",(part.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	part.material_override=earth
	return part

static func _support(host: Node,key: String,at: Vector3,ratio: float) -> MeshInstance3D:
	var plant:=FieldProps.item(host,"CL_"+key,at,ratio,44.)
	# CL_bush includes a spreading root system. Plant at its collar,
	# leaving the green stem visible over the actual soil ridge.
	var root_line: float=-.792 if key=="bush" else plant.get_aabb().position.y
	plant.position.y-=root_line*ratio+.008
	return plant

static func _crop(host: Node,cid: String,at: Vector3,spin: Basis,mature: bool) -> MeshInstance3D:
	var part: Array=PARTS[cid]
	var scale: float=part[0]
	var fruit:=FieldProps.item(host,"CL_"+cid,at,1.,39.)
	fruit.basis=spin.scaled(Vector3.ONE*scale)
	fruit.position-=fruit.basis*(part[2] as Vector3)
	fruit.set_meta("crop",cid)
	fruit.set_meta("pin",part[2])
	if mature:fruit.set_meta("grip",part[1])
	return fruit

static func grow(host: Node,cid: String,at: Vector3,ripe: bool,regrown: bool) -> void:
	var growth:=1. if ripe or regrown else .598
	if cid in STEMS:
		var row: Array=STEMS[cid]
		var plant:=_support(host,row[0],at,row[1]*growth)
		plant.rotation.y=.728
		if not ripe:return
		# Alternate heights so each stem meets the stalk separately. Picking
		# chooses the fruit facing the actual approach, including side rows.
		var socket: Vector3=row[2]
		for i in [0,2]:
			var turn:=Basis(Vector3.UP,float(i)*PI*.5+.401)
			var point: Vector3=plant.transform*(socket+Vector3.UP*(.0 if i==0 else .052))
			var fruit:=_crop(host,cid,point,turn*Basis(Vector3.RIGHT,row[3]),true)
			var out: Vector3=Vector3.BACK if i==0 else Vector3.FORWARD
			fruit.set_meta("outward",((host as Node3D).global_basis*out).normalized())
		return
	if cid in MELONS or cid=="potato":
		var foliage:=_support(host,"runner" if cid in MELONS else "bush",at,.515*growth if cid in MELONS else .33*growth)
		foliage.rotation.y=.73
		if not ripe:return
		var distance:=.261 if cid in MELONS else .184
		for i in 2:
			var p:=at+Vector3(.04 if i==0 else -.04,0,distance if i==0 else -distance)
			var world: Vector3=(host as Node3D).to_global(p)
			var bed: Node3D=host.get_parent().bed
			if bed:
				var height:=WorldBuilder.surface_height(bed,Vector2(world.x,world.z))
				if is_finite(height):p.y+=height-world.y
			_crop(host,cid,p,Basis(Vector3.UP,.12 if i==0 else -.19),true)
		return
	var part:=_crop(host,cid,at,Basis(Vector3.UP,at.x*.63),ripe)
	if not ripe:
		part.basis=part.basis.scaled(Vector3.ONE*growth)
		part.position=at-part.basis*(PARTS[cid][2] as Vector3)
