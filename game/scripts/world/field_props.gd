class_name FieldProps
extends RefCounted
## Single-surface Rodin GLBs. All grip and outlet locations below are in
## the imported mesh coordinates, before the tool is fitted to the worker.
const CAN_GRIP:=Vector3(-.04,.855,-.42)
const ROSE:=Vector3(-.565,.255,.795)
const SPADE_GRIP:=Vector3(0,.59,.007)
const SPADE_EDGE:=Vector3(0,-.948,-.021)
const SCOOP_GRIP:=Vector3(0,.112,-.626)
const SCOOP_LIP:=Vector3(0,.061,.895)
const BASKET_GRIP:=Vector3(0,.707,0)
const CORK:=Vector3(0,-.849,0)
const TIP:=Vector3(0,.949,0)
const KNOB:=Vector3(0,0,.58)
const ANTENNA:=Vector3(0,.945,0)
const FLOAT_SCALE:=Vector3(.091,.144,.091)
static var models: Dictionary={}

static func _id(key: String) -> String:
	return key if key.begins_with("CL_") else "HW_"+key

static func mesh(key: String) -> Mesh:
	if not models.has(key):
		var root:=WorldBuilder.model_scene(_id(key)).instantiate() as Node3D
		var parts:=WorldBuilder.find_meshes(root)
		assert(parts.size()==1)
		models[key]=parts.front().mesh
		root.free()
	return models[key]

static func item(parent: Node,key: String,at:=Vector3.ZERO,ratio:=1.,distance:=28.) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh(key)
	part.name=_id(key)
	part.set_meta("model_id",part.name)
	part.position=at
	part.scale=Vector3.ONE*ratio
	part.visibility_range_end=distance
	part.visibility_range_end_margin=2.
	parent.add_child(part)
	return part

static func mount(part: MeshInstance3D,point: Vector3,basis: Basis,pivot: Vector3) -> void:
	part.global_transform=Transform3D(basis,point-basis*pivot)

static func float_at(parent: Node,at: Vector3) -> MeshInstance3D:
	var part:=item(parent,"float",at+Vector3.UP*.037,1.,43.)
	part.scale=FLOAT_SCALE
	return part
