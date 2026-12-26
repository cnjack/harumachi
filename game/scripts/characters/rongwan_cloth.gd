extends RefCounted
## Fit after original atlas-based panel detection. Skip unpainted sleeves,
## accessories, the palm correction and the old revision-two guard fixture.
const FABRIC = preload("res://shaders/rongwan_cloth.gdshader")
const WEARERS := ["sora", "mio", "ren", "haru", "kazuko", "tanaka"]

static func fit(model: Node3D) -> void:
	var rig := model.find_child("Rig", true, false)
	if not rig: return
	var who := str((rig.get_meta("extras", {}) as Dictionary).get("rongwan_wardrobe", ""))
	if who.is_empty(): return
	model.set_meta("rongwan_wardrobe", who)
	if who not in WEARERS: return
	for part in WorldBuilder.find_meshes(model):
		for i in part.mesh.get_surface_count():
			if not part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2: continue
			var original := part.get_active_material(i) as BaseMaterial3D
			if not original or not original.albedo_texture: continue
			var woven := ShaderMaterial.new()
			woven.shader = FABRIC
			woven.set_shader_parameter("cloth", original.albedo_texture)
			woven.set_shader_parameter("wearer", WEARERS.find(who) + 1)
			if who in ["mio", "haru", "kazuko"]:
				woven.set_shader_parameter("edge", Color("234366"))
			part.set_surface_override_material(i, woven)

## The panel solver and the independent pose probe both classify vertices
## from the undyed input atlas, including probes attached after scene setup.
static func original_atlas(part: MeshInstance3D) -> Texture2D:
	var surface := part.get_active_material(0)
	if surface is BaseMaterial3D: return surface.albedo_texture
	if surface is ShaderMaterial and surface.shader == FABRIC:
		return surface.get_shader_parameter("cloth") as Texture2D
	return null
