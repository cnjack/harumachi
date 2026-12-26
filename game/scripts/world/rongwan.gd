extends RefCounted
## Local metres, before the old tree's twenty-degree turn. The landing columns
## each have a separate walking guard. Only rigid limbs affect the camera.
const ROOT_CAMERA := preload("res://assets/collision/Y01_root_camera.tres")
const GARDENS := [
	[-51.1, -4.0, 1.23], [-48.1, -3.2, .89], [-40.1, -3.1, 1.15],
	[-49.7, -18.9, 1.32], [-44.8, -17.6, 1.05], [-54.7, -6.3, 1.24],
	[-61.5, -16.7, 1.45], [-64.5, -5.2, 1.36], [-76.2, -18.2, 1.27],
	[24.0, .45, 1.15], [25.55, 10.8, 1.24], [29.9, 11.4, .97],
	[13.6, .4, 1.21], [15.6, 5.55, .93], [16.15, 19.25, .98],
	[-11.2, -2.7, 1.18],
	# These three beds line the outside of the south wall. Their leaves and
	# stems must clear the whole festival layout when seen from above.
	[2.6, 28.4, 1.08], [10.4, 29.1, 1.37], [-10.1, 28.8, 1.23],
	[23.7, 21.31, .93], [35.4, -23.7, 1.35],
]

static func grow(world: WorldBuilder, tree: Node3D) -> void:
	var crown := world.spawn("Y01_banyan", Vector3.ZERO, 0, 0, tree)
	if crown == null: return
	for part: MeshInstance3D in WorldBuilder.find_meshes(crown):
		if str(part.name).begins_with("Foliage"):
			WorldBuilder.make_sway(part, .006, .75)
		elif part.name in ["Fig_Limbs","Fig_Basal"]:
			for i in part.mesh.get_surface_count():
				var old := part.get_active_material(i) as StandardMaterial3D
				var bark := ShaderMaterial.new()
				bark.shader = preload("res://shaders/fig_bark.gdshader")
				bark.set_shader_parameter("bark",old.albedo_color)
				bark.set_shader_parameter("grain",preload("res://assets/textures/aged/wood.jpg"))
				part.set_surface_override_material(i,bark)
		elif str(part.name).begins_with("Buttress"):
			var original := part.get_active_material(0) as StandardMaterial3D
			if original:
				var shaded := original.duplicate() as StandardMaterial3D
				shaded.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				shaded.albedo_color = Color(.58, .49, .39)
				part.set_surface_override_material(0, shaded)
	# Centres and radii enclose the occupied part of each bent column
	# between 0.24 and 1.71 metres. Gaps to both seats remain walkable.
	var guards := StaticBody3D.new()
	guards.name = "RootGuards"
	guards.collision_layer = WorldBuilder.L_SOLID
	guards.collision_mask = 0
	crown.add_child(guards)
	var centres := [Vector3(-1.136,.975,-1.201),Vector3(1.523,.975,-1.027),Vector3(-.253,.975,1.92)]
	for i in centres.size():
		var column := CylinderShape3D.new()
		column.height = 2.0
		column.radius = [.50,.45,.36][i]
		var guard := CollisionShape3D.new()
		guard.name = "Buttress_Hyper3D_%02d" % i
		guard.position = centres[i]
		guard.shape = column
		guards.add_child(guard)
	var body := StaticBody3D.new()
	body.name = "FigCamera"
	body.collision_layer = WorldBuilder.L_CAMERA
	body.collision_mask = 0
	body.set_meta("model_part", "fig_roots")
	var hit := CollisionShape3D.new()
	hit.shape = ROOT_CAMERA
	body.add_child(hit)
	crown.add_child(body)

static func gardens(world: WorldBuilder) -> void:
	var beds := Node3D.new()
	beds.name = "BananaGardens"
	world.add_child(beds)
	for i in GARDENS.size():
		var spec: Array = GARDENS[i]
		var location := Vector3(float(spec[0]),0,float(spec[1]))
		for offshoot in (1 if i % 3 == 1 else 2):
			var offset := Vector3(.57,0,.24) * offshoot
			var size := float(spec[2]) * (1.0 if offshoot == 0 else .57)
			var plant := world.spawn("Y02_banana",location+offset,i*137+offshoot*113,0,beds,size)
			if not plant: continue
			plant.name = "Banana_%02d_%d" % [i,offshoot]
			WorldBuilder.rest_on_terrain(plant,.01,.025)
			WorldBuilder.make_sway(plant,.016,1.2)
			if offshoot == 0:
				var body := StaticBody3D.new()
				body.collision_layer = WorldBuilder.L_SOLID
				body.collision_mask = 0
				body.set_meta("model_part","banana_stem")
				var hit := CollisionShape3D.new()
				var trunk := CylinderShape3D.new()
				trunk.radius = .13
				trunk.height = 1.65
				hit.position.y = .82
				hit.shape = trunk
				body.add_child(hit)
				plant.add_child(body)

const FACADES := {
	"S01": ["榕湾小卖部", .279],
	"S05": ["榕湾邮局", .272],
	"S06": ["村活动室", .206],
}

## Reuse each actual board's position, even on the south row facing north.
## Retain marketplace displays with their independent opening-hour controls.
static func letter(building: Node3D, id: String) -> void:
	if not FACADES.has(id): return
	if id == "S05": postal_emblem(building)
	for part in WorldBuilder.find_meshes(building):
		if not str(part.name).begins_with("Lettering_") or "__display" in part.name: continue
		var board: AABB = (building.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		var point := board.get_center()
		point.z = board.end.z + .002
		var ink := ClearSignage.label(FACADES[id][0],point,0,FACADES[id][1],Color("ffdda2") if id == "S06" else Color("493424"))
		ink.name = "RongwanName"
		ink.shaded = true
		building.add_child(ink)
		part.hide()
		break

static func postal_emblem(building: Node3D) -> void:
	var backing := ClearSignage.plate(building,"MailboxSign",Vector2(.91,.824),Vector3(3.155,3.22,3.895),0,Color("166454"))
	var cream := PublicPlaceArt.matte(Color("ffe7a8"))
	for s: int in [-1, 1]:
		PublicPlaceArt.box(backing,"EnvelopeSide",Vector3(.032,.41,.021),Vector3(s*.305,0,.024),cream)
		PublicPlaceArt.box(backing,"EnvelopeEdge",Vector3(.625,.032,.021),Vector3(0,s*.19,.024),cream)
		var flap := PublicPlaceArt.box(backing,"EnvelopeFold",Vector3(.371,.032,.023),Vector3(s*.151,.074,.03),cream)
		flap.rotation.z = s*.592

static func light_lantern(lamp: Node3D, ruby := false) -> void:
	for basket in WorldBuilder.find_meshes(lamp):
		for i in basket.mesh.get_surface_count():
			var cover := basket.get_active_material(i) as StandardMaterial3D
			if not cover or cover.resource_name != "lamp": continue
			var lit := cover.duplicate() as StandardMaterial3D
			lit.emission_enabled = true
			lit.emission = Color("ff6229") if ruby else Color("ffbd65")
			lit.emission_energy_multiplier = 1.85
			if ruby: lit.albedo_color = Color("cb4825")
			basket.set_surface_override_material(i,lit)

static func path_lamp(world: WorldBuilder, lamp: Node3D) -> void:
	for cage in WorldBuilder.find_meshes(lamp):
		for i in cage.mesh.get_surface_count():
			var cover := cage.get_active_material(i) as StandardMaterial3D
			if not cover or cover.resource_name != "Frosted core": continue
			var core := cover.duplicate() as StandardMaterial3D
			core.emission_enabled = true
			core.emission = Color("ffb557")
			core.emission_energy_multiplier = 0.
			cage.set_surface_override_material(i,core)
			world.garden_lamp_cores.append(core)
			var bulb := OmniLight3D.new()
			bulb.position.y = .98
			bulb.light_color = Color("ffc37b")
			bulb.omni_range = 2.8
			bulb.light_energy = 0.
			bulb.set_meta("outdoor_energy_scale",.32)
			lamp.add_child(bulb)
			world.lamp_lights.append(bulb)
