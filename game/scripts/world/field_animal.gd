class_name FieldAnimal
extends Node3D
## The same Hyper3D animals appear at walking distance and in the close-up
## activities. Changing age replaces the imported child, not the named bird.
const HENS:=["hen_rice","hen_longan","hen_bean"]
const LENGTHS:={"fish_crucian":.548,"fish_carp":.619,"fish_loach":.535,
	"fish_tilapia":.556,"fish_lotus":.568,"pond_shrimp":.487}
const PLUMAGE:=[Color("ffcb63"),Color("9a6246"),Color.WHITE]
const ANIMATION:=preload("res://shaders/field_animals.gdshader")
var species:=""
var body: MeshInstance3D
var dye: ShaderMaterial
var look:=Vector4.ZERO
var marking:=Color.WHITE
var model: Node3D

func dress(world: WorldBuilder,kind: String,colour:=Color.WHITE) -> void:
	if kind==species and colour==marking:return
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	model=world.spawn("FW_"+kind,Vector3.ZERO,0,0,self)
	var imported:=WorldBuilder.find_meshes(model)
	assert(imported.size()==1)
	body=imported[0]
	species=kind
	marking=colour
	var water:=LENGTHS.has(kind)
	var bounds:=body.get_aabb()
	var extent:=bounds.size
	var height:=.614 if kind!="duck" else .565
	var ratio:=float(LENGTHS[kind])/extent.z if water else height/extent.y
	var pivot:=bounds.get_center()
	if not water:pivot.y=bounds.position.y
	model.scale=Vector3.ONE*ratio
	model.position=-pivot*ratio
	if kind=="duck":model.position.y-=.111
	body.extra_cull_margin=.36
	body.visibility_range_end=41. if not water else 36.
	var coat:=body.get_active_material(0) as BaseMaterial3D
	dye=ShaderMaterial.new()
	dye.shader=ANIMATION
	dye.set_shader_parameter("coat",coat.albedo_texture)
	dye.set_shader_parameter("tint",colour)
	dye.set_shader_parameter("low",bounds.position)
	dye.set_shader_parameter("extent",extent)
	dye.set_shader_parameter("aquatic",water)
	body.material_override=dye
	look=Vector4.ZERO

func bird_pose(pitch: float,glance: float,stride: float,walk: bool,dt: float) -> void:
	var blend:=1.-exp(-dt*16.)
	look.x=lerpf(look.x,pitch,blend)
	look.y=lerpf(look.y,glance,blend)
	look.z=stride
	look.w=lerpf(look.w,float(walk),blend)
	dye.set_shader_parameter("pose",look)

func tail(phase: float) -> void:
	look.x=phase
	dye.set_shader_parameter("pose",look)
