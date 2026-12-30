extends RefCounted
## Local metres, before the old tree's twenty-degree turn. The landing columns
## each have a separate walking guard. Only rigid limbs affect the camera.
const ROOT_CAMERA := preload("res://assets/collision/Y01_root_camera.tres")
const GARDENS := [
	[-51.1, -4.0, 1.23], [-48.1, -3.2, .89], [-40.1, -3.1, 1.15],
	[-49.7, -18.9, 1.32], [-44.8, -17.6, 1.05], [-54.7, -6.3, 1.24],
	[-61.5, -16.7, 1.45], [-64.5, -5.2, 1.36], [-76.2, -18.2, 1.27],
	[26.1, -.38, 1.05], [25.55, 10.8, 1.24], [29.9, 11.4, .97],
	[13.6, .4, 1.21], [15.6, 5.55, .93], [16.15, 19.25, .98],
	[-11.2, -2.7, 1.18],
	# These three beds line the outside of the south wall. Their leaves and
	# stems must clear the whole festival layout when seen from above.
	[2.6, 28.4, 1.08], [10.4, 29.1, 1.37], [-10.1, 28.8, 1.23],
	[23.7, 21.31, .93], [35.4, -23.7, 1.35],
	# Leave a full arcade in front of each door. Plant in the deep side
	# courts and the north ends of the neighbours' plots.
	[-41.3,-17.72,1.37],[-31.04,-17.61,1.17],[-28.41,-19.22,1.44],
	[-19.62,-19.82,1.20],[-16.44,-17.97,.88],[-7.91,-18.67,1.43],
	[-5.61,-16.92,1.04],[5.91,-18.41,1.45],[16.05,-25.76,1.14],
	[-30.94,-2.82,1.24],[-15.3,-3.94,1.23],[26.88,-3.61,1.18],
	[36.67,-4.1,1.4],[33.68,38.61,1.22],[10.93,38.81,1.28],
	[24.83,55.62,1.09],[11.56,55.9,1.39],[34.64,72.83,1.42],[12.13,72.49,.96],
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
	"S01": "榕湾小卖部", "S02": "阿松的面包店", "S03": "缅桂花坊",
	"S08": "竹街杂货铺", "S05": "榕湾邮局", "S06": "村活动室", "RV_library":"榕湾小阅览室",
}
# Hook points under the actual verandas, in local x, height and distance from
# centre. The top loop of each bamboo shade is .671 m above its tassel.
const SHADE_HOOK := {
	"S01":Vector3(2.52,2.62,3.51), "S02":Vector3(1.48,2.62,3.51),
	"S03":Vector3(2.25,3.39,3.81), "S08":Vector3(2.69,2.63,3.57),
	"S05":Vector3(3.94,3.79,4.44), "S06":Vector3(2.84,4.25,5.06),
	"RV_library":Vector3(1.91,3.40,2.00), "RV_photo":Vector3(2.69,2.52,3.72)
}

static func letter(world: WorldBuilder, building: Node3D, address: String) -> void:
	if SHADE_HOOK.has(address):
		var hook: Vector3 = SHADE_HOOK[address]
		for d in [-1,1]:
			var lamp := world.spawn("RV_shade",Vector3(d*hook.x,hook.y-.671,hook.z),0,0,building)
			if lamp: lamp.name = "BasketLamp_%s"%d
	if address=="S06":
		var easel:=Node3D.new()
		easel.name="AlbumOak"
		building.add_child(easel)
		easel.position=Vector3(4.28,1.21,5.186)
		for sign_x in [-.59,.59]:
			var upright:=world.spawn("MS01_signpost",Vector3(sign_x,-1.21,-.073),0,0,easel)
			upright.scale=Vector3(.64,.77,.68)
		var page:=world.spawn("CC_plaque",Vector3(0,0,.034),0,0,easel)
		page.name="AlbumPage"
		page.scale=Vector3(1.08,1.83,1.)
		page.add_child(ClearSignage.label("节 日 相 册",Vector3(0,.056,.045),0,.095,Color("fff1b1")))
		page.add_child(ClearSignage.label("泼水节  ·  篝火节",Vector3(0,-.066,.045),0,.073,Color("ffdd96")))
		for side in [-1,1]:
			var bird := world.spawn("RV_finial",Vector3(side*2.5,.703,4.2),side*-42.,0,building,.80)
			if bird: bird.name="CarvedPeafowl_%s"%side
	if not FACADES.has(address): return
	var board := building.find_child("Painted_fascia",true,false) as MeshInstance3D
	if board == null:return
	var bounds := board.transform * board.get_aabb()
	var point := Vector3(0,bounds.position.y+.337,bounds.end.z+.004)
	var ink := ClearSignage.label(FACADES[address],point,0,.325,Color("fff1bd"))
	ink.name = "RongwanName"
	ink.shaded = true
	ClearSignage.fit(ink,Vector2(bounds.size.x-.98,.51))
	building.add_child(ink)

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
			core.emission_texture = core.albedo_texture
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

static func street_prop(world: WorldBuilder, prop: Node3D, id: String) -> void:
	if id == "RV_lamppost":
		for direction in [-1,1]:
			var pendant := world.spawn("RS_lantern",Vector3(.46*direction,2.72,0),0,0,prop)
			if not pendant: continue
			for mesh in WorldBuilder.find_meshes(pendant):
				var cover := mesh.get_active_material(0) as StandardMaterial3D
				if not cover: continue
				var lamp := cover.duplicate() as StandardMaterial3D
				lamp.emission_enabled = true
				lamp.emission_texture = lamp.albedo_texture
				lamp.emission = Color("ff9d41")
				lamp.emission_energy_multiplier = 0.
				mesh.set_surface_override_material(0,lamp)
				world.garden_lamp_cores.append(lamp)
	elif id == "RV_recycle":
		for i in 3:
			prop.add_child(ClearSignage.label(["可回收","厨余","其他"][i],Vector3((i-1)*.64,.584,.371),0,.097,Color("383326")))
	else:
		prop.add_child(ClearSignage.label("冰茶  ·  凉饮",Vector3(0,1.99,.396),0,.086,Color("ffeec1")))

# A single double-sided surface per span. Both ends are tied to the actual
# poles so moving a light or the end of the street cannot leave a loose end.
static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	st.set_color(colour)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _sag(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b,t) + Vector3.DOWN * (1.64 * t * (1. - t))

static func _span(start: Vector3, end: Vector3, seed_index: int) -> MeshInstance3D:
	var palette := [Color("d15642"), Color("efac3d"), Color("2a9787"), Color("fff1b7"), Color("df7140"), Color("266581")]
	var count := floori(start.distance_to(end)/.64)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := (end-start).cross(Vector3.UP).normalized()
	var cord := Color("643925")
	for i in count:
		var a := _sag(start,end,float(i)/count)
		var b := _sag(start,end,float(i+1)/count)
		var rise := Vector3.UP*.024
		_triangle(st,a,b,b+rise,cord)
		_triangle(st,a,b+rise,a+rise,cord)
		_triangle(st,a,b,b+normal*.021,cord)
		_triangle(st,a,b+normal*.021,a+normal*.021,cord)
		if i == 0 or i == count-1: continue
		var mid := (a+b)*.5
		var wing := (b-a)*.29
		var down := Vector3.DOWN*(.48 if i%3==0 else .36)+normal*(.065+.07*sin(i*2.2))
		var tip := mid+down
		var left := mid-wing
		var right := mid+wing
		var ridge := mid+down*.48+normal*.042
		var colour: Color = palette[(i+seed_index*2)%palette.size()]
		# A pale selvedge, two pleats and a woven gold tip.
		var hem := down*.057
		_triangle(st,left,right,right+hem,Color("f7daa0"))
		_triangle(st,left,right+hem,left+hem,Color("f7daa0"))
		_triangle(st,left+hem,right+hem,ridge,colour)
		_triangle(st,ridge,left+hem,tip,colour.darkened(.09))
		_triangle(st,ridge,right+hem,tip,colour.lightened(.06))
		if i%3==0:
			var thread := down*.17
			_triangle(st,tip-wing*.10-down*.034,tip+wing*.10-down*.034,tip+thread,Color("ffc953"))
	st.generate_normals()
	var cloth := MeshInstance3D.new()
	cloth.name = "WovenSpan_%d"%seed_index
	cloth.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.
	cloth.material_override = mat
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return cloth

static func weave_street(world: WorldBuilder) -> void:
	var poles: Array[Node3D] = []
	var lamps: Array[Node3D] = []
	for prop in world.get_children():
		if prop.get_meta("model_id","")=="RV_pennant": poles.append(prop)
		if prop.get_meta("model_id","")=="RV_lamppost" and prop.position.z<0: lamps.append(prop)
	var group := Node3D.new()
	group.name = "StreetWeaving"
	world.add_child(group)
	for i in mini(poles.size(),lamps.size()):
		var start := poles[i].position+Vector3.UP*4.31
		var end := lamps[i].position+Vector3.UP*4.02
		var span := _span(Vector3.ZERO,end-start,i)
		group.add_child(span)
		span.position = start
